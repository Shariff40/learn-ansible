
# Get the latest DevOps AMI
data "aws_ami" "joindevops" {
  most_recent = true
  owners      = ["973714476881"]

  filter {
    name   = "name"
    values = ["Redhat-9-DevOps-Practice"]
  }

  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }
}

# Get your laptop public IP
data "http" "my_public_ip" {
  url = "https://ipv4.icanhazip.com"
}

# Get Roboshop VPC
data "aws_vpc" "roboshop" {
  id = "vpc-06bf5384c97efe72f"
}

# Get Roboshop subnet
data "aws_subnets" "roboshop" {
  filter {
    name   = "vpc-id"
    values = [data.aws_vpc.roboshop.id]
  }
}
