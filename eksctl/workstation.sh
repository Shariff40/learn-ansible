
#!/bin/bash
set -e

# Grow disk
growpart /dev/nvme0n1 4 || true
lvextend -r -L +20G /dev/mapper/RootVG-homeVol || true
lvextend -r -L +10G /dev/mapper/RootVG-varVol || true

# Install dependencies
dnf install -y unzip tar git curl

# Install AWS CLI v2
if ! command -v aws >/dev/null 2>&1; then
  curl -fSL "https://awscli.amazonaws.com/awscli-exe-linux-x86_64.zip" -o /tmp/awscliv2.zip
  unzip -q /tmp/awscliv2.zip -d /tmp
  /tmp/aws/install --update
  
fi

# Install kubectl
KUBECTL_VERSION=$(curl -fsSL https://dl.k8s.io/release/stable.txt)

curl -fSL \
  "https://dl.k8s.io/release/${KUBECTL_VERSION}/bin/linux/amd64/kubectl" \
  -o /usr/local/bin/kubectl

chmod +x /usr/local/bin/kubectl

# Install eksctl
curl -fSL \
  "https://github.com/eksctl-io/eksctl/releases/latest/download/eksctl_Linux_amd64.tar.gz" \
  -o /tmp/eksctl.tar.gz

tar -xzf /tmp/eksctl.tar.gz -C /tmp

install -m 755 /tmp/eksctl /usr/local/bin/eksctl

# Verify installations
aws --version
kubectl version --client
eksctl version

# Create symlinks
ln -sf /usr/local/bin/kubectl /usr/bin/kubectl
ln -sf /usr/local/bin/eksctl /usr/bin/eksctl
ln -sf /usr/local/bin/aws /usr/bin/aws
