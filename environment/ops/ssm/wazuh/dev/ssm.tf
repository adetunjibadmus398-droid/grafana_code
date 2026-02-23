# environments/ops/ssm/wazuh/dev/ssm.tf
# Defines SSM State Manager associations to install the Wazuh agent on all instances in the dev-vpc

# Variable for Wazuh manager IP
variable "wazuh_manager_ip" {
  description = "IP address or hostname of the Wazuh manager"
  type        = string
  default     = "10.10.2.55"
}

# Delay to ensure SSM agent is initialized
resource "time_sleep" "wait_for_ssm" {
  create_duration = "60s"
}

# SSM State Manager Association for Linux instances (Amazon Linux 2, Amazon Linux 2023, Oracle Linux 9)
resource "aws_ssm_association" "wazuh_agent_linux" {
  name                = "AWS-RunShellScript"
  association_name    = "dev-wazuh-agent-linux"

  targets {
    key    = "tag:PlatformType"
    values = ["Linux"]
  }
  targets {
    key    = "tag:vpc_id"
    values = ["vpc-04c90232f7a7dacdb"]
  }

  parameters = {
    commands = <<EOF
#!/bin/sh
# Initialize log file
LOG_FILE=/tmp/ssm_wazuh.log
echo "SSM script started at $(date)" > $LOG_FILE

# Check required commands
for cmd in cat grep cut tr aws sed systemctl rpm; do
  if ! command -v $cmd >/dev/null 2>&1; then
    echo "Error: $cmd not found" >> $LOG_FILE
    exit 1
  fi
  echo "$cmd found" >> $LOG_FILE
done

# Detect OS and version
if [ -f /etc/os-release ]; then
  OS=$(cat /etc/os-release | grep -w ID | cut -d'=' -f2 | tr -d '"')
  VERSION_ID=$(cat /etc/os-release | grep -w VERSION_ID | cut -d'=' -f2 | tr -d '"')
  echo "Detected OS: $OS" >> $LOG_FILE
  echo "Detected VERSION_ID: $VERSION_ID" >> $LOG_FILE
else
  echo "Error: /etc/os-release not found" >> $LOG_FILE
  exit 1
fi

# Determine package manager
if [ "$OS" = "amzn" ] && [ "$VERSION_ID" = "2" ]; then
  PKG_MANAGER="yum"
elif [ "$OS" = "amzn" ]; then
  PKG_MANAGER="dnf"
else
  PKG_MANAGER="yum"
fi
echo "Using package manager: $PKG_MANAGER" >> $LOG_FILE

# Get hostname
HOSTNAME=$(hostname)
echo "Hostname: $HOSTNAME" >> $LOG_FILE

# Determine S3 bucket
if echo "$HOSTNAME" | grep -qi "ll-dev"; then
  S3_BUCKET="dev-operations-ll"
elif echo "$HOSTNAME" | grep -qi "ll-ops"; then
  S3_BUCKET="ops-operations-ll"
else
  echo "Hostname does not contain 'll-dev' or 'll-ops'" >> $LOG_FILE
  exit 1
fi
echo "Using S3 bucket: $S3_BUCKET" >> $LOG_FILE

# Check for Wazuh manager
if rpm -q wazuh-manager >/dev/null 2>&1; then
  echo "Wazuh manager is installed. Skipping Wazuh agent installation." >> $LOG_FILE
  echo "SSM script completed at $(date)" >> $LOG_FILE
  exit 0
fi

# Function to install Wazuh agent
install_wazuh() {
  echo "Downloading Wazuh agent from s3://$S3_BUCKET" >> $LOG_FILE
  aws s3 cp s3://$S3_BUCKET/software/agents/wazuh-agent-4.8.1-1.x86_64.rpm /tmp/wazuh-agent.rpm >> $LOG_FILE 2>&1
  if [ $? -ne 0 ]; then
    echo "Failed to download Wazuh agent from s3://$S3_BUCKET" >> $LOG_FILE
    exit 1
  fi
  echo "Installing Wazuh agent" >> $LOG_FILE
  sudo $PKG_MANAGER install -y /tmp/wazuh-agent.rpm >> $LOG_FILE 2>&1
  if [ $? -ne 0 ]; then
    echo "Failed to install Wazuh agent" >> $LOG_FILE
    exit 1
  fi
  echo "Configuring Wazuh manager IP" >> $LOG_FILE
  sudo sed -i "s/MANAGER_IP/${var.wazuh_manager_ip}/" /var/ossec/etc/ossec.conf >> $LOG_FILE 2>&1
  if [ $? -ne 0 ]; then
    echo "Failed to configure Wazuh manager IP" >> $LOG_FILE
    exit 1
  fi
  echo "Enabling Wazuh agent service" >> $LOG_FILE
  sudo systemctl enable wazuh-agent >> $LOG_FILE 2>&1
  if [ $? -ne 0 ]; then
    echo "Failed to enable Wazuh agent service" >> $LOG_FILE
    exit 1
  fi
  echo "Starting Wazuh agent service" >> $LOG_FILE
  sudo systemctl start wazuh-agent >> $LOG_FILE 2>&1
  if [ $? -ne 0 ]; then
    echo "Failed to start Wazuh agent service" >> $LOG_FILE
    exit 1
  fi
  echo "Cleaning up" >> $LOG_FILE
  rm -f /tmp/wazuh-agent.rpm
}

# Install Wazuh for supported OS
if [ "$OS" = "amzn" ] || [ "$OS" = "ol" ]; then
  echo "Checking for existing Wazuh agent installation" >> $LOG_FILE
  if rpm -q wazuh-agent >/dev/null 2>&1; then
    echo "Wazuh agent is installed" >> $LOG_FILE
    # Check Wazuh manager IP
    CONFIGURED_IP=$(grep -oP "<address>\K[0-9.]+(?=</address>)" /var/ossec/etc/ossec.conf 2>/dev/null || echo "none")
    echo "Configured Wazuh manager IP: $CONFIGURED_IP" >> $LOG_FILE
    if [ "$CONFIGURED_IP" = "${var.wazuh_manager_ip}" ]; then
      echo "Wazuh manager IP is correct" >> $LOG_FILE
      if systemctl is-active --quiet wazuh-agent; then
        echo "Wazuh agent is running" >> $LOG_FILE
      else
        echo "Wazuh agent is not running. Attempting to restart" >> $LOG_FILE
        sudo systemctl restart wazuh-agent >> $LOG_FILE 2>&1
        if systemctl is-active --quiet wazuh-agent; then
          echo "Wazuh agent restarted successfully" >> $LOG_FILE
        else
          echo "Wazuh agent restart failed. Uninstalling and reinstalling" >> $LOG_FILE
          sudo $PKG_MANAGER remove -y wazuh-agent >> $LOG_FILE 2>&1
          if [ $? -ne 0 ]; then
            echo "Failed to uninstall Wazuh agent" >> $LOG_FILE
            exit 1
          fi
          install_wazuh
        fi
      fi
    else
      echo "Wazuh manager IP is incorrect. Uninstalling and reinstalling" >> $LOG_FILE
      sudo $PKG_MANAGER remove -y wazuh-agent >> $LOG_FILE 2>&1
      if [ $? -ne 0 ]; then
        echo "Failed to uninstall Wazuh agent" >> $LOG_FILE
        exit 1
      fi
      install_wazuh
    fi
  else
    echo "Wazuh agent is not installed. Installing now" >> $LOG_FILE
    install_wazuh
  fi
else
  echo "Unsupported OS: $OS" >> $LOG_FILE
  exit 1
fi

echo "SSM script completed at $(date)" >> $LOG_FILE
EOF
  }

  depends_on = [time_sleep.wait_for_ssm]

  max_concurrency = "10"
  max_errors      = "10"
}

# SSM State Manager Association for Windows instances
resource "aws_ssm_association" "wazuh_agent_windows" {
  name                = "AWS-RunPowerShellScript"
  association_name    = "dev-wazuh-agent-windows"

  targets {
    key    = "tag:PlatformType"
    values = ["Windows"]
  }
  targets {
    key    = "tag:vpc_id"
    values = ["vpc-04c90232f7a7dacdb"]
  }

  parameters = {
    commands = <<EOF
# Get hostname
$Hostname = $env:COMPUTERNAME

# Determine S3 bucket based on hostname
if ($Hostname -like '*ll-dev*') {
  $S3Bucket = 'dev-operations-ll'
} elseif ($Hostname -like '*ll-ops*') {
  $S3Bucket = 'ops-operations-ll'
} else {
  Write-Output "Hostname does not contain 'll-dev' or 'll-ops'. Exiting."
  exit 1
}

# Function to install Wazuh agent
function Install-Wazuh {
  Copy-S3Object -BucketName $S3Bucket -Key software/agents/wazuh-agent-4.8.1-1.msi -LocalFile $env:TEMP\wazuh-agent.msi
  if (-not $?) {
    Write-Output "Failed to download Wazuh agent from s3://$S3Bucket. Exiting."
    exit 1
  }
  Start-Process -FilePath msiexec.exe -ArgumentList "/i $env:TEMP\wazuh-agent.msi /q WAZUH_MANAGER=${var.wazuh_manager_ip}" -Wait
  Remove-Item $env:TEMP\wazuh-agent.msi
  Start-Service -Name "Wazuh"
}

# Check if Wazuh agent is installed
$WazuhService = Get-Service -Name "Wazuh" -ErrorAction SilentlyContinue
if ($WazuhService) {
  # Check if Wazuh service is running
  if ($WazuhService.Status -eq 'Running') {
    Write-Output "Wazuh agent is installed and running."
  } else {
    Write-Output "Wazuh agent is installed but not running. Attempting to restart."
    try {
      Restart-Service -Name "Wazuh" -ErrorAction Stop
      Write-Output "Wazuh agent restarted successfully."
    } catch {
      Write-Output "Wazuh agent restart failed. Uninstalling and reinstalling."
      # Find the Wazuh agent MSI product code
      $Product = Get-WmiObject -Class Win32_Product | Where-Object { $_.Name -like "Wazuh Agent*" }
      if ($Product) {
        Start-Process -FilePath msiexec.exe -ArgumentList "/x $($Product.IdentifyingNumber) /q" -Wait
      }
      Install-Wazuh
    }
  }
} else {
  Write-Output "Wazuh agent is not installed. Installing now."
  Install-Wazuh
}
EOF
  }

  depends_on = [time_sleep.wait_for_ssm]

  max_concurrency = "10"
  max_errors      = "10"
}