# Check current nodes
kubectl get nodes --sort-by=.metadata.creationTimestamp -o custom-columns=NAME:.metadata.name,CREATED:.metadata.creationTimestamp,STATUS:.status.conditions[-1].type

# Check which launch template version each node is using
$Nodes = kubectl get nodes -o json | ConvertFrom-Json
foreach ($node in $Nodes.items) {
    $nodeName = $node.metadata.name
    $instanceId = $node.spec.providerID -replace '.*/', ''
    $ltVersion = aws ec2 describe-instances --instance-ids $instanceId --region us-east-1 --query 'Reservations[0].Instances[0].LaunchTemplate.Version' --output text
    Write-Host "$nodeName : Launch Template Version $ltVersion"
}

# Check if EBS CSI controllers are now working
kubectl get pods -n kube-system -l app=ebs-csi-controller

# Check their DNS config
Start-Sleep -Seconds 30
$EbsPod = kubectl get pods -n kube-system -l app=ebs-csi-controller -o jsonpath='{.items[0].metadata.name}'
kubectl exec -n kube-system $EbsPod -c ebs-plugin -- cat /etc/resolv.conf 2>$null

# Check logs for health
kubectl logs -n kube-system -l app=ebs-csi-controller -c ebs-plugin --tail=20 | Select-String -Pattern "health|error" -Context 1,1

# Check what launch template version each running node is actually using
$Nodes = kubectl get nodes -o json | ConvertFrom-Json
foreach ($node in $Nodes.items) {
    $nodeName = $node.metadata.name
    $instanceId = $node.spec.providerID -replace '.*/', ''
    $ltInfo = aws ec2 describe-instances --instance-ids $instanceId --region us-east-1 --query 'Reservations[0].Instances[0].LaunchTemplate' --output json | ConvertFrom-Json
    Write-Host "$nodeName : Version $($ltInfo.Version)" -ForegroundColor $(if ($ltInfo.Version -eq '5') { 'Green' } else { 'Red' })
}

# Check the node group update status
aws eks describe-nodegroup --cluster-name ll-dev-eks-01 --nodegroup-name ll-dev-eks-01-spot-nodes --region us-east-1 --query 'nodegroup.[status,health.issues]' --output json
# Use eksctl to update the launch template version
eksctl get nodegroup --cluster ll-dev-eks-01 --region us-east-1

# Update launch template to version 5
eksctl update nodegroup --cluster ll-dev-eks-01 --name ll-dev-eks-01-spot-nodes --region us-east-1
# Create a JSON file with the update
$update = @{
    launchTemplate = @{
        name = "ll-dev-eks-01-node-template"
        version = "5"
    }
} | ConvertTo-Json

$update | Out-File -FilePath "nodegroup-update.json"

# Apply the update
aws eks update-nodegroup-config --cli-input-json nodegroup-update.json --cluster-name ll-dev-eks-01 --nodegroup-name ll-dev-eks-01-spot-nodes --region us-east-1

# Check what version the actual running nodes are using
$Nodes = kubectl get nodes -o json | ConvertFrom-Json
foreach ($node in $Nodes.items) {
    $nodeName = $node.metadata.name
    $instanceId = $node.spec.providerID -replace '.*/', ''
    $ltVersion = aws ec2 describe-instances --instance-ids $instanceId --region us-east-1 --query 'Reservations[0].Instances[0].LaunchTemplate.Version' --output text
    Write-Host "$nodeName : Launch Template Version $ltVersion" -ForegroundColor $(if ($ltVersion -eq '5') { 'Green' } else { 'Red' })
}

# Cancel the stuck update
aws eks update-nodegroup-version --cluster-name ll-dev-eks-01 --nodegroup-name ll-dev-eks-01-spot-nodes --region us-east-1 --force

# Wait for it to stabilize
Start-Sleep -Seconds 30

# Now update the node group configuration (not version) to use template version 5
aws eks update-nodegroup-config --cluster-name ll-dev-eks-01 --nodegroup-name ll-dev-eks-01-spot-nodes --region us-east-1 --launch-template name=ll-dev-eks-01-node-template,version='$Latest'