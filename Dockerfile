# TURN Server using coturn
FROM coturn/coturn:latest

# Copy configuration
COPY turnserver.conf /etc/coturn/turnserver.conf

# Expose TURN ports
# 3478 - TURN/STUN UDP and TCP
# 5349 - TURN/STUN over TLS
# 49152-65535 - Relay ports (using subset for container)
EXPOSE 3478/tcp 3478/udp
EXPOSE 5349/tcp 5349/udp
EXPOSE 49152-49252/udp

# Health check
HEALTHCHECK --interval=30s --timeout=5s --start-period=5s --retries=3 \
    CMD turnutils_uclient -T -p 3478 127.0.0.1 || exit 1

# Run coturn
CMD ["turnserver", "-c", "/etc/coturn/turnserver.conf"]

