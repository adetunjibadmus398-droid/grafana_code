# Create STS endpoint - REQUIRED for IAM authentication
aws ec2 create-vpc-endpoint `
  --vpc-id vpc-04c90232f7a7dacdb `
  --vpc-endpoint-type Interface `
  --service-name com.amazonaws.us-east-1.sts `
  --subnet-ids subnet-09bd3c3e0753dbfbb subnet-0af057f25b30097a5 `
  --security-group-ids sg-0f87266d18a41efa3 `
  --region us-east-1 `
  --private-dns-enabled

  # Create EC2 endpoint (Interface type)
aws ec2 create-vpc-endpoint `
  --vpc-id vpc-04c90232f7a7dacdb `
  --vpc-endpoint-type Interface `
  --service-name com.amazonaws.us-east-1.ec2 `
  --subnet-ids subnet-09bd3c3e0753dbfbb subnet-0af057f25b30097a5 `
  --security-group-ids sg-0f87266d18a41efa3 `
  --region us-east-1 `
  --private-dns-enabled

  # Get VPC CIDR
$VPC_CIDR = aws ec2 describe-vpcs --vpc-ids vpc-04c90232f7a7dacdb --region us-east-1 --query 'Vpcs[0].CidrBlock' --output text

Write-Host "VPC CIDR: $VPC_CIDR"

# Add inbound HTTPS rule from VPC CIDR (fixed for PowerShell)
aws ec2 authorize-security-group-ingress `
  --group-id sg-0f87266d18a41efa3 `
  --protocol tcp `
  --port 443 `
  --cidr $VPC_CIDR `
  --region us-east-1