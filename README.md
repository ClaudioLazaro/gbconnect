# 🔐 gbconnect

[![Docker](https://img.shields.io/badge/docker-%230db7ed.svg?style=for-the-badge&logo=docker&logoColor=white)](https://www.docker.com/)
[![Alpine Linux](https://img.shields.io/badge/Alpine_Linux-0D597F?style=for-the-badge&logo=alpine-linux&logoColor=white)](https://alpinelinux.org/)
[![OpenConnect](https://img.shields.io/badge/OpenConnect-VPN-green?style=for-the-badge)](https://www.infradead.org/openconnect/)
[![License](https://img.shields.io/badge/license-MIT-blue.svg?style=for-the-badge)](LICENSE)

> **OpenConnect GlobalProtect VPN client in a Docker container with GUI support**

A modernized, containerized solution for connecting to corporate VPNs using OpenConnect with GlobalProtect protocol support. Features include GUI application support (Pidgin, Chromium), automatic network routing, and X11 forwarding.

---

## ✨ Features

- 🚀 **Modern Stack**: Alpine Linux 3.19, Python 3, multi-stage Docker build
- 🔒 **OpenConnect VPN**: Full GlobalProtect protocol support
- 🖥️ **GUI Support**: X11 forwarding for Pidgin, Chromium, and other applications
- 🌐 **Network Routing**: Automatic iptables configuration with NAT masquerading
- 🔄 **Port Forwarding**: Configurable port forwarding to internal services
- ❤️ **Health Checks**: Built-in container health monitoring
- 📦 **Easy Deployment**: Docker Compose support for quick setup
- 🛠️ **Developer Friendly**: Enhanced build and entrypoint scripts with validation

---

## 📋 Prerequisites

- **Docker** (version 20.10+)
- **Docker Compose** (optional, for easier management)
- **X11 Server** (for GUI applications)
- **VPN Credentials** (username/password for your GlobalProtect VPN)

---

## 🚀 Quick Start

### Using Docker Compose (Recommended)

1. **Clone the repository**

```bash
git clone https://github.com/ClaudioLazaro/gbconnect.git
cd gbconnect
```

2. **Configure environment variables**

```bash
cp .env.example .env
# Edit .env and set your VPNSITE
nano .env
```

3. **Allow X11 connections** (for GUI applications)

```bash
xhost +local:docker
```

4. **Start the container**

```bash
docker-compose up -d
```

5. **Connect to VPN**

```bash
docker-compose exec gbconnect /entrypoint.sh --connect
```

### Using Docker CLI

```bash
docker run -it \
  --privileged \
  --name gbconnect \
  --hostname vpn-client.local \
  -e DISPLAY=${DISPLAY} \
  -e VPNSITE=vpn.example.com \
  -v /tmp/.X11-unix:/tmp/.X11-unix \
  -v ${HOME}/.pidgin:/home/admin/.purple \
  -v ${HOME}/Shared:/Shared \
  --shm-size=2g \
  clazar/gbconnect:latest
```

---

## 🔧 Configuration

### Environment Variables

| Variable | Description | Default | Required |
|----------|-------------|---------|----------|
| `VPNSITE` | VPN server address | - | ✅ Yes |
| `FORWARD_PORT` | Port to forward | `9090` | No |
| `FORWARD_TARGET` | Target IP:PORT for forwarding | `10.104.37.160:9090` | No |
| `DISPLAY` | X11 display for GUI apps | `:0` | No |
| `TZ` | Timezone | `UTC` | No |

### Volume Mounts

| Host Path | Container Path | Purpose |
|-----------|----------------|---------|
| `/tmp/.X11-unix` | `/tmp/.X11-unix` | X11 socket for GUI |
| `./data/pidgin` | `/home/admin/.purple` | Pidgin configuration |
| `./data/shared` | `/Shared` | Shared files |

---

## 🏗️ Building from Source

### Using the build script (recommended)

```bash
# Basic build
./build.sh

# Build with custom tag
./build.sh --tag v2.0.0

# Build with embedded VPN site
./build.sh --site vpn.example.com

# Build without cache and push
./build.sh --no-cache --push

# Multi-platform build
./build.sh --platform linux/amd64,linux/arm64

# Show all options
./build.sh --help
```

### Using Docker directly

```bash
docker build -t clazar/gbconnect:latest .
```

### Using Docker Compose

```bash
docker-compose build
```

---

## 📖 Usage

### Available Commands

The entrypoint script supports the following commands:

```bash
# Connect to VPN
/entrypoint.sh --connect

# Disconnect from VPN
/entrypoint.sh --disconnect

# Check VPN status
/entrypoint.sh --status

# Show help
/entrypoint.sh --help
```

### Common Workflows

#### 1. Interactive VPN Connection

```bash
# Start container and connect
docker-compose run --rm gbconnect --connect

# Enter credentials when prompted
# Container will drop to bash shell after connection
```

#### 2. Background Service

```bash
# Start as background service
docker-compose up -d

# Connect to VPN
docker-compose exec gbconnect /entrypoint.sh --connect

# Check status
docker-compose exec gbconnect /entrypoint.sh --status

# Disconnect
docker-compose exec gbconnect /entrypoint.sh --disconnect
```

#### 3. One-time VPN Connection

```bash
docker run -it --rm \
  --privileged \
  -e VPNSITE=vpn.example.com \
  clazar/gbconnect:latest --connect
```

---

## 🖥️ GUI Applications

### Running Pidgin

```bash
# Inside the container
pidgin &
```

### Running Chromium

```bash
# Inside the container
chromium-browser --no-sandbox &
```

### Troubleshooting X11

If GUI applications don't start:

1. **Check X11 permissions**
   ```bash
   xhost +local:docker
   ```

2. **Verify DISPLAY variable**
   ```bash
   echo $DISPLAY
   ```

3. **Check X11 socket mount**
   ```bash
   ls -la /tmp/.X11-unix
   ```

---

## 🔍 Troubleshooting

### VPN Connection Issues

**Problem**: Cannot connect to VPN

```bash
# Check VPN site configuration
docker-compose exec gbconnect env | grep VPNSITE

# Check OpenConnect logs
docker-compose logs gbconnect

# Test connectivity
docker-compose exec gbconnect ping -c 3 ${VPNSITE}
```

### Network Issues

**Problem**: Cannot access internal resources after VPN connection

```bash
# Check VPN interface
docker-compose exec gbconnect ip addr show tun0

# Check routing table
docker-compose exec gbconnect ip route

# Check iptables rules
docker-compose exec gbconnect sudo iptables -t nat -L -n -v
```

### Permission Issues

**Problem**: Permission denied errors

```bash
# Check user ID mapping
docker-compose exec gbconnect id

# Fix permissions
docker-compose exec gbconnect sudo chown -R admin:admin /home/admin
```

### Container Health

```bash
# Check container health status
docker-compose ps

# Check health check logs
docker inspect gbconnect | jq '.[0].State.Health'

# Manual health check
docker-compose exec gbconnect pgrep openconnect
```

---

## 🏗️ Architecture

### Multi-Stage Build

The Dockerfile uses a multi-stage build to minimize image size:

1. **Builder Stage**: Compiles OpenConnect from source
2. **Runtime Stage**: Minimal Alpine Linux with only runtime dependencies

### Network Flow

```
[Client] → [Container:eth0] → [iptables NAT] → [tun0] → [VPN Server] → [Corporate Network]
                ↓
         [Port Forward 9090] → [Internal Service]
```

---

## 📊 Technical Details

### Base Image
- **Alpine Linux 3.19**: Lightweight and secure
- **Image Size**: ~500MB (optimized with multi-stage build)

### Key Components
- **OpenConnect**: Built from [dlenski/openconnect](https://github.com/dlenski/openconnect)
- **Python 3**: Migrated from Python 2 (EOL)
- **iptables**: Network routing and NAT
- **Pidgin + SIPE**: Corporate IM support
- **Chromium**: Web browser

### Security Features
- Non-root user execution
- Minimal attack surface (multi-stage build)
- Health checks
- Resource limits
- Capability-based security (optional)

---

## 🤝 Contributing

Contributions are welcome! Please feel free to submit a Pull Request.

### Development Setup

```bash
# Clone repository
git clone https://github.com/ClaudioLazaro/gbconnect.git
cd gbconnect

# Make changes
# Test your changes
./build.sh --no-cache

# Run tests
docker-compose up -d
docker-compose exec gbconnect /entrypoint.sh --status
```

---

## 📝 License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.

---

## 🙏 Acknowledgments

- Original fork from [gzm55/docker-vpn-client](https://github.com/gzm55/docker-vpn-client)
- [OpenConnect](https://www.infradead.org/openconnect/) by David Woodhouse
- [GlobalProtect support](https://github.com/dlenski/openconnect) by Daniel Lenski

---

## 📞 Support

- **Issues**: [GitHub Issues](https://github.com/ClaudioLazaro/gbconnect/issues)
- **Email**: claudiolazarosantos@gmail.com

---

## 📚 Additional Resources

- [OpenConnect Documentation](https://www.infradead.org/openconnect/manual.html)
- [GlobalProtect Protocol](https://github.com/dlenski/openconnect/blob/master/www/protocols.xml)
- [Docker Security Best Practices](https://docs.docker.com/engine/security/)
- [Alpine Linux Documentation](https://wiki.alpinelinux.org/)

---

<p align="center">
  Made with ❤️ by <a href="https://github.com/ClaudioLazaro">Claudio Lazaro</a>
</p>

<p align="center">
  <sub>If this project helped you, please consider giving it a ⭐️</sub>
</p>
