hostnamectl set-hostname ll-qa-autheo-web
yum install -y nodejs npm nginx telnet
npm install -g pm2
aws s3 cp s3://qa-operations-ll/scripts/autheoweb/restart_app.sh /usr/share/nginx/restart_app.sh
chown nginx:nginx /usr/share/nginx/restart_app.sh
chmod 774 /usr/share/nginx/restart_app.sh
systemctl stop nginx
systemctl disable nginx
mkdir /var/log/autheo/
chown nginx:nginx /var/log/autheo/
chown nginx:nginx /usr/share/nginx/

#selinux disable 
setenforce 0
sudo sed -i -e "s/^SELINUX=.*/SELINUX=disabled/" /etc/selinux/config

#reboot 