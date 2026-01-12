FROM debian:bookworm

RUN apt update && apt install -y --no-install-recommends \
	build-essential crossbuild-essential-arm64 wget xz-utils cpio flex bison bc file tree \
	ncurses-dev libelf-dev libssl-dev git ca-certificates parted kpartx dosfstools e2fsprogs mount \
    && apt clean \
    && rm -rf /var/lib/apt/lists/*

ENV ARCH=arm64
ENV CROSS_COMPILE=aarch64-linux-gnu-

WORKDIR /workspace

ENTRYPOINT ["/bin/make"]
