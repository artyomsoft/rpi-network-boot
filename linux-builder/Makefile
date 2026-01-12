ARCH                := arm64
CROSS_COMPILE       := aarch64-linux-gnu-
JOBS                := $(shell nproc)
BUSYBOX_VER         := 1.37.0
KERNEL_REPO         := https://github.com/raspberrypi/linux.git
KERNEL_BRANCH       := rpi-6.12.y
KERNEL_VER          := 6.12.56
BUILD_DIR           := /build
ROOTFS_DIR          := $(BUILD_DIR)/rootfs
INITRAMFS           := $(BUILD_DIR)/initramfs.cpio.gz
RESULT_DIR          := /workspace
UPSTREAM_KERNEL_DIR := $(BUILD_DIR)/linux
DOWNSTREAM_KERNEL_DIR := $(BUILD_DIR)/linux-rpi
BUSYBOX_DIR         := $(BUILD_DIR)/busybox-$(BUSYBOX_VER)

.PHONY: allbusybox init upstream-kernel downstream-kernel image clean

# === Default build ===
all: busybox upstream-kernel downstream-kernel image

# === BusyBox ===
$(BUSYBOX_DIR):
	mkdir -p $(BUILD_DIR)
	cd $(BUILD_DIR) && wget -q https://mirrors.slackware.com/slackware/slackware64-current/source/a/mkinitrd/busybox-$(BUSYBOX_VER).tar.bz2
	cd $(BUILD_DIR) && tar xjf busybox-$(BUSYBOX_VER).tar.bz2

busybox: $(BUSYBOX_DIR)
	@echo "=== Building static BusyBox ==="
	cd $(BUSYBOX_DIR) && make CROSS_COMPILE=$(CROSS_COMPILE) defconfig
	sed -i 's/^CONFIG_SHA256_HWACCEL=y/# CONFIG_SHA256_HWACCEL is not set/' $(BUSYBOX_DIR)/.config
	sed -i 's/^CONFIG_SHA1_HWACCEL=y/# CONFIG_SHA1_HWACCEL is not set/' $(BUSYBOX_DIR)/.config
	/bin/bash -c 'mkdir -p $(ROOTFS_DIR)/{bin,sbin,etc,proc,sys,usr/{bin,sbin},dev,run,tmp,var}'
	cd $(BUSYBOX_DIR) && make CROSS_COMPILE=$(CROSS_COMPILE) CONFIG_STATIC=y CONFIG_PREFIX=$(ROOTFS_DIR) -j$(JOBS) install
	$(MAKE) init

# === Init script ===
init:
	@echo "=== Creating init script ==="
	rm $(ROOTFS_DIR)/sbin/init
	cp init $(ROOTFS_DIR)/sbin/ && chmod +x $(ROOTFS_DIR)/sbin/init

# === Kernel ===
$(UPSTREAM_KERNEL_DIR):
	mkdir -p $(BUILD_DIR)
	mkdir -p $(UPSTREAM_KERNEL_DIR)
	cd $(BUILD_DIR) && wget https://cdn.kernel.org/pub/linux/kernel/v6.x/linux-$(KERNEL_VER).tar.xz
	cd $(BUILD_DIR) && tar xvf linux-$(KERNEL_VER).tar.xz --strip-components=1 -C $(UPSTREAM_KERNEL_DIR)

   # tar xvf linux-6.12.56.tar.xz
$(DOWNSTREAM_KERNEL_DIR):
	cd $(BUILD_DIR) && git clone --depth=1 -b $(KERNEL_BRANCH) $(KERNEL_REPO) linux-rpi

upstream-kernel: $(UPSTREAM_KERNEL_DIR)
	@echo "=== Building upstream kernel ==="
	cd $(UPSTREAM_KERNEL_DIR) && \
	make ARCH=$(ARCH) CROSS_COMPILE=$(CROSS_COMPILE) tinyconfig && \
	cp $(RESULT_DIR)/netboot.config ./ && \
	./scripts/kconfig/merge_config.sh .config netboot.config

	cd $(UPSTREAM_KERNEL_DIR) && make ARCH=$(ARCH) CROSS_COMPILE=$(CROSS_COMPILE) olddefconfig
	cd $(UPSTREAM_KERNEL_DIR) && make ARCH=$(ARCH) CROSS_COMPILE=$(CROSS_COMPILE) -j$(JOBS)

downstream-kernel: $(DOWNSTREAM_KERNEL_DIR)
	@echo "=== Building upstream kernel ==="
	cd $(DOWNSTREAM_KERNEL_DIR) && \
	make ARCH=$(ARCH) CROSS_COMPILE=$(CROSS_COMPILE) tinyconfig && \
	cp $(RESULT_DIR)/netboot.config ./ && \
	./scripts/kconfig/merge_config.sh .config netboot.config

	cd $(DOWNSTREAM_KERNEL_DIR) && make ARCH=$(ARCH) CROSS_COMPILE=$(CROSS_COMPILE) olddefconfig
	cd $(DOWNSTREAM_KERNEL_DIR) && make ARCH=$(ARCH) CROSS_COMPILE=$(CROSS_COMPILE) -j$(JOBS)


# === Generate image ===
image:
	/bin/bash $(RESULT_DIR)/genimage.sh

# === Cleanup ===
clean:
	rm -rf $(BUILD_DIR)

