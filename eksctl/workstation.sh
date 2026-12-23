#!/bin/bash
set -e

# Install required dependencies
dnf install -y git curl tar unzip dnf-plugins-core

# Grow disk
growpart /dev/nvme0n1 4
lvextend -r -L +30G /dev/RootVG/varVol

# Docker installation
dnf config-manager --add-repo https://download.docker.com/linux/rhel/docker-ce.repo

dnf install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin

systemctl enable --now docker
usermod -aG docker ec2-user

# Install AWS CLI
if ! command -v aws >/dev/null 2>&1; then
  curl -fSL https://awscli.amazonaws.com/awscli-exe-linux-x86_64.zip -o /tmp/awscliv2.zip
  unzip -q /tmp/awscliv2.zip -d /tmp
  /tmp/aws/install
fi

# Install eksctl
ARCH=amd64
PLATFORM=$(uname -s)_$ARCH

curl -fSL "https://github.com/eksctl-io/eksctl/releases/latest/download/eksctl_${PLATFORM}.tar.gz" -o /tmp/eksctl.tar.gz

tar -xzf /tmp/eksctl.tar.gz -C /tmp
install -m 0755 /tmp/eksctl /usr/local/bin/eksctl

# Install kubectl
curl -fSL https://dl.k8s.io/release/v1.35.3/bin/linux/amd64/kubectl -o /usr/local/bin/kubectl
chmod +x /usr/local/bin/kubectl

# Install kubens
curl -fSL https://raw.githubusercontent.com/ahmetb/kubectx/master/kubens -o /usr/local/bin/kubens
chmod +x /usr/local/bin/kubens

# Install k9s
curl -fSL https://github.com/derailed/k9s/releases/latest/download/k9s_Linux_amd64.tar.gz -o /tmp/k9s.tar.gz
tar -xzf /tmp/k9s.tar.gz -C /tmp k9s
install -m 0755 /tmp/k9s /usr/local/bin/k9s

# AWS CLI credentials
mkdir -p /home/ec2-user/.aws

cat <<EOF > /home/ec2-user/.aws/credentials
[default]
aws_access_key_id = ${aws_access_key}
aws_secret_access_key = ${aws_secret_key}
EOF

cat <<EOF > /home/ec2-user/.aws/config
[default]
region = us-east-1
output = json
EOF

chown -R ec2-user:ec2-user /home/ec2-user/.aws
chmod 600 /home/ec2-user/.aws/credentials
chmod 600 /home/ec2-user/.aws/config

# Clone eksctl repository
cd /home/ec2-user

if [ ! -d eksctl ]; then
  git clone https://github.com/daws-90s/eksctl.git
fi

cd /home/ec2-user/eksctl

# Create EKS cluster
sudo -u ec2-user /usr/local/bin/eksctl create cluster -f eksctl.yaml

# Configure kubectl
sudo -u ec2-user aws eks update-kubeconfig --region us-east-1 --name roboshop

# Verify nodes
sudo -u ec2-user /usr/local/bin/kubectl get nodes
