# SSM Document - Install ClamAV on Oracle Linux 8/9

resource "aws_ssm_document" "clamav_oracle_linux" {
  name            = "ClamAV-Install-OracleLinux-${var.environment}"
  document_type   = "Command"
  document_format = "YAML"

  content = <<-DOC
schemaVersion: '2.2'
description: Install ClamAV on Oracle Linux 8/9
parameters:
  SNSTopic:
    type: String
    description: SNS topic for alerts
    default: "${local.sns_topic_arn}"
mainSteps:
  - action: aws:runShellScript
    name: installClamAV
    inputs:
      runCommand:
        - |
          #!/bin/bash
          set -e
          
          echo "Installing ClamAV on Oracle Linux..."
          
          # Install EPEL repository
          dnf install -y epel-release
          
          # Install ClamAV
          dnf install -y clamav clamd clamav-update
          
          # Update virus definitions (don't fail if network unavailable)
          echo "Updating virus definitions..."
          freshclam || echo "Warning: Initial update failed (check network connectivity)"
          
          # Configure daily scan script
          cat > /usr/local/bin/clamav-scan.sh << 'EOF'
          #!/bin/bash
          LOG="/var/log/clamav/scan-$(date +%Y%m%d).log"
          mkdir -p /var/log/clamav
          clamscan -r -i /home /var/www /tmp /opt --log="$LOG"
          INFECTED=$(grep "Infected files:" "$LOG" | awk '{print $3}')
          if [ "$INFECTED" -gt 0 ] && [ -n "{{ SNSTopic }}" ]; then
            aws sns publish --topic-arn "{{ SNSTopic }}" \
              --subject "ClamAV Alert: $(hostname)" \
              --message "Found $INFECTED infected files. Log: $LOG" \
              --region ${var.aws_region} || true
          fi
          EOF
          
          chmod +x /usr/local/bin/clamav-scan.sh
          
          # Create cron.d directory if it doesn't exist
          mkdir -p /etc/cron.d
          
          # Daily scan at 2 AM
          echo "0 2 * * * root /usr/local/bin/clamav-scan.sh" > /etc/cron.d/clamav-scan
          
          # Update definitions every 6 hours
          echo "0 */6 * * * root /usr/bin/freshclam --quiet" > /etc/cron.d/clamav-update
          
          # Create clamd configuration
          mkdir -p /var/run/clamd.scan
          chown clamscan:clamscan /var/run/clamd.scan
          
          cat > /etc/clamd.d/scan.conf << 'CLAMDCONF'
          # ClamAV configuration for scan instance
          LogFile /var/log/clamav/clamd.log
          LogFileMaxSize 2M
          LogTime yes
          LogSyslog yes
          PidFile /var/run/clamd.scan/clamd.pid
          TemporaryDirectory /var/tmp
          DatabaseDirectory /var/lib/clamav
          LocalSocket /var/run/clamd.scan/clamd.sock
          TCPSocket 3310
          TCPAddr 127.0.0.1
          MaxConnectionQueueLength 15
          MaxThreads 12
          ReadTimeout 180
          User clamscan
          CLAMDCONF
          
          # Create log directory and set permissions
          mkdir -p /var/log/clamav
          chown clamscan:clamscan /var/log/clamav
          touch /var/log/clamav/clamd.log
          chown clamscan:clamscan /var/log/clamav/clamd.log
          
          # Start service (may fail initially if no virus definitions)
          systemctl enable clamd@scan || true
          systemctl start clamd@scan || echo "Note: Service will start after virus definitions downloaded"
          
          echo "ClamAV installation complete"
          echo "Virus definitions will auto-update every 6 hours via cron"
  DOC

  tags = {
    Name        = "ClamAV-Install-OracleLinux-${var.environment}"
    Environment = var.environment
  }
}
