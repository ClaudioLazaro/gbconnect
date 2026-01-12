#!/bin/bash
# Modernized build script for gbconnect Docker image
# OpenConnect GlobalProtect VPN client

set -euo pipefail

# =============================================================================
# Configuration
# =============================================================================

readonly SCRIPT_NAME="$(basename "${BASH_SOURCE[0]}")"
readonly DEFAULT_USERNAME="clazar"
readonly DEFAULT_IMAGE="gbconnect"
readonly DEFAULT_TAG="latest"

# Colors for output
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
${COLOR_BLUE}${SCRIPT_NAME}${COLOR_RESET} - Build gbconnect Docker image

${COLOR_YELLOW}USAGE:${COLOR_RESET}
    ${SCRIPT_NAME} [OPTIONS]

${COLOR_YELLOW}OPTIONS:${COLOR_RESET}
    -u, --username USERNAME    Docker registry username (default: ${DEFAULT_USERNAME})
    -i, --image IMAGE          Image name (default: ${DEFAULT_IMAGE})
    -t, --tag TAG              Image tag (default: ${DEFAULT_TAG})
    -s, --site VPNSITE         VPN site to embed in image (optional)
    --no-cache                 Build without using cache
    --push                     Push image to registry after build
    --platform PLATFORM        Target platform (e.g., linux/amd64,linux/arm64)
    -h, --help                 Show this help message

${COLOR_YELLOW}EXAMPLES:${COLOR_RESET}
    # Basic build
    ${SCRIPT_NAME}

    # Build with custom tag
    ${SCRIPT_NAME} --tag v2.0.0

    # Build with embedded VPN site
    ${SCRIPT_NAME} --site vpn.example.com

    # Build without cache and push
    ${SCRIPT_NAME} --no-cache --push

    # Build for multiple platforms
    ${SCRIPT_NAME} --platform linux/amd64,linux/arm64

${COLOR_YELLOW}ENVIRONMENT VARIABLES:${COLOR_RESET}
    DOCKER_USERNAME            Override default username
    DOCKER_BUILDKIT            Enable Docker BuildKit (recommended: 1)

EOF
}

check_dependencies() {
    log_info "Checking dependencies..."

    if ! command -v docker > /dev/null 2>&1; then
        log_error "Docker is not installed or not in PATH"
        log_info "Please install Docker from: https://docs.docker.com/get-docker/"
        exit 1
    fi

    log_success "All dependencies are available"
}

validate_dockerfile() {
    log_info "Validating Dockerfile..."

    if [[ ! -f "Dockerfile" ]]; then
        log_error "Dockerfile not found in current directory"
        exit 1
    fi

    if [[ ! -d "content" ]]; then
        log_error "content/ directory not found"
        log_info "The content directory should contain entrypoint.sh"
        exit 1
    fi

    if [[ ! -f "content/entrypoint.sh" ]]; then
        log_error "content/entrypoint.sh not found"
        exit 1
    fi

    log_success "Dockerfile and required files validated"
}

build_image() {
    local username="$1"
    local image="$2"
    local tag="$3"
    local vpn_site="$4"
    local no_cache="$5"
    local platform="$6"

    local full_image="${username}/${image}:${tag}"

    log_info "Building Docker image: ${full_image}"

    local build_args=(
        "build"
        "-t" "${full_image}"
    )

    # Add VPN site build argument if provided
    if [[ -n "${vpn_site}" ]]; then
        log_info "Embedding VPN site: ${vpn_site}"
        build_args+=("--build-arg" "V_SITE=${vpn_site}")
    fi

    # Add no-cache flag if requested
    if [[ "${no_cache}" == "true" ]]; then
        log_info "Building without cache"
        build_args+=("--no-cache")
    fi

    # Add platform flag if provided
    if [[ -n "${platform}" ]]; then
        log_info "Building for platform(s): ${platform}"
        build_args+=("--platform" "${platform}")
    fi

    # Add context
    build_args+=(".")

    # Show build command
    log_info "Running: docker ${build_args[*]}"
    echo ""

    # Execute build
    if docker "${build_args[@]}"; then
        log_success "Image built successfully: ${full_image}"
        return 0
    else
        log_error "Build failed"
        return 1
    fi
}

push_image() {
    local username="$1"
    local image="$2"
    local tag="$3"

    local full_image="${username}/${image}:${tag}"

    log_info "Pushing image to registry: ${full_image}"

    if docker push "${full_image}"; then
        log_success "Image pushed successfully"
        return 0
    else
        log_error "Push failed"
        log_info "Make sure you are logged in: docker login"
        return 1
    fi
}

show_image_info() {
    local username="$1"
    local image="$2"
    local tag="$3"

    local full_image="${username}/${image}:${tag}"

    echo ""
    log_success "Build complete!"
    echo ""
    log_info "Image: ${full_image}"

    # Show image size if available
    if docker images "${full_image}" --format "{{.Size}}" > /dev/null 2>&1; then
        local size
        size=$(docker images "${full_image}" --format "{{.Size}}")
        log_info "Size: ${size}"
    fi

    echo ""
    log_info "To run the container:"
    echo "  docker run -it --privileged ${full_image}"
    echo ""
    log_info "To push to registry:"
    echo "  docker push ${full_image}"
    echo ""
}

# =============================================================================
# Main Function
# =============================================================================

main() {
    local username="${DOCKER_USERNAME:-${DEFAULT_USERNAME}}"
    local image="${DEFAULT_IMAGE}"
    local tag="${DEFAULT_TAG}"
    local vpn_site=""
    local no_cache="false"
    local push="false"
    local platform=""

    # Parse command line arguments
    while [[ $# -gt 0 ]]; do
        case "$1" in
            -u|--username)
                username="$2"
                shift 2
                ;;
            -i|--image)
                image="$2"
                shift 2
                ;;
            -t|--tag)
                tag="$2"
                shift 2
                ;;
            -s|--site)
                vpn_site="$2"
                shift 2
                ;;
            --no-cache)
                no_cache="true"
                shift
                ;;
            --push)
                push="true"
                shift
                ;;
            --platform)
                platform="$2"
                shift 2
                ;;
            -h|--help)
                show_help
                exit 0
                ;;
            *)
                log_error "Unknown option: $1"
                show_help
                exit 1
                ;;
        esac
    done

    # Enable BuildKit for better performance
    export DOCKER_BUILDKIT=1

    # Run pre-build checks
    check_dependencies
    validate_dockerfile

    echo ""

    # Build the image
    if ! build_image "${username}" "${image}" "${tag}" "${vpn_site}" "${no_cache}" "${platform}"; then
        exit 1
    fi

    # Push if requested
    if [[ "${push}" == "true" ]]; then
        echo ""
        if ! push_image "${username}" "${image}" "${tag}"; then
            exit 1
        fi
    fi

    # Show final information
    show_image_info "${username}" "${image}" "${tag}"
}

# Run main function
main "$@"
