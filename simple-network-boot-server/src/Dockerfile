FROM alpine

COPY entrypoint.sh /entrypoint.sh

RUN apk add --no-cache busybox-extras nfs-utils

RUN touch /var/lib/udhcpd/udhcpd.leases 

ENTRYPOINT ["/entrypoint.sh"]

