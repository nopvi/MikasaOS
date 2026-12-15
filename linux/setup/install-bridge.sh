#!/usr/bin/env bash
# ═══════════════════════════════════════════════════════════════
#  ParrotOS — Install Bridge Client in Chroot
#
#  Installs the Python bridge daemon and systemd service
#  that connects Linux apps to Android hardware APIs.
# ═══════════════════════════════════════════════════════════════

set -e

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
BRIDGE_DIR="$SCRIPT_DIR/../bridge-client"
CONFIG_DIR="$SCRIPT_DIR/../config"

echo "╔══════════════════════════════════════════╗"
echo "║    ParrotOS — Installing Bridge Client    ║"
echo "╚══════════════════════════════════════════╝"
echo ""

# ── Install Python dependencies ──
echo "[1/4] Installing Python 3..."
export DEBIAN_FRONTEND=noninteractive
apt-get install -y --no-install-recommends python3 python3-pip python3-dbus 2>/dev/null || true

# ── Copy bridge daemon ──
echo "[2/4] Installing bridge daemon..."
cp "$BRIDGE_DIR/parrotos-bridge.py" /usr/local/bin/parrotos-bridge
chmod +x /usr/local/bin/parrotos-bridge

# ── Copy phoc config ──
echo "[3/4] Installing phoc configuration..."
mkdir -p /etc/parrotos
cp "$CONFIG_DIR/phoc.ini" /etc/parrotos/phoc.ini

# ── Install systemd service ──
echo "[4/4] Installing systemd service..."
cp "$CONFIG_DIR/parrotos-bridge.service" /etc/systemd/system/
systemctl daemon-reload 2>/dev/null || true
systemctl enable parrotos-bridge.service 2>/dev/null || true

# ── Create bridge socket directory ──
mkdir -p /run/parrotos

echo ""
echo "✅ Bridge client installed!"
echo "   Daemon: /usr/local/bin/parrotos-bridge"
echo "   Service: parrotos-bridge.service"
echo "   Socket: /run/parrotos/bridge.sock (bind-mounted from Android)"
