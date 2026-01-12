#!/bin/bash

set -euo pipefail

IMG_FILE="robinson-linux.img"
IMG_SIZE_MB=1048
BOOT_SIZE_MB=256

TMP_MOUNT=""
TMP_BOOT="/build/boot"
TMP_ROOT="/build/rootfs"
LOOP_DEVICE=""
BOOT_PARTITION=""
ROOT_PARTITION=""
DEPLOY_DIR="/deploy"

VERSION="1.0"

FIRM_URL="https://github.com/raspberrypi/firmware/releases/download/1.20250915/raspi-firmware_1.20250915.orig.tar.xz"
ROOTFS_SOURCE=/build/rootfs
DOWNSTREAM_KERNEL_FILE=/build/linux-rpi/arch/arm64/boot/Image
UPSTREAM_KERNEL_FILE=/build/linux/arch/arm64/boot/Image
DTB_UPSTREAM_DIR=/build/linux/arch/arm64/boot/dts/broadcom
DTB_UPSTREAM_RPI3_DTB=bcm2837-rpi-3-b.dtb
DTB_UPSTREAM_RPI4_DTB=bcm2711-rpi-4-b.dtb
DTB_DOWNSTREAM_DIR=/build/linux-rpi/arch/arm64/boot/dts/broadcom
DTB_DOWNSTREAM_RPI3_DTB=bcm2710-rpi-3-b.dtb
DTB_DOWNSTREAM_RPI4_DTB=bcm2711-rpi-4-b.dtb

error_exit() {
    echo "❌ ERROR: $1"
    exit 1
}

check_dependencies() {
    for cmd in dd parted losetup mkfs.vfat mkfs.ext4 wget tar; do
        command -v $cmd >/dev/null 2>&1 || \
            error_exit "Required command '$cmd' is not installed"
    done
}

create_image_file() {
    echo "📦 Creating empty image: $IMG_FILE (${IMG_SIZE_MB}MB)"

    dd if=/dev/zero of="$IMG_FILE" bs=1M count="$IMG_SIZE_MB" status=progress

    echo "🧩 Creating partition table"
    parted "$IMG_FILE" --script mklabel msdos

    echo "📁 Creating partitions"
    # 4MiB offset to avoid alignment issues
    parted "$IMG_FILE" --script mkpart primary fat32 4MiB "${BOOT_SIZE_MB}MiB"
    parted "$IMG_FILE" --script set 1 boot on
    parted "$IMG_FILE" --script mkpart primary ext4 "${BOOT_SIZE_MB}MiB" 100%
}

setup_loop_device() {
    echo "🔗 Creating loop device..."
    LOOP_DEVICE=$(losetup -f --show "$IMG_FILE")
    LOOP_NAME="${LOOP_DEVICE##*/}"
    kpartx -av $LOOP_DEVICE
    BOOT_PARTITION="/dev/mapper/${LOOP_NAME}p1"
    ROOT_PARTITION="/dev/mapper/${LOOP_NAME}p2"

    echo " → LOOP = $LOOP_DEVICE"
    echo " → BOOT = $BOOT_PARTITION"
    echo " → ROOT = $ROOT_PARTITION"

}

format_partitions() {
    echo "✨ Formatting partitions..."

    mkfs.vfat -F 32 "$BOOT_PARTITION"
    mkfs.ext4 -F "$ROOT_PARTITION"
}

mount_filesystems() {
    echo "📂 Mounting filesystems..."

    TMP_MOUNT=$(mktemp -d /tmp/rpi-image-XXXXXX)
    TMP_BOOT="$TMP_MOUNT/boot"
    TMP_ROOT="$TMP_MOUNT/root"

    mkdir -p "$TMP_BOOT" "$TMP_ROOT"

    mount "$BOOT_PARTITION" "$TMP_BOOT"
    mount "$ROOT_PARTITION" "$TMP_ROOT"

    echo " → Boot mounted at: $TMP_BOOT"
    echo " → Root mounted at: $TMP_ROOT"
}

cleanup() {
    echo "🧼 Cleaning up..."

    sync || true

    if mountpoint -q "$TMP_BOOT"; then umount "$TMP_BOOT"; fi
    if mountpoint -q "$TMP_ROOT"; then umount "$TMP_ROOT"; fi

    [[ -n "${LOOP_DEVICE}" ]] && kpartx -dv $LOOP_DEVICE && losetup -d $LOOP_DEVICE || true

    [[ -d "$TMP_MOUNT" ]] && rm -rf "$TMP_MOUNT"

    echo "👍 Cleanup done."
}

install_bootloader() {
    echo "🚀 Installing Raspberry Pi firmware (bootloader)"

    wget -O firmware.tar.xz "$FIRM_URL"

    echo "📦 Extracting firmware to boot partition..."

    mkdir -p "$TMP_BOOT"

    tar -xf firmware.tar.xz --strip-components=2 -C "$TMP_BOOT"

    rm firmware.tar.xz
}

install_upstream_kernel() {
    echo "🐧 Installing upstream Linux kernel..."
    mkdir -p $TMP_BOOT/upstream
    cp $UPSTREAM_KERNEL_FILE $TMP_BOOT/upstream/kernel8.img
}

install_downstream_kernel() {
    echo "🐧 Installing downstream Linux kernel..."
    cp $DOWNSTREAM_KERNEL_FILE $TMP_BOOT/kernel8.img
}

install_upstream_device_tree() {
    echo "🌳 Installing upstream device tree..."
    cp $DTB_UPSTREAM_DIR/$DTB_UPSTREAM_RPI3_DTB $TMP_BOOT/upstream/
    cp $DTB_UPSTREAM_DIR/$DTB_UPSTREAM_RPI4_DTB $TMP_BOOT/upstream/
}

install_downstream_device_tree() {
    echo "🌳 Installing downstream device tree..."
    cp $DTB_DOWNSTREAM_DIR/$DTB_DOWNSTREAM_RPI3_DTB $TMP_BOOT/
    cp $DTB_DOWNSTREAM_DIR/$DTB_DOWNSTREAM_RPI4_DTB $TMP_BOOT/
}

#install_rootfs() {
#    echo "📀 Installing root filesystem..."
#    mkdir -p "$TMP_ROOT"
#    cp -ra $ROOTFS_SOURCE/. $TMP_ROOT
#}

configure_bootloader() {
    echo "⚙️ Configuring bootloader..."

    cat > "$TMP_BOOT/config.txt" <<EOF
kernel=kernel8.img
os_prefix=upstream/
arm_64bit=1
enable_uart=1
uart_2ndstage=1

[pi3]
cmdline=cmdline_rpi3.txt
core_freq=250

[pi4]
cmdline=cmdline_rpi4.txt

EOF

    cat > "$TMP_BOOT/upstream/cmdline_rpi4.txt" <<EOF
earlycon console=ttyS1,115200 root=/dev/nfs nfsroot=192.168.7.1:/nfs/rootfs/ vers=3 rw ip=dhcp rootwait
EOF

    cat > "$TMP_BOOT/upstream/cmdline_rpi3.txt" <<EOF
earlycon console=ttyS1,115200 root=/dev/nfs nfsroot=192.168.7.1:/nfs/rootfs/ vers=3 rw ip=dhcp rootwait
EOF

    cat > "$TMP_BOOT/cmdline_rpi4.txt" <<EOF
earlycon console=serial0,115200 root=/dev/nfs nfsroot=192.168.7.1:/nfs/rootfs/ vers=3 rw ip=dhcp rootwait
EOF

    cat > "$TMP_BOOT/cmdline_rpi3.txt" <<EOF
earlycon console=serial0,115200 root=/dev/nfs nfsroot=192.168.7.1:/nfs/rootfs/ vers=3 rw ip=dhcp rootwait
EOF

}

patch_bootloader() {
    echo "🔧 Patching bootloader..."
    sed -i -e "s/BOOT_UART=0/BOOT_UART=1/" "$TMP_BOOT/bootcode.bin"
}

deploy() {
     tar -cvzf "$DEPLOY_DIR/boot-$VERSION.tar.gz" -C "$TMP_BOOT" .
     tar -cvzf "$DEPLOY_DIR/rootfs-$VERSION.tar.gz" -C "$TMP_ROOT" .
     echo "🎉 Robinson Linux successfully deployed to $DEPLOY_DIR"
}

###############################################################################
# MAIN
###############################################################################
check_dependencies
trap cleanup EXIT

# create_image_file
# setup_loop_device
# format_partitions
# mount_filesystems

install_bootloader
install_upstream_kernel
install_upstream_device_tree
install_downstream_kernel
install_downstream_device_tree

#install_rootfs
configure_bootloader
patch_bootloader

tree $TMP_BOOT

tree -lA $TMP_ROOT

deploy
