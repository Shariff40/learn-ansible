#!/bin/bash

growpart /dev/nvme0n1 4
lvextend -L +30G /dev/RootVG/varVol
xfs_growfs /var

# Docker
dnf -y install dnf-plugins-core
dnf config-manager --add-repo https://download.docker.com/linux/rhel/docker-ce.repo
dnf install docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin -y
systemctl start docker
systemctl enable docker
usermod -aG docker ec2-user

# eksctl
# for ARM systems, set ARCH to: `arm64`, `armv6` or `armv7`
ARCH=amd64
PLATFORM=$(uname -s)_$ARCH

curl -sLO "https://github.com/eksctl-io/eksctl/releases/latest/download/eksctl_$PLATFORM.tar.gz"
tar -xzf eksctl_$PLATFORM.tar.gz -C /tmp && rm eksctl_$PLATFORM.tar.gz
sudo install -m 0755 /tmp/eksctl /usr/local/bin && rm /tmp/eksctl

# kubectl
curl -O https://s3.us-west-2.amazonaws.com/amazon-eks/1.35.3/2026-04-08/bin/linux/amd64/kubectl
chmod +x ./kubectl
cp kubectl /usr/local/bin/kubectl

# kubens (from kubectx project, pure bash version)
curl -sLo /tmp/kubens https://raw.githubusercontent.com/ahmetb/kubectx/master/kubens
install -m 0755 /tmp/kubens /usr/local/bin/kubens && rm /tmp/kubens

# k9s
curl -sLO https://github.com/derailed/k9s/releases/latest/download/k9s_Linux_amd64.tar.gz
tar -xzf k9s_Linux_amd64.tar.gz -C /tmp k9s && rm k9s_Linux_amd64.tar.gz
install -m 0755 /tmp/k9s /usr/local/bin/k9s && rm /tmp/k9s


# AWS CLI configure for ec2-user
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

# Clone eksctl repo and create EKS cluster
cd /home/ec2-user
sudo -u ec2-user git clone https://github.com/daws-90s/eksctl.git
cd eksctl
sudo -u ec2-user /usr/local/bin/eksctl create cluster -f eksctl.yaml

# Authenticate kubectl with the cluster
sudo -u ec2-user aws eks update-kubeconfig --region us-east-1 --name roboshop
sudo -u ec2-user /usr/local/bin/kubectl get nodes






# #!/bin/bash
# set -e

# # Grow disk
# growpart /dev/nvme0n1 4 || true
# lvextend -r -L +20G /dev/mapper/RootVG-homeVol || true
# lvextend -r -L +10G /dev/mapper/RootVG-varVol || true

# # Install dependencies
# dnf install -y unzip tar git curl

# # Install AWS CLI v2
# if ! command -v aws >/dev/null 2>&1; then
#   curl -fSL "https://awscli.amazonaws.com/awscli-exe-linux-x86_64.zip" -o /tmp/awscliv2.zip
#   unzip -q /tmp/awscliv2.zip -d /tmp
#   /tmp/aws/install --update

# fi

# # Install kubectl
# KUBECTL_VERSION=$(curl -fsSL https://dl.k8s.io/release/stable.txt)

# curl -fSL \
#   "https://dl.k8s.io/release/${KUBECTL_VERSION}/bin/linux/amd64/kubectl" \
#   -o /usr/local/bin/kubectl

# chmod +x /usr/local/bin/kubectl

# # Install eksctl
# curl -fSL \
#   "https://github.com/eksctl-io/eksctl/releases/latest/download/eksctl_Linux_amd64.tar.gz" \
#   -o /tmp/eksctl.tar.gz

# tar -xzf /tmp/eksctl.tar.gz -C /tmp

# install -m 755 /tmp/eksctl /usr/local/bin/eksctl

# # Verify installations
# aws --version
# kubectl version --client
# eksctl version

# # Create symlinks
# ln -sf /usr/local/bin/kubectl /usr/bin/kubectl
# ln -sf /usr/local/bin/eksctl /usr/bin/eksctl
# ln -sf /usr/local/bin/aws /usr/bin/aws
