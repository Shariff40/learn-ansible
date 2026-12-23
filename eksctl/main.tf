
resource "aws_security_group" "workstation" {
  name        = local.common_tags.Name
  description = "eksctl workstation"

  vpc_id = data.aws_vpc.roboshop.id

  ingress {
    description = "SSH from my IP"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = [local.my_ip]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = local.common_tags
}

resource "aws_instance" "workstation" {
  ami           = local.ami_id
  instance_type = "t3.micro"

  subnet_id              = "subnet-036e24e557ebc7bbe""
  vpc_security_group_ids = [aws_security_group.workstation.id]

  associate_public_ip_address = true

  # Install AWS CLI, kubectl, eksctl
  user_data                   = file("${path.module}/workstation.sh")
  user_data_replace_on_change = true

  root_block_device {
    volume_type = "gp3"
    volume_size = 50
    tags        = local.common_tags
  }

  tags = local.common_tags
}

# Deletes EKS cluster before workstation termination
resource "terraform_data" "cluster_delete" {
  input = {
    host     = aws_instance.workstation.public_ip
    password = var.ssh_password
    eks_yaml = local.eks_yaml
  }

  provisioner "remote-exec" {
    when = destroy

    inline = [
      "eksctl delete cluster -f ${self.input.eks_yaml} --disable-nodegroup-eviction --wait",
    ]

    connection {
      type     = "ssh"
      user     = "ec2-user"
      password = self.input.password
      host     = self.input.host
    }
  }
}

# Configures workstation and creates EKS cluster
resource "terraform_data" "cluster_create" {
  depends_on = [terraform_data.cluster_delete]

  triggers_replace = [
    aws_instance.workstation.id,
    filemd5("${path.module}/eks.yaml"),
  ]

  connection {
    type     = "ssh"
    user     = "ec2-user"
    password = var.ssh_password
    host     = aws_instance.workstation.public_ip
  }

  provisioner "file" {
    source      = "${path.module}/eks.yaml"
    destination = local.eks_yaml
  }

  provisioner "remote-exec" {
    inline = [
      "set -e",
      "echo 'waiting for user_data to finish...'",
      "sudo cloud-init status --wait > /dev/null",
      "aws configure set aws_access_key_id ${local.aws_access_key}",
      "aws configure set aws_secret_access_key ${local.aws_secret_key}",
      "aws configure set region us-east-1",
      "aws sts get-caller-identity",
      "eksctl version",
      "kubectl version --client",
      "aws --version",
      "eksctl create cluster -f ${local.eks_yaml}",
      "kubectl get nodes",
    ]
  }
}
