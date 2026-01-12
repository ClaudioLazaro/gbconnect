# syntax=docker/dockerfile:1
# Modernized Dockerfile for gbconnect - OpenConnect GlobalProtect VPN Client

# =============================================================================
# Builder Stage: Compile OpenConnect from source
# =============================================================================
FROM alpine:3.19 AS builder

# Install build dependencies
RUN apk add --no-cache \
    autoconf \
    automake \
    build-base \
    curl \
    g++ \
    gcc \
    gettext \
    git \
    gnutls-dev \
    gpgme \
    krb5-dev \
    libev-dev \
    libnl3-dev \
    libproxy-dev \
    libseccomp-dev \
    libtool \
    libxml2-dev \
    libxslt-dev \
    linux-headers \
    linux-pam-dev \
    lz4-dev \
    make \
    musl-dev \
    readline-dev \
    tar

# Download vpnc-script
RUN mkdir -p /usr/local/sbin/ && \
    curl -fsSL -o /usr/local/sbin/vpnc-script \
        http://git.infradead.org/users/dwmw2/vpnc-scripts.git/blob_plain/HEAD:/vpnc-script && \
    chmod +x /usr/local/sbin/vpnc-script

# Clone and build OpenConnect with GlobalProtect support
WORKDIR /tmp/openconnect-globalprotect
RUN git clone --depth=1 https://github.com/dlenski/openconnect.git . && \
    ./autogen.sh && \
    ./configure \
        --prefix=/usr/local \
        --with-vpnc-script=/usr/local/sbin/vpnc-script \
        --disable-static && \
    make -j$(nproc) && \
    make install DESTDIR=/build

# =============================================================================
# Runtime Stage: Minimal image with only runtime dependencies
# =============================================================================
FROM alpine:3.19

# Metadata labels following OCI standards
LABEL maintainer="clazar <claudiolazarosantos@gmail.com>" \
      org.opencontainers.image.title="gbconnect" \
      org.opencontainers.image.description="OpenConnect GlobalProtect VPN client in Docker with GUI support" \
      org.opencontainers.image.version="2.0.0" \
      org.opencontainers.image.authors="Claudio Lazaro <claudiolazarosantos@gmail.com>" \
      org.opencontainers.image.url="https://github.com/ClaudioLazaro/gbconnect" \
      org.opencontainers.image.documentation="https://github.com/ClaudioLazaro/gbconnect/blob/main/README.md" \
      org.opencontainers.image.vendor="clazar"

# Build arguments
ARG V_SITE
ARG USER_UID=1000
ARG USER_GID=1000

# Environment variables
ENV VPNSITE=${V_SITE} \
    PYTHONUNBUFFERED=1 \
    LANG=C.UTF-8

# Fix nsswitch for DNS resolution
RUN echo 'hosts: files dns' >> /etc/nsswitch.conf

# Install runtime dependencies
RUN apk add --no-cache \
    # Core VPN and networking
    gnutls \
    gnutls-utils \
    iptables \
    libev \
    libintl \
    libnl3 \
    libproxy \
    libseccomp \
    libxml2 \
    linux-pam \
    lz4-libs \
    openssl \
    openssh-client \
    krb5 \
    readline \
    # System utilities
    bash \
    curl \
    procps \
    sed \
    sshpass \
    sudo \
    unzip \
    # Python 3 (migrated from Python 2)
    python3 \
    py3-pip \
    py3-lxml \
    py3-requests \
    # GUI applications
    chromium \
    ghostscript-fonts \
    pidgin \
    pidgin-sipe && \
    # Create symlinks for Python compatibility
    ln -sf /usr/bin/python3 /usr/bin/python && \
    ln -sf /usr/bin/pip3 /usr/bin/pip && \
    # Install Python packages
    pip3 install --no-cache-dir --break-system-packages pyotp && \
    # Cleanup
    rm -rf /var/cache/apk/* /tmp/* /root/.cache

# Copy OpenConnect binaries and libraries from builder
COPY --from=builder /build/usr/local /usr/local
COPY --from=builder /usr/local/sbin/vpnc-script /usr/local/sbin/vpnc-script

# Create non-root user
RUN addgroup -g ${USER_GID} admin && \
    adduser \
        -D \
        -s /bin/bash \
        -h /home/admin \
        -G admin \
        -u ${USER_UID} \
        admin && \
    # Configure sudo for admin user
    echo 'admin ALL=(ALL) NOPASSWD: ALL' > /etc/sudoers.d/admin && \
    chmod 0440 /etc/sudoers.d/admin

# Create necessary directories
RUN mkdir -p /home/admin/config /Shared && \
    chown -R admin:admin /home/admin

# Switch to non-root user
USER admin
WORKDIR /home/admin

# Expose ports
EXPOSE 80 9090

# Copy entrypoint script
COPY --chown=admin:admin content /

# Health check to verify VPN connectivity
HEALTHCHECK --interval=30s --timeout=10s --start-period=40s --retries=3 \
    CMD pgrep openconnect > /dev/null || exit 1

# Set entrypoint and default command
ENTRYPOINT ["/entrypoint.sh"]
CMD ["-c"]
