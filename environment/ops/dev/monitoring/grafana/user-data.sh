#!/bin/bash

yum update -y
yum install -y docker

systemctl start docker
systemctl enable docker

# Install Docker Compose
curl -L https://github.com/docker/compose/releases/download/v2.20.2/docker-compose-linux-x86_64 \
-o /usr/local/bin/docker-compose

chmod +x /usr/local/bin/docker-compose

# Create persistent directories
mkdir -p /opt/monitoring/prometheus
mkdir -p /opt/monitoring/grafana

chmod -R 777 /opt/monitoring

cd /opt/monitoring

# -------------------------------
# docker-compose.yml
# -------------------------------
cat <<EOF > docker-compose.yml
version: '3.8'

services:

  prometheus:
    image: prom/prometheus
    volumes:
      - ./prometheus.yml:/etc/prometheus/prometheus.yml
      - /opt/monitoring/prometheus:/prometheus
    command:
      - "--config.file=/etc/prometheus/prometheus.yml"
      - "--storage.tsdb.path=/prometheus"
      - "--web.enable-lifecycle"
    ports:
      - "9090:9090"
    restart: always

  grafana:
    image: grafana/grafana
    volumes:
      - /opt/monitoring/grafana:/var/lib/grafana
    ports:
      - "3000:3000"
    restart: always

  alloy:
    image: grafana/alloy
    volumes:
      - ./config.alloy:/etc/alloy/config.alloy
    command:
      - "run"
      - "/etc/alloy/config.alloy"
    ports:
      - "9100:9100"
    restart: always

EOF

# -------------------------------
# Prometheus config
# -------------------------------
cat <<EOF > prometheus.yml
global:
  scrape_interval: 15s

scrape_configs:
  - job_name: "prometheus"
    static_configs:
      - targets: ["localhost:9090"]
EOF

# -------------------------------
# Alloy config
# -------------------------------
cat <<EOF > config.alloy
prometheus.scrape "self" {
logging {
  level = "info"
}

prometheus.scrape "node_exporter" {
  targets = [
    { __address__ = "172.31.92.156:9100", instance = "ec2-node-1" },
  ]

  scrape_interval = "15s"
  scrape_timeout  = "10s"
  
  forward_to = [prometheus.remote_write.amp.receiver]
}

prometheus.scrape "jenkins" {
  targets = [
    { __address__ = "http://100.52.255.2:8080", instance = "jenkins" },
  ]

  metrics_path = "/prometheus"

  forward_to = [prometheus.remote_write.amp.receiver]
}

prometheus.remote_write "amp" {
  endpoint {
    url = "https://aps-workspaces.us-east-1.amazonaws.com/workspaces/ws-4d7912a3-f934-42fa-8f59-20b1b6dc4987/api/v1/remote_write"

    sigv4 {
      region = "us-east-1"
    }
  }
}
EOF

# Start stack
/usr/local/bin/docker-compose up -d
