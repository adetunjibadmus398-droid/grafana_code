echo "Wazuh Server S3 Script"
yum install -y  telnet wget tar unzip zip nc 
mkdir /root/wazuh
cd /root/wazuh
curl -sO https://packages.wazuh.com/4.12/wazuh-install.sh
curl -sO https://packages.wazuh.com/4.12/config.yml
reboot
# edit config sed -i 
#bash wazuh-install.sh --generate-config-files
#bash wazuh-install.sh --wazuh-indexer ll-ops-wazuh-indexer
#bash wazuh-install.sh --start-cluster
 #tar -axf wazuh-install-files.tar wazuh-install-files/wazuh-passwords.txt -O | grep -P "\'admin\'" -A 1
  #indexer_username: 'admin'
  #indexer_password: 'XXXXXXXXXXXXXXXXXXXXX'
  #curl -k -u admin:<ADMIN_PASSWORD> https://<WAZUH_INDEXER_IP>:9200
 #curl -k -u admin:<ADMIN_PASSWORD> https://<WAZUH_INDEXER_IP>:9200/_cat/nodes?v
#sed -i "s/^enabled=1/enabled=0/" /etc/yum.repos.d/wazuh.repo


