# Quick diagnostic commands
Write-Host "1. Checking Service CIDR and DNS..."
$ServiceCIDR = aws eks describe-cluster --name ll-dev-eks-01 --region us-east-1 --query 'cluster.kubernetesNetworkConfig.serviceIpv4Cidr' --output text
$ActualDnsIP = kubectl get svc kube-dns -n kube-system -o jsonpath='{.spec.clusterIP}'
Write-Host "   Service CIDR: $ServiceCIDR"
Write-Host "   DNS Service IP: $ActualDnsIP"

Write-Host "`n2. Checking EBS CSI pod DNS config..."
$EbsPod = kubectl get pods -n kube-system -l app=ebs-csi-controller -o jsonpath='{.items[0].metadata.name}'
kubectl exec -n kube-system $EbsPod -c ebs-plugin -- cat /etc/resolv.conf

Write-Host "`n3. Checking VPC Endpoints..."
$VpcId = aws eks describe-cluster --name ll-dev-eks-01 --region us-east-1 --query 'cluster.resourcesVpcConfig.vpcId' --output text
Write-Host "VPC ID: $VpcId"

Write-Host "`nEC2 Endpoint:"
aws ec2 describe-vpc-endpoints --filters "Name=vpc-id,Values=$VpcId" "Name=service-name,Values=com.amazonaws.us-east-1.ec2" --region us-east-1 --query 'VpcEndpoints[0].[ServiceName,State]' --output table

Write-Host "`nSTS Endpoint:"
aws ec2 describe-vpc-endpoints --filters "Name=vpc-id,Values=$VpcId" "Name=service-name,Values=com.amazonaws.us-east-1.sts" --region us-east-1 --query 'VpcEndpoints[0].[ServiceName,State]' --output table