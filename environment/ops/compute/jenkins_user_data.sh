hostnamectl set-hostname ll-ops-jenkins
yum install -y telnet wget tar unzip zip git
systemctl stop firewalld
systemctl disable firewalld
sudo setenforce 0
yum upgrade -y
curl "https://awscli.amazonaws.com/awscli-exe-linux-x86_64.zip" -o "awscliv2.zip"
unzip awscliv2.zip
#sudo ./aws/install
sudo ./aws/install --bin-dir /usr/local/bin --install-dir /usr/local/aws-cli --update
curl -LO "https://dl.k8s.io/release/$(curl -L -s https://dl.k8s.io/release/stable.txt)/bin/linux/amd64/kubectl"
sudo install -o root -g root -m 0755 kubectl /usr/local/kubectl
ARCH=amd64
PLATFORM=$(uname -s)_$ARCH
curl -sLO "https://github.com/eksctl-io/eksctl/releases/latest/download/eksctl_$PLATFORM.tar.gz"
tar -xzf eksctl_$PLATFORM.tar.gz -C /tmp 
sudo mv /tmp/eksctl /usr/bin
sudo rpm --import https://yum.corretto.aws/corretto.key
sudo curl -Lo /etc/yum.repos.d/corretto.repo https://yum.corretto.aws/corretto.repo
sudo dnf install -y java-17-amazon-corretto-devel
sudo dnf install -y fontconfig dejavu-sans-fonts
sudo dnf install -y libX11 libXext libXrender libXtst
echo "JENKINS_JAVA_CMD=\"/usr/lib/jvm/java-17-amazon-corretto/bin/java\"" >> /etc/sysconfig/jenkins
echo "JENKINS_JAVA_OPTIONS=\terra"-Djava.awt.headless=true -Dhudson.util.ChartUtil.awtProblem=true\"" >> /etc/sysconfig/jenkins
sudo wget -O /etc/yum.repos.d/jenkins.repo     https://pkg.jenkins.io/redhat-stable/jenkins.repo
sudo rpm --import https://pkg.jenkins.io/redhat-stable/jenkins.io-2023.key
sudo yum install -y java-17-amazon-corretto 
sudo yum install -y jenkins 
sudo systemctl enable jenkins
sudo systemctl start jenkins
sudo systemctl status jenkins