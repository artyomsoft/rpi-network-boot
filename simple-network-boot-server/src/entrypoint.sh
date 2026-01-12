#!/bin/sh
# =============================================================================
# Startup script for NFS server (and related services) in minimal Alpine environment
# Usually used in containers or diskless systems
# =============================================================================

set -e          # Exit immediately if any command fails
set -u          # Treat unset variables as an error

echo "=================================================="
echo "Starting network services..."
echo "=================================================="

# 1. System logging
echo "[1/7] Starting syslog daemon..."
syslogd

# 2. Lightweight DHCP server (for clients in the same subnet)
echo "[2/7] Starting udhcpd (DHCP server) in foreground..."
udhcpd -S

# 3. Super-server for small services (telnet, etc. if configured)
echo "[3/7] Starting inetd..."
inetd

# 4. RPC services (required for NFS)
echo "[4/7] Starting rpcbind (portmapper)..."
rpcbind

echo "[5/7] Starting rpc.statd (lock manager)..."
rpc.statd

echo "[6/7] Starting rpc.mountd (mount requests handler)..."
rpc.mountd

# 7. Starting NFS daemon with 8 threads (good default value)
echo "[7/7] Starting nfsd with 8 threads..."
rpc.nfsd 8

# Re-export all filesystems from /etc/exports
echo "Applying NFS exports from /etc/exports..."
exportfs -rav

echo "=================================================="
echo "All services started successfully!"
echo "NFS server is ready at $(hostname -i || echo 'unknown IP')"
echo "=================================================="

# Keep container alive with interactive shell
#echo "Dropping to shell (Ctrl+D to exit)..."
#exec /bin/sh


exec tail -f /dev/null
