cd /usr/share/nginx/
aws s3 cp s3://prod-operations-ll/scripts/autheoweb/restart_app.sh .
chmod +x restart_app.sh
chown -R nginx:nginx restart_app.sh
mkdir -p /var/log/autheo/
touch /var/log/autheo/out.log
chown -R nginx:nginx /var/log/autheo/
yum install -y npm
sudo setcap 'cap_net_bind_service=+ep' /usr/bin/node-18
