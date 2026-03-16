#!/usr/bin/env bash
# =============================================================
#  SENTORIX — Uninstaller / Revert to default Wazuh theme
# =============================================================
set -euo pipefail

R='\033[0;31m' G='\033[0;32m' C='\033[0;36m'
Y='\033[1;33m' B='\033[1m' N='\033[0m'

info()    { echo -e "${C}[·]${N} $*"; }
ok()      { echo -e "${G}[✔]${N} $*"; }
warn()    { echo -e "${Y}[!]${N} $*"; }
die()     { echo -e "${R}[✘]${N} $*"; exit 1; }

WAZUH_DASHBOARD_URL="${WAZUH_URL:-https://localhost}"
WAZUH_USER="${WAZUH_USER:-admin}"
WAZUH_PASS="${WAZUH_PASS:-}"
WAZUH_INSTALL_DIR="${WAZUH_DIR:-/usr/share/wazuh-dashboard}"
WAZUH_CONF_DIR="${WAZUH_CONF:-/etc/wazuh-dashboard}"

[[ $EUID -ne 0 ]] && die "Run as root: sudo bash scripts/uninstall.sh"

# Ask for password if not set
if [[ -z "$WAZUH_PASS" ]]; then
  echo -n "  Enter Wazuh Dashboard password for '${WAZUH_USER}': "
  read -rs WAZUH_PASS; echo
fi

echo
echo -e "${B}${C}━━  Sentorix Uninstaller  ━━${N}"
echo

# ── Remove API-injected CSS ──────────────────────────────────
info "Removing CSS from API settings..."
curl -sk -u "${WAZUH_USER}:${WAZUH_PASS}" \
  -X DELETE "${WAZUH_DASHBOARD_URL}/api/opensearch-dashboards/settings/theme:userDefined" \
  -H 'osd-xsrf: true' -o /dev/null 2>/dev/null && ok "API CSS cleared"

curl -sk -u "${WAZUH_USER}:${WAZUH_PASS}" \
  -X DELETE "${WAZUH_DASHBOARD_URL}/api/opensearch-dashboards/settings/theme:useDarkMode" \
  -H 'osd-xsrf: true' -o /dev/null 2>/dev/null && ok "Dark mode reset"

# ── Remove CSS file ───────────────────────────────────────────
CUSTOM_CSS="${WAZUH_INSTALL_DIR}/plugins/wazuhCheck/public/assets/custom/sentorix.css"
[[ -f "$CUSTOM_CSS" ]] && rm -f "$CUSTOM_CSS" && ok "Removed CSS file"

# ── Find and restore latest backup ───────────────────────────
LATEST_BACKUP=$(ls -dt /var/backup/sentorix-* 2>/dev/null | head -1 || true)
if [[ -n "$LATEST_BACKUP" ]]; then
  info "Restoring from backup: ${LATEST_BACKUP}"

  CONF_FILE="${WAZUH_CONF_DIR}/opensearch_dashboards.yml"
  [[ -f "${LATEST_BACKUP}/opensearch_dashboards.yml.bak" ]] \
    && cp "${LATEST_BACKUP}/opensearch_dashboards.yml.bak" "$CONF_FILE" \
    && ok "Restored opensearch_dashboards.yml"

  BRAND_DIR="${WAZUH_INSTALL_DIR}/src/core/server/core_app/assets/default_branding"
  for svg in opensearch_logo_default_mode.svg opensearch_logo_dark_mode.svg; do
    [[ -f "${LATEST_BACKUP}/${svg}" ]] \
      && cp "${LATEST_BACKUP}/${svg}" "${BRAND_DIR}/${svg}" \
      && ok "Restored ${svg}"
  done
else
  warn "No backup found in /var/backup/sentorix-*"
  warn "Remove Sentorix lines from ${WAZUH_CONF_DIR}/opensearch_dashboards.yml manually"
fi

# ── Restart ───────────────────────────────────────────────────
for svc in wazuh-dashboard opensearch-dashboards kibana; do
  if systemctl list-units --type=service --all 2>/dev/null | grep -q "${svc}.service"; then
    systemctl restart "${svc}" && ok "${svc} restarted" && break
  fi
done

echo
ok "Sentorix removed. Wazuh default theme restored."
echo -e "${C}Hard-refresh your browser (Ctrl+Shift+R) to see changes.${N}"
echo
