#!/usr/bin/env bash

set -euo pipefail

readonly VENV_DIR="${HOME}/.venvs/devtools"
readonly DOCKER_KEYRING="/etc/apt/keyrings/docker.asc"
readonly DOCKER_LIST="/etc/apt/sources.list.d/docker.list"

log_info() { echo "[INFO] $*"; }
log_skip() { echo "[SKIP] $*"; }
log_ok() { echo "[ OK ] $*"; }
die() {
    echo "[FAIL] $*" >&2
    exit 1
}

apt_install() {
    sudo apt-get update -qq
    sudo DEBIAN_FRONTEND=noninteractive \
        apt-get install -y -qq --no-install-recommends "$@"
}

check_os() {
    [[ -r /etc/os-release ]] || die "Cannot detect the operating system."
    . /etc/os-release
    case "${ID}" in
        ubuntu | debian) log_info "Detected ${PRETTY_NAME}" ;;
        *) die "Only Ubuntu and Debian are supported, found: ${ID}" ;;
    esac
}

setup_docker_repo() {
    if [[ -f "${DOCKER_LIST}" ]]; then
        return
    fi
    log_info "Adding the official Docker repository..."
    apt_install ca-certificates curl
    sudo install -m 0755 -d /etc/apt/keyrings
    sudo curl -fsSL "https://download.docker.com/linux/${ID}/gpg" \
        -o "${DOCKER_KEYRING}"
    sudo chmod a+r "${DOCKER_KEYRING}"
    echo "deb [arch=$(dpkg --print-architecture) signed-by=${DOCKER_KEYRING}]" \
        "https://download.docker.com/linux/${ID} ${VERSION_CODENAME} stable" |
        sudo tee "${DOCKER_LIST}" >/dev/null
}

install_docker() {
    if command -v docker >/dev/null 2>&1; then
        log_skip "Docker is already installed"
        return
    fi
    setup_docker_repo
    log_info "Installing Docker..."
    apt_install docker-ce docker-ce-cli containerd.io docker-buildx-plugin
    sudo usermod -aG docker "$(id -un)"
    log_ok "Docker installed (log in again to use it without sudo)"
}

install_compose() {
    if docker compose version >/dev/null 2>&1; then
        log_skip "Docker Compose is already installed"
        return
    fi
    setup_docker_repo
    log_info "Installing Docker Compose..."
    apt_install docker-compose-plugin
    log_ok "Docker Compose installed"
}

python_version_ok() {
    python3 -c 'import sys; sys.exit(sys.version_info < (3, 9))' 2>/dev/null
}

install_python() {
    if python_version_ok &&
        python3 -c 'import ensurepip, pip, venv' 2>/dev/null; then
        log_skip "Python 3.9+ with pip and venv is already installed"
        return
    fi
    log_info "Installing Python, pip and venv..."
    apt_install python3 python3-pip python3-venv
    python_version_ok || die "Python 3.9+ is required, use a newer OS release."
    log_ok "Python installed"
}

install_django() {
    if "${VENV_DIR}/bin/python" -c 'import django' 2>/dev/null; then
        log_skip "Django is already installed"
        return
    fi
    log_info "Installing Django into ${VENV_DIR}..."
    python3 -m venv "${VENV_DIR}"
    "${VENV_DIR}/bin/pip" install --quiet django
    log_ok "Django installed"
}

print_summary() {
    echo
    echo "Installed versions:"
    docker --version
    docker compose version
    python3 --version
    echo "Django $("${VENV_DIR}/bin/python" -m django --version)"
    echo "Activate Django: source ${VENV_DIR}/bin/activate"
}

main() {
    check_os
    install_docker
    install_compose
    install_python
    install_django
    print_summary
}

main "$@"
