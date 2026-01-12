#!/bin/bash
sudo docker build -t simple-network-boot-server src/.
mkdir -p {backups,log,artifacts}
mkdir -p data/{boot,nfs/rootfs}
