# Terminate nodes with version 4 one at a time
$Nodes = kubectl get nodes -o json | ConvertFrom-Json
foreach ($node in $Nodes.items) {
    $nodeName = $node.metadata.name
    $instanceId = $node.spec.providerID -replace '.*/', ''
    
    # Drain first
    Write-Host "Draining $nodeName..." -ForegroundColor Yellow
    kubectl drain $nodeName --ignore-daemonsets --delete-emptydir-data --timeout=60s --force
    
    # Terminate
    Write-Host "Terminating instance $instanceId..." -ForegroundColor Red
    aws ec2 terminate-instances --instance-ids $instanceId --region us-east-1
    
    # Wait for replacement
    Write-Host "Waiting for replacement node..." -ForegroundColor Cyan
    Start-Sleep -Seconds 180
    
    kubectl get nodes
}