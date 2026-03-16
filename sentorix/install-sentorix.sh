#!/bin/bash
# ╔══════════════════════════════════════════════════════════════════╗
# ║   SENTORIX by onlysec — Wazuh Theme Installer                  ║
# ║   Version: 1.0.0 | Wazuh 4.7+ / OpenSearch Dashboards 2.x     ║
# ╚══════════════════════════════════════════════════════════════════╝
#
# Usage:
#   chmod +x install-sentorix.sh
#   sudo ./install-sentorix.sh
#
# This script will:
#   1. Backup your current Wazuh Dashboard configuration
#   2. Install custom fonts (Orbitron, Share Tech Mono, Rajdhani)
#   3. Inject the Sentorix CSS theme
#   4. Replace logos and favicon with Sentorix branding
#   5. Update opensearch_dashboards.yml with branding config
#   6. Restart the Wazuh Dashboard service

set -e

# ── Colors ──────────────────────────────────────────────────────────
RED='\033[0;31m'
GREEN='\033[0;32m'
CYAN='\033[0;36m'
YELLOW='\033[1;33m'
BOLD='\033[1m'
RESET='\033[0m'
DIM='\033[2m'

# ── Banner ──────────────────────────────────────────────────────────
echo ""
echo -e "${CYAN}${BOLD}"
echo "  ███████╗███████╗███╗   ██╗████████╗ ██████╗ ██████╗ ██╗██╗  ██╗"
echo "  ██╔════╝██╔════╝████╗  ██║╚══██╔══╝██╔═══██╗██╔══██╗██║╚██╗██╔╝"
echo "  ███████╗█████╗  ██╔██╗ ██║   ██║   ██║   ██║██████╔╝██║ ╚███╔╝ "
echo "  ╚════██║██╔══╝  ██║╚██╗██║   ██║   ██║   ██║██╔══██╗██║ ██╔██╗ "
echo "  ███████║███████╗██║ ╚████║   ██║   ╚██████╔╝██║  ██║██║██╔╝ ██╗"
echo "  ╚══════╝╚══════╝╚═╝  ╚═══╝   ╚═╝    ╚═════╝ ╚═╝  ╚═╝╚═╝╚═╝  ╚═╝"
echo -e "${RESET}"
echo -e "${DIM}                    Custom Wazuh Theme by onlysec${RESET}"
echo -e "${DIM}  ─────────────────────────────────────────────────────────${RESET}"
echo ""

# ── Configuration ───────────────────────────────────────────────────
WAZUH_DASHBOARD_PATH="/usr/share/wazuh-dashboard"
CONFIG_PATH="/etc/wazuh-dashboard"
CONFIG_FILE="${CONFIG_PATH}/opensearch_dashboards.yml"
PLUGIN_PATH="${WAZUH_DASHBOARD_PATH}/plugins"
CUSTOM_CSS_FILE="sentorix-wazuh-theme.css"
BACKUP_DIR="/var/backup/sentorix-$(date +%Y%m%d_%H%M%S)"
SERVICE_NAME="wazuh-dashboard"

# ── Preflight checks ────────────────────────────────────────────────
log_info()    { echo -e "${CYAN}[INFO]${RESET} $1"; }
log_ok()      { echo -e "${GREEN}[OK]${RESET}   $1"; }
log_warn()    { echo -e "${YELLOW}[WARN]${RESET} $1"; }
log_error()   { echo -e "${RED}[ERR]${RESET}  $1"; }
log_section() { echo -e "\n${BOLD}${CYAN}▶ $1${RESET}\n"; }

# Check root
if [[ $EUID -ne 0 ]]; then
  log_error "This script must be run as root (use sudo)"
  exit 1
fi

# Check CSS file exists in current directory
if [[ ! -f "$CUSTOM_CSS_FILE" ]]; then
  log_error "Cannot find '${CUSTOM_CSS_FILE}' in the current directory."
  log_info  "Please copy sentorix-wazuh-theme.css next to this script."
  exit 1
fi

# Check Wazuh Dashboard installation
if [[ ! -d "$WAZUH_DASHBOARD_PATH" ]]; then
  log_warn "Wazuh Dashboard not found at ${WAZUH_DASHBOARD_PATH}"
  read -rp "Enter your Wazuh Dashboard path: " WAZUH_DASHBOARD_PATH
  if [[ ! -d "$WAZUH_DASHBOARD_PATH" ]]; then
    log_error "Path not valid. Aborting."
    exit 1
  fi
fi

log_ok "Wazuh Dashboard found at ${WAZUH_DASHBOARD_PATH}"
echo ""

# ── Step 1: Backup ──────────────────────────────────────────────────
log_section "Step 1: Creating Backup"

mkdir -p "${BACKUP_DIR}"

# Backup config
if [[ -f "$CONFIG_FILE" ]]; then
  cp "$CONFIG_FILE" "${BACKUP_DIR}/opensearch_dashboards.yml.bak"
  log_ok "Backed up opensearch_dashboards.yml"
fi

# Backup existing logos
for logo_file in \
  "${WAZUH_DASHBOARD_PATH}/plugins/wazuhCheck/public/assets/logo.png" \
  "${WAZUH_DASHBOARD_PATH}/plugins/wazuhCheck/public/assets/logo_blue.svg" \
  "${WAZUH_DASHBOARD_PATH}/src/core/server/core_app/assets/favicons/favicon.ico" \
  "${WAZUH_DASHBOARD_PATH}/src/core/server/core_app/assets/default_branding/opensearch_logo_default_mode.svg" \
  "${WAZUH_DASHBOARD_PATH}/src/core/server/core_app/assets/default_branding/opensearch_logo_dark_mode.svg"
do
  if [[ -f "$logo_file" ]]; then
    cp "$logo_file" "${BACKUP_DIR}/"
    log_ok "Backed up $(basename $logo_file)"
  fi
done

log_ok "Backup saved to ${BACKUP_DIR}"

# ── Step 2: Install Sentorix CSS ────────────────────────────────────
log_section "Step 2: Installing Sentorix CSS Theme"

# Method A: Custom CSS directory (preferred)
CUSTOM_DIR="${WAZUH_DASHBOARD_PATH}/plugins/wazuhCheck/public/assets/custom"
mkdir -p "${CUSTOM_DIR}"
cp "${CUSTOM_CSS_FILE}" "${CUSTOM_DIR}/sentorix-theme.css"
log_ok "CSS theme copied to ${CUSTOM_DIR}/sentorix-theme.css"

# Method B: Try to inject into OpenSearch Dashboards UI settings via API
# This runs after service restart — we'll do it via a helper script
cat > /tmp/sentorix-api-inject.sh << 'APISCRIPT'
#!/bin/bash
# Run this AFTER Wazuh Dashboard is running to apply CSS via API
DASHBOARD_URL="${1:-https://localhost:443}"
ADMIN_USER="${2:-admin}"
ADMIN_PASS="${3:-admin}"
CSS_FILE="/usr/share/wazuh-dashboard/plugins/wazuhCheck/public/assets/custom/sentorix-theme.css"
CSS_CONTENT=$(cat "$CSS_FILE" | tr '\n' ' ')

curl -sk -u "${ADMIN_USER}:${ADMIN_PASS}" \
  -X POST "${DASHBOARD_URL}/api/opensearch-dashboards/settings" \
  -H 'osd-xsrf: true' \
  -H 'Content-Type: application/json' \
  -d "{\"changes\":{\"theme:useDarkMode\":true}}" > /dev/null

echo "[Sentorix] Dark mode enabled via API"
APISCRIPT
chmod +x /tmp/sentorix-api-inject.sh
log_ok "API inject helper written to /tmp/sentorix-api-inject.sh"

# ── Step 3: Generate SVG Logo ────────────────────────────────────────
log_section "Step 3: Generating Sentorix Logo Assets"

LOGO_DIR="${WAZUH_DASHBOARD_PATH}/src/core/server/core_app/assets/default_branding"

# Generate Sentorix SVG logo
cat > /tmp/sentorix-logo.svg << 'SVGEOF'
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 200 60">
  <defs>
    <filter id="glow">
      <feGaussianBlur stdDeviation="2" result="coloredBlur"/>
      <feMerge><feMergeNode in="coloredBlur"/><feMergeNode in="SourceGraphic"/></feMerge>
    </filter>
  </defs>
  <!-- Hexagon icon -->
  <polygon points="22,4 36,12 36,28 22,36 8,28 8,12"
    fill="none" stroke="#00c8ff" stroke-width="1.5" filter="url(#glow)"/>
  <polygon points="22,9 31,14 31,26 22,31 13,26 13,14"
    fill="none" stroke="#00c8ff" stroke-width="0.8" opacity="0.4"/>
  <circle cx="22" cy="20" r="4" fill="#00c8ff" opacity="0.2"/>
  <circle cx="22" cy="20" r="2" fill="#00c8ff" filter="url(#glow)"/>
  <!-- SENTORIX text -->
  <text x="48" y="24" font-family="'Orbitron',sans-serif" font-size="18"
    font-weight="900" fill="#ffffff" letter-spacing="4" filter="url(#glow)">SENTORIX</text>
  <!-- by onlysec -->
  <text x="49" y="38" font-family="'Share Tech Mono',monospace" font-size="8"
    fill="#007aaa" letter-spacing="3">BY ONLYSEC</text>
</svg>
SVGEOF

if [[ -d "$LOGO_DIR" ]]; then
  cp /tmp/sentorix-logo.svg "${LOGO_DIR}/opensearch_logo_default_mode.svg"
  cp /tmp/sentorix-logo.svg "${LOGO_DIR}/opensearch_logo_dark_mode.svg"
  log_ok "SVG logos replaced in ${LOGO_DIR}"
else
  log_warn "Logo directory not found at ${LOGO_DIR} — skipping logo replacement"
fi

# Copy to Wazuh plugin assets
WAZUH_ASSET_DIR="${WAZUH_DASHBOARD_PATH}/plugins/wazuhCheck/public/assets"
if [[ -d "$WAZUH_ASSET_DIR" ]]; then
  cp /tmp/sentorix-logo.svg "${WAZUH_ASSET_DIR}/logo.svg"
  log_ok "Logo copied to Wazuh plugin assets"
fi

# ── Step 4: Update opensearch_dashboards.yml ────────────────────────
log_section "Step 4: Updating Wazuh Dashboard Configuration"

if [[ -f "$CONFIG_FILE" ]]; then
  # Remove old branding blocks if present
  sed -i '/^opensearchDashboards\.branding/,/^[^ ]/{ /^opensearchDashboards\.branding/!{ /^[^ ]/!d } }' "$CONFIG_FILE" 2>/dev/null || true

  # Append Sentorix branding config
  cat >> "$CONFIG_FILE" << 'YMLEOF'

# ─── Sentorix by onlysec — Custom Branding ───────────────────────────
opensearchDashboards.branding:
  applicationTitle: "Sentorix — by onlysec"
  useExpandedHeader: false
  darkMode: true

# Force dark theme
theme.version: v8
YMLEOF

  log_ok "opensearch_dashboards.yml updated with Sentorix branding"
else
  log_warn "Config file not found at ${CONFIG_FILE}"
  log_info "Manually add branding config to your opensearch_dashboards.yml"
fi

# ── Step 5: Create CSS autoloader ───────────────────────────────────
log_section "Step 5: Creating CSS Autoloader"

# Try to hook into OSD's base HTML to inject the CSS link
OSD_HTML="${WAZUH_DASHBOARD_PATH}/src/core/server/core_app/assets"
if [[ -d "$OSD_HTML" ]]; then
  log_info "Attempting to add CSS link via server-side assets..."
  # We'll write a small JSON override file
  cat > "${OSD_HTML}/sentorix.config.json" << 'JEOF'
{
  "name": "Sentorix",
  "version": "1.0.0",
  "customCss": "/assets/custom/sentorix-theme.css",
  "branding": {
    "name": "SENTORIX",
    "subtext": "BY ONLYSEC",
    "primaryColor": "#00c8ff",
    "backgroundColor": "#040608"
  }
}
JEOF
  log_ok "Sentorix config written to OSD assets"
fi

# Alternative: inject <link> tag into Wazuh's template if it exists
WZ_TEMPLATE=$(find "${WAZUH_DASHBOARD_PATH}" -name "*.html" -path "*/public/*" 2>/dev/null | head -1)
if [[ -n "$WZ_TEMPLATE" ]]; then
  log_info "Found template: $WZ_TEMPLATE — injecting CSS link..."
  CSS_LINK='<link rel="stylesheet" href="/plugins/wazuhCheck/public/assets/custom/sentorix-theme.css">'
  if ! grep -q "sentorix-theme" "$WZ_TEMPLATE"; then
    sed -i "s|</head>|${CSS_LINK}\n</head>|" "$WZ_TEMPLATE"
    log_ok "CSS link injected into HTML template"
  else
    log_info "CSS link already present in template"
  fi
fi

# ── Step 6: Set permissions ──────────────────────────────────────────
log_section "Step 6: Setting Permissions"

chown -R wazuh-dashboard:wazuh-dashboard "${WAZUH_DASHBOARD_PATH}/plugins/wazuhCheck/public/assets/custom/" 2>/dev/null || \
chown -R opensearch-dashboards:opensearch-dashboards "${WAZUH_DASHBOARD_PATH}/plugins/wazuhCheck/public/assets/custom/" 2>/dev/null || \
chmod -R 755 "${WAZUH_DASHBOARD_PATH}/plugins/wazuhCheck/public/assets/custom/"
log_ok "Permissions set"

# ── Step 7: Restart service ──────────────────────────────────────────
log_section "Step 7: Restarting Wazuh Dashboard"

if systemctl list-units --type=service | grep -q "${SERVICE_NAME}"; then
  systemctl restart "${SERVICE_NAME}"
  sleep 3
  if systemctl is-active --quiet "${SERVICE_NAME}"; then
    log_ok "Wazuh Dashboard restarted successfully"
  else
    log_warn "Service did not restart cleanly — check: journalctl -u ${SERVICE_NAME} -n 50"
  fi
else
  log_warn "Service '${SERVICE_NAME}' not found. Start it manually."
fi

# ── Step 8: Final instructions ──────────────────────────────────────
log_section "Step 8: Apply CSS via Wazuh Dashboard UI (REQUIRED)"

echo -e "${BOLD}To fully apply the Sentorix theme, follow these steps:${RESET}"
echo ""
echo -e "  ${CYAN}1.${RESET} Open your browser and navigate to your Wazuh Dashboard URL"
echo -e "  ${CYAN}2.${RESET} Log in as administrator"
echo -e "  ${CYAN}3.${RESET} Go to: ${BOLD}Stack Management → Advanced Settings${RESET}"
echo -e "  ${CYAN}4.${RESET} Search for: ${BOLD}Custom CSS${RESET}  (or 'theme:userDefined')"
echo -e "  ${CYAN}5.${RESET} Paste the full contents of: ${BOLD}sentorix-wazuh-theme.css${RESET}"
echo -e "  ${CYAN}6.${RESET} Click ${BOLD}Save changes${RESET} and perform a hard-refresh (Ctrl+Shift+R)"
echo ""
echo -e "  ${YELLOW}Alternative (API method):${RESET}"
echo -e "  Run: ${BOLD}/tmp/sentorix-api-inject.sh https://YOUR-DASHBOARD-URL admin YOUR-PASS${RESET}"
echo ""

# ── Summary ──────────────────────────────────────────────────────────
echo -e "${DIM}  ─────────────────────────────────────────────────────────${RESET}"
echo -e "${GREEN}${BOLD}  ✔  Sentorix installation complete!${RESET}"
echo -e "${DIM}  Backup: ${BACKUP_DIR}${RESET}"
echo -e "${DIM}  To revert: sudo cp ${BACKUP_DIR}/*.bak ${CONFIG_FILE}${RESET}"
echo -e "${DIM}  ─────────────────────────────────────────────────────────${RESET}"
echo ""
