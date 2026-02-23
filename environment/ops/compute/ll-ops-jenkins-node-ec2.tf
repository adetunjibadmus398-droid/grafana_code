# environments/ops/compute/ll-ops-jenkins-node-ec2.tf
# This file defines the EC2 instance
# for the 'ops' environment.




# Create the EC2 instance using our reusable module
module "ec2_jenkins_node" {
  source = "../../../modules/ec2"

  #name          = var.instance_name
  name          = var.instance_jenkins_node_name
  instance_type = local.instance_type
  key_name      = local.key_name
  ami_id        = local.ami_id

  root_block_device = [{
    volume_size           = local.volume_size
    volume_type           = local.volume_type
    encrypted             = true
    delete_on_termination = true # Optional: Set to true to delete the volume when the instance is terminated
  }]

  # Launch the instance into the first public subnet created by the VPC module
  #subnet_id = module.vpc.public_subnets[0]
  subnet_id = local.subnet_id
  # Attach the security group we just created
  vpc_security_group_ids = [module.ec2_sg.security_group_id]

  # Attach the pre-existing IAM role
  # iam_instance_profile_name = var.iam_instance_profile_name
  iam_instance_profile_name = local.iam_instance_profile_name

  tags = {
    Name        = "ll-ops-jenkins-node"
    Environment = var.env
    App         = "Jenkins"
    Project     = "Autheo"
    ManagedBy   = "Terraform"
    CostCenter  = "OPS001"
    PlatformType = "Linux"
    vpc_id       = "vpc-04c90232f7a7dacdb"
  }
  user_data = <<-EOF
              #!/bin/bash
              cd /root
              yum install -y unzip 
              sudo yum install -y https://s3.amazonaws.com/ec2-downloads-windows/SSMAgent/latest/linux_amd64/amazon-ssm-agent.rpm
              sudo systemctl status amazon-ssm-agent
              sudo systemctl enable amazon-ssm-agent
              sudo systemctl start amazon-ssm-agent
              curl "https://s3.amazonaws.com/aws-cli/awscli-bundle-1.16.312.zip" -o "awscli-bundle.zip"
              unzip awscli-bundle.zip
              ./awscli-bundle/install -b ~/bin/aws
              aws s3 cp s3://ops-operations-ll/scripts/user-data/jenkins_user_data.sh .
              chmod +x jenkins_user_data.sh
              ./jenkins_user_data.sh
              # Your installation and configuration commands here
              EOF

}



