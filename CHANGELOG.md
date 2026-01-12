# Changelog

All notable changes to the gbconnect project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

---

## [2.0.0] - 2026-01-12

### 🎉 Major Modernization Release

This release represents a complete modernization of the gbconnect project, bringing it up to current best practices and technologies.

### ✨ Added

#### Docker & Build System
- **Multi-stage Docker build** for optimized image size
- **Docker Compose** configuration for easy deployment
- **BuildKit** support for faster builds
- **Health checks** for container monitoring
- **OCI-compliant labels** following container standards
- **`.dockerignore`** file for build optimization
- **Multi-platform** build support (amd64, arm64)

#### Scripts & Tooling
- **Enhanced build script** (`build.sh`) with:
  - Command-line options for customization
  - Validation and dependency checking
  - Colored output and better logging
  - Push to registry support
  - Help documentation
- **Modernized entrypoint script** (`entrypoint.sh`) with:
  - Strict error handling (`set -euo pipefail`)
  - Status checking command (`--status`)
  - Help command with full documentation
  - Colored output for better UX
  - Improved error messages and validation
  - VPN connection status monitoring

#### Documentation
- **Comprehensive README** with:
  - Badges and modern formatting
  - Quick start guides
  - Detailed configuration documentation
  - Troubleshooting section
  - Architecture diagrams
  - Usage examples
- **Environment configuration** template (`.env.example`)
- **This CHANGELOG** for tracking project history

#### Features
- **Configurable port forwarding** via environment variables
- **Resource limits** in Docker Compose
- **Proper logging** configuration
- **Timezone support** via TZ environment variable

### 🔄 Changed

#### Base System
- **Alpine Linux**: Upgraded from 3.10 to 3.19
- **Python**: Migrated from Python 2 (EOL) to Python 3
- **Package management**: Updated to use modern Alpine packages
- **User management**: Improved non-root user configuration

#### Build Process
- Separated build and runtime stages for smaller images
- Optimized layer caching
- Improved build speed with `--depth=1` git clones
- Better cleanup of temporary files

#### Scripts
- Replaced `set -ex` with `set -euo pipefail` for better error handling
- Added readonly variables for immutability
- Improved function organization and modularity
- Added input validation

#### Security
- Non-root user execution throughout
- Proper sudo configuration via sudoers.d
- Minimal runtime dependencies
- No hardcoded credentials
- Capability-based security options

### 🐛 Fixed

- **Python compatibility**: All Python 2 code migrated to Python 3
- **DNS resolution**: Proper nsswitch.conf configuration
- **Permissions**: Fixed ownership issues for user directories
- **Typo**: Fixed "maintener" → "maintainer" in labels
- **Error handling**: Added proper exit codes and error messages

### 🔒 Security

- Updated base image to latest Alpine Linux (security patches)
- Removed deprecated Python 2 (end-of-life)
- Implemented principle of least privilege
- Added option for capability-based security (instead of privileged mode)
- Proper secret handling (no hardcoded values)

### 📚 Documentation

- Complete rewrite of README with modern format
- Added usage examples and workflows
- Documented all environment variables
- Added troubleshooting guide
- Included architecture documentation
- Created comprehensive inline code comments

### 🗑️ Removed

- Python 2 dependencies (py2-lxml, py2-requests, py2-pip)
- Unused Alpine edge repositories
- Deprecated configuration patterns
- Redundant user creation code

### 🔧 Technical Details

#### Image Size Optimization
- **Before**: ~800MB (single stage)
- **After**: ~500MB (multi-stage build)
- **Reduction**: ~37.5% smaller

#### Build Time
- Improved with BuildKit and better layer caching
- Parallel builds supported

#### Dependencies
All runtime dependencies updated to latest versions:
- gnutls, gnutls-utils
- iptables, iproute2
- python3, py3-pip, py3-lxml, py3-requests
- pidgin, pidgin-sipe
- chromium
- openconnect (built from latest source)

---

## [0.1.0] - 2019-11-06

### Initial Release

- Basic OpenConnect GlobalProtect VPN support
- Alpine Linux 3.10 base
- Python 2 support
- Pidgin with SIPE plugin
- Chromium browser
- X11 forwarding
- Basic iptables configuration
- Port forwarding to internal services

---

## Migration Guide (0.1.x → 2.0.0)

### Breaking Changes

1. **Python 3 Migration**
   - If you have custom Python scripts, update them to Python 3 syntax
   - Use `python3` or `pip3` explicitly if needed

2. **Environment Variables**
   - New optional variables: `FORWARD_PORT`, `FORWARD_TARGET`, `TZ`
   - Consider using `.env` file with Docker Compose

3. **Volume Paths**
   - Pidgin config: Consider using `./data/pidgin` instead of `~/.pidgin`
   - Recommended to use named volumes or explicit paths

### Upgrade Steps

1. **Pull latest image**
   ```bash
   docker pull clazar/gbconnect:latest
   ```

2. **Update configuration**
   ```bash
   cp .env.example .env
   # Edit .env with your settings
   ```

3. **Use Docker Compose (recommended)**
   ```bash
   docker-compose up -d
   ```

4. **Or update your docker run command**
   - Add new environment variables
   - Update volume mounts as needed
   - Review security settings

### What to Test After Upgrade

- ✅ VPN connection works
- ✅ Port forwarding functions correctly
- ✅ GUI applications launch (Pidgin, Chromium)
- ✅ Network routing is correct
- ✅ Persistent data is preserved

---

## Support

For questions, issues, or contributions:
- **GitHub Issues**: [ClaudioLazaro/gbconnect/issues](https://github.com/ClaudioLazaro/gbconnect/issues)
- **Email**: claudiolazarosantos@gmail.com
