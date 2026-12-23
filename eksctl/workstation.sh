#!/bin/bash
set -e

# grow disk so /home and /var have space
growpart /dev/nvme0n1 4 || true
lvextend -r -L +20G /dev/mapper/RootVG-homeVol || true
lvextend -r -L +10G /dev/mapper/RootVG-varVol || true

dnf install -y unzip tar git

# AWS CLI v2 (skip if already present)
if ! command -v aws >/dev/null 2>&1; then
  curl -sSLo /tmp/awscliv2.zip "https://awscli.amazonaws.com/awscli-exe-linux-x86_64.zip"
  unzip -q /tmp/awscliv2.zip -d /tmp
  /tmp/aws/install
fi

# kubectl (latest stable)
KUBECTL_VERSION=$(curl -sSL https://dl.k8s.io/release/stable.txt)
curl -sSLo /usr/local/bin/kubectl "https://dl.k8s.io/release/$KUBECTL_VERSION/bin/linux/amd64/kubectl"
chmod +x /usr/local/bin/kubectl

# eksctl (latest)
curl -sSL "https://github.com/eksctl-io/eksctl/releases/latest/download/eksctl_Linux_amd64.tar.gz" | tar -xz -C /tmp
mv /tmp/eksctl /usr/local/bin/eksctl
chmod +x /usr/local/bin/eksctl

# k9s (latest)
curl -sSL "https://github.com/derailed/k9s/releases/latest/download/k9s_Linux_amd64.tar.gz" | tar -xz -C /tmp k9s
mv /tmp/k9s /usr/local/bin/k9s
chmod +x /usr/local/bin/k9s

# kubens (and kubectx) from the kubectx repo
rm -rf /opt/kubectx
git clone --depth 1 https://github.com/ahmetb/kubectx /opt/kubectx
ln -sf /opt/kubectx/kubens /usr/local/bin/kubens
ln -sf /opt/kubectx/kubectx /usr/local/bin/kubectx

# make /usr/local/bin available for non-interactive SSH sessions too
ln -sf /usr/local/bin/kubectl /usr/bin/kubectl
ln -sf /usr/local/bin/eksctl /usr/bin/eksctl
ln -sf /usr/local/bin/k9s /usr/bin/k9s
ln -sf /usr/local/bin/kubens /usr/bin/kubens
ln -sf /usr/local/bin/kubectx /usr/bin/kubectx
[ -x /usr/local/bin/aws ] && ln -sf /usr/local/bin/aws /usr/bin/aws || true