# Description

Sample repository for a Raspberry Pi network boot environment with minimal Linux (for booting over the network)

# How to use

1. Build simple-network-boot-server

```
$ cd simple-network-boot-server/
$ ./build.sh
```

2. Build Linux:

```
$ cd ../linux-builder/
$ ./build.sh
$ ./start.sh
```

3. Deploy the Linux archives to  simple-network-boot-server

```
$ cd ../simple-network-boot-server/
$ ./deploy-boot artifacts/boot-1.0.tar.gz data/boot
$ sudo ./deploy-rootfs artifacts/rootfs-1.0.tar.gz data/nfs/rootfs
```

4. Start the terminal emulator in an separate window:
```
sudo picocom -b 115200 /dev/ttyUSB0
```

5. Setup your Ethernet interface with the static IP 192.168.7.1 and the mask 255.255.255.0 

6. Change interface value in `config/udhcpd.conf` to your Ethernet interface name.

7. Connect your Raspberry Pi 3B or Raspberry Pi 4B to the computer via an UART-USB adapter.

8. Power on the Raspberry Pi.

9. Observe the network boot in the terminal emulator.





