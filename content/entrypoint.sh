#!/bin/bash
# Modernized entrypoint script for gbconnect
# OpenConnect GlobalProtect VPN client

set -euo pipefail

# =============================================================================
# Configuration
# =============================================================================

readonly SUDO=/usr/bin/sudo
readonly OPENCONNECT=/usr/local/sbin/openconnect
readonly IPTABLES=/sbin/iptables
readonly PKILL=/usr/bin/pkill
readonly SCRIPT_NAME="$(basename "${BASH_SOURCE[0]}")"

# Colors for output (if terminal supports it)
if [[ -t 1 ]]; then
    readonly COLOR_RED='\033[0;31m'
    readonly COLOR_GREEN='\033[0;32m'
    readonly COLOR_YELLOW='\033[0;33m'
    readonly COLOR_BLUE='\033[0;34m'
    readonly COLOR_RESET='\033[0m'
else
    readonly COLOR_RED=''
    readonly COLOR_GREEN=''
    readonly COLOR_YELLOW=''
    readonly COLOR_BLUE=''
    readonly COLOR_RESET=''
fi

# =============================================================================
# Helper Functions
# =============================================================================

log_info() {
    echo -e "${COLOR_BLUE}[INFO]${COLOR_RESET} $*"
}

log_success() {
    echo -e "${COLOR_GREEN}[SUCCESS]${COLOR_RESET} $*"
}

log_warning() {
    echo -e "${COLOR_YELLOW}[WARNING]${COLOR_RESET} $*" >&2
}

log_error() {
    echo -e "${COLOR_RED}[ERROR]${COLOR_RESET} $*" >&2
}

show_help() {
    cat << EOF
${COLOR_BLUE}gbconnect${COLOR_RESET} - OpenConnect GlobalProtect VPN Client

${COLOR_YELLOW}USAGE:${COLOR_RESET}
    ${SCRIPT_NAME} [COMMAND] [OPTIONS]

${COLOR_YELLOW}COMMANDS:${COLOR_RESET}
    -c, --connect       Connect to VPN and apply iptables rules
    -d, --disconnect    Disconnect from VPN
    -s, --status        Show VPN connection status
    -h, --help          Show this help message

${COLOR_YELLOW}ENVIRONMENT VARIABLES:${COLOR_RESET}
    VPNSITE            VPN server address (required for connection)
    FORWARD_PORT       Port to forward (default: 9090)
    FORWARD_TARGET     Target IP:PORT for forwarding (default: 10.104.37.160:9090)

${COLOR_YELLOW}EXAMPLES:${COLOR_RESET}
    # Connect to VPN
    ${SCRIPT_NAME} --connect

    # Check connection status
    ${SCRIPT_NAME} --status

    # Disconnect from VPN
    ${SCRIPT_NAME} --disconnect

${COLOR_YELLOW}NOTES:${COLOR_RESET}
    - VPN credentials will be requested interactively
    - Port forwarding is configured automatically on connection
    - Use Ctrl+C to disconnect and exit

EOF
}

check_vpn_status() {
    if pgrep -x openconnect > /dev/null 2>&1; then
        return 0
    else
        return 1
    fi
}

show_status() {
    log_info "Checking VPN connection status..."

    if check_vpn_status; then
        local pid
        pid=$(pgrep -x openconnect)
        log_success "VPN is connected (PID: ${pid})"

        # Show network interface information
        if command -v ip > /dev/null 2>&1; then
            log_info "VPN interface details:"
            ip addr show tun0 2>/dev/null || log_warning "Could not retrieve tun0 interface information"
        fi

        return 0
    else
        log_warning "VPN is not connected"
        return 1
    fi
}

# =============================================================================
# Main Functions
# =============================================================================

connect_vpn() {
    log_info "Starting VPN connection process..."

    # Validate VPNSITE environment variable
    if [[ -z "${VPNSITE:-}" ]]; then
        log_error "VPNSITE environment variable is not set"
        log_info "Please set VPNSITE to your VPN server address"
        exit 1
    fi

    # Check if already connected
    if check_vpn_status; then
        log_warning "VPN is already connected. Disconnect first if you want to reconnect."
        show_status
        exec /bin/bash
        return 0
    fi

    # Start OpenConnect
    log_info "Connecting to VPN: ${VPNSITE}"
    log_info "Protocol: GlobalProtect (no DTLS)"

    if ! ${SUDO} ${OPENCONNECT} --protocol=gp "${VPNSITE}" --no-dtls -b; then
        log_error "Failed to start OpenConnect VPN connection"
        exit 1
    fi

    # Wait for VPN interface to be ready
    log_info "Waiting for VPN interface to initialize..."
    local max_attempts=10
    local attempt=0

    while ! ip link show tun0 > /dev/null 2>&1; do
        attempt=$((attempt + 1))
        if [[ ${attempt} -ge ${max_attempts} ]]; then
            log_error "VPN interface (tun0) did not come up within expected time"
            disconnect_vpn
            exit 1
        fi
        sleep 1
    done

    log_success "VPN interface is ready"

    # Configure iptables rules
    log_info "Applying iptables rules..."

    # Enable NAT masquerading for VPN traffic
    if ! ${SUDO} ${IPTABLES} -t nat -A POSTROUTING -o tun0 -j MASQUERADE; then
        log_error "Failed to configure NAT masquerading"
        disconnect_vpn
        exit 1
    fi

    # Configure port forwarding if specified
    local forward_port="${FORWARD_PORT:-9090}"
    local forward_target="${FORWARD_TARGET:-10.104.37.160:9090}"

    log_info "Setting up port forwarding: ${forward_port} -> ${forward_target}"

    if ! ${SUDO} ${IPTABLES} -A PREROUTING -t nat -i eth0 -p tcp --dport "${forward_port}" -j DNAT --to "${forward_target}"; then
        log_warning "Failed to configure port forwarding (non-critical)"
    fi

    if ! ${SUDO} ${IPTABLES} -A FORWARD -i eth0 -j ACCEPT; then
        log_warning "Failed to configure packet forwarding (non-critical)"
    fi

    log_success "VPN connection established successfully!"
    log_info "You are now connected to ${VPNSITE}"
    log_info ""
    show_status
    log_info ""
    log_info "Press Ctrl+C to disconnect and exit, or use: ${SCRIPT_NAME} --disconnect"

    # Drop into interactive bash shell
    exec /bin/bash
}

disconnect_vpn() {
    log_info "Disconnecting from VPN..."

    if ! check_vpn_status; then
        log_warning "VPN is not connected"
        exec /bin/bash
        return 0
    fi

    # Send SIGINT to openconnect for graceful shutdown
    if ${SUDO} ${PKILL} -SIGINT openconnect; then
        log_success "VPN disconnected successfully"
    else
        log_error "Failed to disconnect VPN"
        exit 1
    fi

    # Wait for process to terminate
    sleep 2

    if check_vpn_status; then
        log_warning "VPN process still running, forcing termination..."
        ${SUDO} ${PKILL} -SIGKILL openconnect || true
    fi

    log_info "Cleanup complete"
    exec /bin/bash
}

# =============================================================================
# Main Entry Point
# =============================================================================

main() {
    local command="${1:-}"

    case "${command}" in
        -c|--connect)
            connect_vpn
            ;;
        -d|--disconnect)
            disconnect_vpn
            ;;
        -s|--status)
            show_status
            exec /bin/bash
            ;;
        -h|--help|help)
            show_help
            exit 0
            ;;
        "")
            log_error "No command specified"
            show_help
            exit 1
            ;;
        *)
            log_error "Unknown command: '${command}'"
            log_info "Run '${SCRIPT_NAME} --help' for usage information"
            exit 1
            ;;
    esac
}

# Run main function
main "$@"
