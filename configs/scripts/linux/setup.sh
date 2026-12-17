#!/bin/bash
set -euo pipefail
export DEBIAN_FRONTEND=noninteractive

apt-get -o DPkg::Lock::Timeout=60 update -y
apt-get -o DPkg::Lock::Timeout=60 install -y openjdk-21-jdk-headless tomcat10 tomcat10-admin
systemctl enable  --now tomcat10
