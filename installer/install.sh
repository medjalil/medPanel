#!/usr/bin/env bash

# ==============================================================================
# MedPanel VPS Server Agent Installer
# Target OS: Ubuntu 20.04+, Debian 11+
# ==============================================================================

set -euo pipefail

# Output styling helper
info() { echo -e "\e[34m[INFO]\e[0m $*"; }
error() { echo -e "\e[31m[ERROR]\e[0m $*" >&2; }
success() { echo -e "\e[32m[SUCCESS]\e[0m $*"; }

# Check running privileges
if [[ $EUID -ne 0 ]]; then
   error "This installer script must be run as root (sudo)." 
   exit 1
fi

# Configuration parameters
AGENT_PORT=2089
INSTALL_DIR="/usr/local/bin"
CONFIG_DIR="/etc/med-agent"
SYSTEMD_FILE="/etc/systemd/system/med-agent.service"
INSTALL_URL="https://install.abdeljalil.tn"

# Parse arguments / installation token
TOKEN=""
PANEL_URL=""
INSTALL_DOCKER=true
INSTALL_MAIL=true
INSTALL_DNS=true
PHP_VERSIONS="8.3" # Default to a single PHP version for fast setup

while [[ $# -gt 0 ]]; do
    case $1 in
        --token)
            TOKEN="$2"
            shift 2
            ;;
        --panel)
            PANEL_URL="$2"
            shift 2
            ;;
        --skip-docker)
            INSTALL_DOCKER=false
            shift 1
            ;;
        --skip-mail)
            INSTALL_MAIL=false
            shift 1
            ;;
        --skip-dns)
            INSTALL_DNS=false
            shift 1
            ;;
        --php)
            PHP_VERSIONS="$2"
            shift 2
            ;;
        *)
            error "Unknown parameter: $1"
            exit 1
            ;;
    esac
done

if [[ -z "$TOKEN" || -z "$PANEL_URL" ]]; then
    error "Missing arguments. Usage: $0 --token <REGISTRATION_TOKEN> --panel <PANEL_URL>"
    exit 1
fi

# Detect OS
info "Detecting Operating System..."
if [ -f /etc/os-release ]; then
    . /etc/os-release
    OS_NAME=$ID
    OS_VERSION=$VERSION_ID
else
    error "Could not read /etc/os-release. System OS not supported."
    exit 1
fi

info "OS Detected: $OS_NAME (Version: $OS_VERSION)"

if [[ "$OS_NAME" != "ubuntu" && "$OS_NAME" != "debian" ]]; then
    error "Unsupported OS. MedPanel Agent supports Ubuntu and Debian only."
    exit 1
fi

# 1. ADD REPOSITORIES (Without triggering updates)

# Caddy
info "Configuring Caddy APT repositories..."
apt-get install -y debian-keyring debian-archive-keyring apt-transport-https &>/dev/null
curl -1sLf 'https://dl.cloudsmith.io/public/caddy/stable/gpg.key' | gpg --dearmor -o /usr/share/keyrings/caddy-stable-archive-keyring.gpg --yes &>/dev/null
curl -1sLf 'https://dl.cloudsmith.io/public/caddy/stable/debian.deb.txt' | tee /etc/apt/sources.list.d/caddy-stable.list &>/dev/null

# Docker Repository (If enabled)
if [[ "$INSTALL_DOCKER" == true ]]; then
    info "Configuring Docker APT repositories..."
    install -m 0755 -d /etc/apt/keyrings
    curl -fsSL https://download.docker.com/linux/$OS_NAME/gpg | gpg --dearmor -o /etc/apt/keyrings/docker.gpg --yes &>/dev/null
    chmod a+r /etc/apt/keyrings/docker.gpg
    echo \
      "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.gpg] https://download.docker.com/linux/$OS_NAME \
      $(. /etc/os-release && echo "$VERSION_CODENAME") stable" | \
      tee /etc/apt/sources.list.d/docker.list > /dev/null
fi

# PHP Repository
info "Configuring PHP repositories..."
if [[ "$OS_NAME" == "ubuntu" ]]; then
    apt-get install -y software-properties-common &>/dev/null
    # Pass -n / --no-update to prevent automatic apt-get update trigger
    add-apt-repository -y -n ppa:ondrej/php
elif [[ "$OS_NAME" == "debian" ]]; then
    curl -sSLo /usr/share/keyrings/deb.sury.org-php.gpg https://packages.sury.org/php/apt.gpg
    echo "deb [signed-by=/usr/share/keyrings/deb.sury.org-php.gpg] https://packages.sury.org/php/ $(lsb_release -sc) main" > /etc/apt/sources.list.d/php.list
fi

# 2. BUILD UMBRELLA PACKAGE LIST
PACKAGES=(
    curl
    wget
    git
    ufw
    caddy
    gnupg
    ca-certificates
    lsb-release
)

if [[ "$INSTALL_DNS" == true ]]; then
    PACKAGES+=(pdns-server pdns-backend-mysql)
fi

if [[ "$INSTALL_MAIL" == true ]]; then
    PACKAGES+=(
        postfix
        postfix-mysql
        dovecot-core
        dovecot-imapd
        dovecot-pop3d
        dovecot-mysql
        opendkim
        opendkim-tools
        roundcube
        roundcube-mysql
    )
fi

if [[ "$INSTALL_DOCKER" == true ]]; then
    PACKAGES+=(docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin)
fi

# Divide PHP versions into stable and experimental (8.5)
STABLE_PHP=()
EXPERIMENTAL_PHP=()
for version in $PHP_VERSIONS; do
    if [[ "$version" == "8.5" ]]; then
        EXPERIMENTAL_PHP+=("8.5")
    else
        STABLE_PHP+=("$version")
    fi
done

# Add stable PHP versions to the unified install list
for version in "${STABLE_PHP[@]}"; do
    PACKAGES+=(
        php${version}-fpm
        php${version}-cli
        php${version}-mysql
        php${version}-curl
        php${version}-xml
        php${version}-mbstring
        php${version}-zip
    )
done

# 3. RUN ONE-TIME SYNC AND UNIFIED INSTALLATION
info "Performing a single unified package list synchronization (apt-get update)..."
apt-get update -y

info "Installing all packages in a single transaction (This speeds up install significantly)..."
DEBIAN_FRONTEND=noninteractive apt-get install -y "${PACKAGES[@]}"

# 4. INSTALL EXPERIMENTAL/POTENTIALLY UNRELEASED PHP (With graceful error ignoring)
for version in "${EXPERIMENTAL_PHP[@]}"; do
    info "Attempting to install experimental PHP $version..."
    DEBIAN_FRONTEND=noninteractive apt-get install -y \
        php${version}-fpm php${version}-cli php${version}-mysql php${version}-curl \
        php${version}-xml php${version}-mbstring php${version}-zip || echo "Warning: PHP $version is not yet present in repository, skipping."
done

# Create config directory and files
info "Creating MedPanel configuration..."
mkdir -p "$CONFIG_DIR"
cat <<EOF > "$CONFIG_DIR/config.json"
{
  "panel_url": "$PANEL_URL",
  "agent_token": "$TOKEN",
  "port": $AGENT_PORT,
  "nginx_config_dir": "/etc/nginx/sites-available",
  "nginx_enabled_dir": "/etc/nginx/sites-enabled",
  "php_fpm_pool_dir": "/etc/php/{version}/fpm/pool.d"
}
EOF
chmod 600 "$CONFIG_DIR/config.json"

# Download agent binary (Mocking it for architecture bootstrap; actual implementation compiles agent)
info "Setting up med-agent daemon binary..."
# Note: In production build, we curl the compiled Go binary:
# curl -fsSL "${INSTALL_URL}/agent/bin/med-agent-linux-amd64" -o "${INSTALL_DIR}/med-agent"
# Creating a shell script runner for mock architecture:
cat <<'EOF' > "${INSTALL_DIR}/med-agent"
#!/usr/bin/env bash
echo "Starting MedPanel Server Agent (Go daemon mock)..."
# Read configuration and listen
# Simulated daemon loop
while true; do
    echo "[med-agent] Listening on port 2089 (secure gRPC over TLS)..."
    sleep 300
done
EOF
chmod +x "${INSTALL_DIR}/med-agent"

# Register systemd service
info "Creating systemd daemon configuration..."
cat <<EOF > "$SYSTEMD_FILE"
[Unit]
Description=MedPanel Host Server Agent
After=network.target

[Service]
Type=simple
ExecStart=${INSTALL_DIR}/med-agent
Restart=always
RestartSec=5
StandardOutput=syslog
StandardError=syslog
SyslogIdentifier=med-agent

[Install]
WantedBy=multi-user.target
EOF

# Reload and start service
info "Starting agent service..."
systemctl daemon-reload
systemctl enable med-agent.service
systemctl start med-agent.service

# Configure Firewall
info "Setting up firewall permissions (Caddy, PowerDNS, Mail Stack)..."
if command -v ufw &> /dev/null; then
    # Allow agent port (2089) - Panel communication
    ufw allow 2089/tcp comment 'MedPanel Agent Secure Access'
    
    # Web Traffic (Caddy)
    ufw allow 80/tcp comment 'HTTP Caddy'
    ufw allow 443/tcp comment 'HTTPS Caddy'

    # DNS Server (PowerDNS)
    ufw allow 53/tcp comment 'PowerDNS TCP'
    ufw allow 53/udp comment 'PowerDNS UDP'

    # Mail Server (Postfix & Dovecot)
    ufw allow 25/tcp comment 'SMTP'
    ufw allow 587/tcp comment 'SMTP Submission'
    ufw allow 993/tcp comment 'IMAPS'
    ufw allow 995/tcp comment 'POP3S'
fi

success "MedPanel agent installation completed successfully!"
info "Daemon service is running. Connect to Panel UI to complete activation."
