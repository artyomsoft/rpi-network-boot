#!/bin/bash

sudo docker run -it --rm -v $(pwd):/workspace -v $(pwd)/../simple-network-boot-server/artifacts:/deploy linux-builder
