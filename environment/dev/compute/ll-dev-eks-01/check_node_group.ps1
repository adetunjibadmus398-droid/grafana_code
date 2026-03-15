# Get node group details
$NodeGroupName = "ll-dev-eks-01-spot-nodes"

Write-Host "=== Node Group Details ===" -ForegroundColor Cyan
aws eks describe-nodegroup --cluster-name ll-dev-eks-01 --nodegroup-name $NodeGroupName --region us-east-1 --query 'nodegroup.[launchTemplate,status,createdAt]' --output json

# Check current nodes and their ages
Write-Host "`n=== Current Nodes ===" -ForegroundColor Cyan
kubectl get nodes --sort-by=.metadata.creationTimestamp -o custom-columns=NAME:.metadata.name,CREATED:.metadata.creationTimestamp,AGE:.metadata.creationTimestamp

# Get the launch template being used
$LT = aws eks describe-nodegroup --cluster-name ll-dev-eks-01 --nodegroup-name $NodeGroupName --region us-east-1 --query 'nodegroup.launchTemplate' --output json | ConvertFrom-Json

Write-Host "`n=== Launch Template Info ===" -ForegroundColor Cyan
Write-Host "Template Name: $($LT.name)" -ForegroundColor Yellow
Write-Host "Current Version: $($LT.version)" -ForegroundColor Yellow

# Check what versions exist
Write-Host "`n=== Available Launch Template Versions ===" -ForegroundColor Cyan
aws ec2 describe-launch-template-versions --launch-template-name $($LT.name) --region us-east-1 --query 'LaunchTemplateVersions[].[VersionNumber,CreateTime,DefaultVersion]' --output table