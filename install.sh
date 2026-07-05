#!/bin/bash
# o.lan — Install script for Libre Office on-demand remote desktop
# Run: sudo bash install.sh
# Tested on: Debian 12 / Ubuntu 22.04+

set -e

# ─── Config ─────────────────────────────────────────────────────────
DOMAIN="${DOMAIN:-o.lan}"
USER="${SUDO_USER:-$(logname 2>/dev/null || echo "$USER")}"
HOME_DIR="$(eval echo ~$USER)"
WEB_DIR="${WEB_DIR:-/var/www/html/office}"
NGINX_SITE="${NGINX_SITE:-/etc/nginx/sites-available/$DOMAIN}"
PHP_VERSION="${PHP_VERSION:-8.4}"
PHP_SOCK="${PHP_SOCK:-/run/php/php${PHP_VERSION}-fpm.sock}"
ALLOW_SUBNET="${ALLOW_SUBNET:-192.168.1.0/24}"
SSL_CERT="${SSL_CERT:-/etc/ssl/certs/${DOMAIN}-fullchain.pem}"
SSL_KEY="${SSL_KEY:-/etc/ssl/private/${DOMAIN}-key.pem}"

SRC_DIR="$(cd "$(dirname "$0")" && pwd)"
FILES_WEB_SRC="$SRC_DIR/web"
FILES_SERVER_SRC="$SRC_DIR/server"
FILES_NGINX_SRC="$SRC_DIR/web/nginx/o.lan.conf"

echo "==> o.lan Installer"
echo "    Domain:       $DOMAIN"
echo "    User:         $USER"
echo "    Web dir:      $WEB_DIR"
echo "    PHP socket:   $PHP_SOCK"
echo "    Allow subnet: $ALLOW_SUBNET"
echo "    SSL cert:     $SSL_CERT"
echo "    SSL key:      $SSL_KEY"
echo ""

# ─── Root check ─────────────────────────────────────────────────────
if [ "$EUID" -ne 0 ]; then
    echo "Please run as root (use sudo)."
    exit 1
fi

# ─── Install dependencies ───────────────────────────────────────────
echo "==> Installing system dependencies..."
apt-get update
apt-get install -y \
    xvfb x11vnc x11-utils xdotool \
    openbox tint2 \
    libreoffice-gtk3 libreoffice-writer libreoffice-calc libreoffice-impress \
    python3 python3-pip \
    nginx php${PHP_VERSION}-fpm \
    novnc websockify \
    curl wget sudo

# ─── Create user directories ────────────────────────────────────────
mkdir -p "$HOME_DIR/.config/openbox"
mkdir -p "$HOME_DIR/.config/tint2"

# ─── Install openbox config (shortcuts + menu) ─────────────────────
if [ -f "$FILES_SERVER_SRC/rc.xml" ]; then
    cp "$FILES_SERVER_SRC/rc.xml" "$HOME_DIR/.config/openbox/"
fi
if [ -f "$FILES_SERVER_SRC/menu.xml" ]; then
    cp "$FILES_SERVER_SRC/menu.xml" "$HOME_DIR/.config/openbox/"
fi
chown -R "$USER:$USER" "$HOME_DIR/.config/openbox/"

# ─── Install web files ──────────────────────────────────────────────
echo "==> Installing web files to $WEB_DIR..."
mkdir -p "$WEB_DIR"
cp "$FILES_WEB_SRC/index.html" "$WEB_DIR/"
cp "$FILES_WEB_SRC/office.php" "$WEB_DIR/"
cp "$FILES_WEB_SRC/status.php" "$WEB_DIR/"
cp "$FILES_WEB_SRC/heartbeat.php" "$WEB_DIR/"
cp "$FILES_WEB_SRC/office-offline.html" "$WEB_DIR/"
chown -R "$USER:www-data" "$WEB_DIR" 2>/dev/null || chown -R "$USER" "$WEB_DIR"
chmod 755 "$WEB_DIR"/*.php "$WEB_DIR"/*.html 2>/dev/null || true

# ─── Install server scripts ─────────────────────────────────────────
echo "==> Installing server scripts to $HOME_DIR..."
cp "$FILES_SERVER_SRC/office-session.sh" "$HOME_DIR/"
cp "$FILES_SERVER_SRC/idle-check.sh" "$HOME_DIR/office/" 2>/dev/null || {
    mkdir -p "$HOME_DIR/office"
    cp "$FILES_SERVER_SRC/idle-check.sh" "$HOME_DIR/office/"
}
chmod +x "$HOME_DIR/office-session.sh" "$HOME_DIR/office/idle-check.sh"
chown -R "$USER:$USER" "$HOME_DIR/office-session.sh" "$HOME_DIR/office/"

# ─── Install systemd service ───────────────────────────────────────
echo "==> Installing systemd service..."
sed -e "s|YOUR_USER|$USER|g" \
    -e "s|PATH_TO|$HOME_DIR|g" \
    "$FILES_SERVER_SRC/office-session.service" > /etc/systemd/system/office-session.service

# Install idle timer
sed -e "s|PATH_TO|$HOME_DIR/office|g" \
    "$FILES_SERVER_SRC/vnc-idle.service" > /etc/systemd/system/office-idle.service
cp "$FILES_SERVER_SRC/vnc-idle.timer" /etc/systemd/system/office-idle.timer

systemctl daemon-reload

# ─── Install Nginx config ───────────────────────────────────────────
echo "==> Installing Nginx config..."
if [ -f "$FILES_NGINX_SRC" ]; then
    sed -e "s/DOMAIN/$DOMAIN/g" \
        -e "s|WEB_ROOT|$WEB_DIR|g" \
        -e "s|PHP_SOCK|$PHP_SOCK|g" \
        -e "s/ALLOW_SUBNET/$ALLOW_SUBNET/g" \
        -e "s|SSL_CERT|$SSL_CERT|g" \
        -e "s|SSL_KEY|$SSL_KEY|g" \
        "$FILES_NGINX_SRC" > "$NGINX_SITE"
    ln -sf "$NGINX_SITE" "/etc/nginx/sites-enabled/$DOMAIN"
fi

# ─── Sudoers for web user ───────────────────────────────────────────
echo "==> Configuring sudoers for www-data..."
echo "www-data ALL=(root) NOPASSWD: /bin/systemctl start office-session.service" > /etc/sudoers.d/o-lan
echo "www-data ALL=(root) NOPASSWD: /bin/systemctl stop office-session.service" >> /etc/sudoers.d/o-lan
echo "www-data ALL=(root) NOPASSWD: /bin/systemctl is-active office-session.service" >> /etc/sudoers.d/o-lan
chmod 440 /etc/sudoers.d/o-lan

# ─── Done ───────────────────────────────────────────────────────────
echo ""
echo "==> Installation complete!"
echo ""
echo "Next steps:"
echo "  1. Review Nginx config:  $NGINX_SITE"
echo "     (adjust allow subnet, etc.)"
echo ""
echo "  2. Configure SSL (optional but recommended):"
echo "     Install mkcert:  sudo apt install mkcert && mkcert -install"
echo "     Generate cert:"
echo "       sudo mkcert -cert-file $SSL_CERT \\"
echo "                    -key-file $SSL_KEY \\"
echo "                    $DOMAIN '*.$DOMAIN' localhost 127.0.0.1"
echo "       sudo mkdir -p /etc/ssl/private"
echo "     Restart Nginx:  sudo systemctl restart nginx"
echo ""
echo "  3. Start services:"
echo "     sudo systemctl enable --now office-idle.timer"
echo "     sudo systemctl restart nginx"
echo ""
echo "  4. Access:  https://$DOMAIN"
echo ""
echo "  5. Add $DOMAIN to your DNS (e.g. /etc/hosts or dnsmasq):"
echo "     echo 'address=/$DOMAIN/YOUR_SERVER_IP' >> /etc/dnsmasq.d/$DOMAIN.conf"
echo ""
