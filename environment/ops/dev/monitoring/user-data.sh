#!/bin/bash

yum update -y
yum install docker -y

systemctl start docker
systemctl enable docker

docker run -d \
-p 9090:9090 \
--name prometheus \
prom/prometheus

docker run -d \
-p 3000:3000 \
--name grafana \
grafana/grafana
