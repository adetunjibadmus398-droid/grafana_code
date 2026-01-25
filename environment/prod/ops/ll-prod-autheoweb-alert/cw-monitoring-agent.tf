# SSM Document - Install and Configure CloudWatch Agent

resource "aws_ssm_document" "install_cloudwatch_agent" {
  name            = "Install-CloudWatch-Agent-${var.project_name}-${var.environment}"
  document_type   = "Command"
  document_format = "YAML"

  content = <<-DOC
schemaVersion: '2.2'
description: Install and configure CloudWatch agent for memory and disk monitoring
mainSteps:
  - action: aws:runShellScript
    name: installCloudWatchAgent
    inputs:
      runCommand:
        - |
          #!/bin/bash
          set -e
          
          echo "=== Installing CloudWatch Agent ==="
          
          # Download and install CloudWatch agent
          echo "Downloading CloudWatch agent..."
          wget -q https://s3.amazonaws.com/amazoncloudwatch-agent/amazon_linux/amd64/latest/amazon-cloudwatch-agent.rpm -O /tmp/amazon-cloudwatch-agent.rpm
          
          echo "Installing CloudWatch agent..."
          rpm -U /tmp/amazon-cloudwatch-agent.rpm
          
          # Create CloudWatch agent configuration
          echo "Creating CloudWatch agent configuration..."
          cat > /opt/aws/amazon-cloudwatch-agent/etc/config.json << 'CWCONFIG'
          {
            "agent": {
              "metrics_collection_interval": 60,
              "region": "${var.aws_region}",
              "logfile": "/opt/aws/amazon-cloudwatch-agent/logs/amazon-cloudwatch-agent.log"
            },
            "metrics": {
              "namespace": "CWAgent",
              "metrics_collected": {
                "cpu": {
                  "measurement": [
                    {
                      "name": "cpu_usage_idle",
                      "rename": "CPU_IDLE",
                      "unit": "Percent"
                    },
                    {
                      "name": "cpu_usage_iowait",
                      "rename": "CPU_IOWAIT",
                      "unit": "Percent"
                    }
                  ],
                  "metrics_collection_interval": 60,
                  "totalcpu": false
                },
                "disk": {
                  "measurement": [
                    {
                      "name": "used_percent",
                      "rename": "disk_used_percent",
                      "unit": "Percent"
                    },
                    {
                      "name": "free",
                      "rename": "disk_free",
                      "unit": "Gigabytes"
                    }
                  ],
                  "metrics_collection_interval": 60,
                  "resources": [
                    "/"
                  ]
                },
                "mem": {
                  "measurement": [
                    {
                      "name": "mem_used_percent",
                      "rename": "mem_used_percent",
                      "unit": "Percent"
                    },
                    {
                      "name": "mem_available",
                      "rename": "mem_available",
                      "unit": "Megabytes"
                    }
                  ],
                  "metrics_collection_interval": 60
                },
                "netstat": {
                  "measurement": [
                    "tcp_established",
                    "tcp_time_wait"
                  ],
                  "metrics_collection_interval": 60
                }
              }
            }
          }
          CWCONFIG
          
          # Start CloudWatch agent
          echo "Starting CloudWatch agent..."
          /opt/aws/amazon-cloudwatch-agent/bin/amazon-cloudwatch-agent-ctl \
            -a fetch-config \
            -m ec2 \
            -s \
            -c file:/opt/aws/amazon-cloudwatch-agent/etc/config.json
          
          # Enable on boot
          systemctl enable amazon-cloudwatch-agent
          
          # Verify it's running
          echo ""
          echo "=== CloudWatch Agent Status ==="
          /opt/aws/amazon-cloudwatch-agent/bin/amazon-cloudwatch-agent-ctl \
            -a query \
            -m ec2
          
          echo ""
          echo "✅ CloudWatch Agent installation complete"
          echo "Metrics will appear in CloudWatch within 2-3 minutes"
  DOC

  tags = {
    Name        = "Install-CloudWatch-Agent-${var.project_name}-${var.environment}"
    Environment = var.environment
  }
}

# SSM Association - Auto-install CloudWatch agent on tagged instances
resource "aws_ssm_association" "cloudwatch_agent" {
  name = aws_ssm_document.install_cloudwatch_agent.name

  # No schedule - run once on new instances
  apply_only_at_cron_interval = false
  
  # Run only once per instance
  max_errors     = "0"
  max_concurrency = "5"

  # Target instances by tag
  targets {
    key    = "tag:${var.instance_tag_key}"
    values = [var.instance_tag_value]
  }

  tags = {
    Name        = "CloudWatch-Agent-${var.project_name}-${var.environment}"
    Environment = var.environment
  }
}
