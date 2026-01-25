# SSM Document - Configure Windows Defender on Windows Server 2022+

resource "aws_ssm_document" "defender_windows" {
  name            = "Defender-Configure-Windows-${var.environment}"
  document_type   = "Command"
  document_format = "YAML"

  content = <<-DOC
schemaVersion: '2.2'
description: Configure Windows Defender on Windows Server 2022+
mainSteps:
  - action: aws:runPowerShellScript
    name: configureDefender
    inputs:
      runCommand:
        - |
          Write-Host "Configuring Windows Defender..."
          
          # Enable Windows Defender
          Set-MpPreference -DisableRealtimeMonitoring $false
          
          # Update signatures
          Update-MpSignature
          
          # Configure daily scan at 2 AM
          $action = New-ScheduledTaskAction -Execute 'PowerShell.exe' `
            -Argument '-Command "Start-MpScan -ScanType FullScan"'
          $trigger = New-ScheduledTaskTrigger -Daily -At 2am
          $principal = New-ScheduledTaskPrincipal -UserId "SYSTEM" -RunLevel Highest
          
          Register-ScheduledTask -TaskName "Windows Defender Daily Scan" `
            -Action $action -Trigger $trigger -Principal $principal -Force
          
          # Run quick scan now
          Start-MpScan -ScanType QuickScan
          
          Write-Host "Windows Defender configuration complete"
          Get-MpComputerStatus
  DOC

  tags = {
    Name        = "Defender-Configure-Windows-${var.environment}"
    Environment = var.environment
  }
}
