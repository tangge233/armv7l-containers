FROM --platform=linux/arm/v7 alpine:3.22

COPY --chown=1000:1000 rootfs/usr/bin/anubis /usr/bin/anubis

ENV SSL_CERT_FILE=/etc/ssl/certs/ca-certificates.crt
USER 1000:1000
EXPOSE 8923 9090
ENTRYPOINT ["/usr/bin/anubis"]
