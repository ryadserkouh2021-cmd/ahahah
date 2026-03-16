#!/usr/bin/env bash
# =============================================================
#  SENTORIX by onlysec — Wazuh Theme Installer
#  Version : 1.0.0
#  Wazuh   : 4.7+ / OpenSearch Dashboards 2.x
# =============================================================
set -euo pipefail

# ─── colours ────────────────────────────────────────────────
R='\033[0;31m' G='\033[0;32m' C='\033[0;36m'
Y='\033[1;33m' B='\033[1m'    D='\033[2m' N='\033[0m'

info()    { echo -e "${C}[·]${N} $*"; }
ok()      { echo -e "${G}[✔]${N} $*"; }
warn()    { echo -e "${Y}[!]${N} $*"; }
die()     { echo -e "${R}[✘]${N} $*"; exit 1; }
section() { echo -e "\n${B}${C}━━  $*  ━━${N}\n"; }

# ─── banner ─────────────────────────────────────────────────
cat << 'EOF'

  ███████╗███████╗███╗   ██╗████████╗ ██████╗ ██████╗ ██╗██╗  ██╗
  ██╔════╝██╔════╝████╗  ██║╚══██╔══╝██╔═══██╗██╔══██╗██║╚██╗██╔╝
  ███████╗█████╗  ██╔██╗ ██║   ██║   ██║   ██║██████╔╝██║ ╚███╔╝
  ╚════██║██╔══╝  ██║╚██╗██║   ██║   ██║   ██║██╔══██╗██║ ██╔██╗
  ███████║███████╗██║ ╚████║   ██║   ╚██████╔╝██║  ██║██║██╔╝ ██╗
  ╚══════╝╚══════╝╚═╝  ╚═══╝   ╚═╝    ╚═════╝ ╚═╝  ╚═╝╚═╝╚═╝  ╚═╝
                         Custom Wazuh Theme — by onlysec
EOF
echo

# ─── defaults (override via env or flags) ───────────────────
WAZUH_DASHBOARD_URL="${WAZUH_URL:-https://localhost}"
WAZUH_USER="${WAZUH_USER:-admin}"
WAZUH_PASS="${WAZUH_PASS:-}"
WAZUH_INSTALL_DIR="${WAZUH_DIR:-/usr/share/wazuh-dashboard}"
WAZUH_CONF_DIR="${WAZUH_CONF:-/etc/wazuh-dashboard}"
SKIP_RESTART="${SKIP_RESTART:-false}"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"

# ─── parse flags ────────────────────────────────────────────
while [[ $# -gt 0 ]]; do
  case $1 in
    --url)     WAZUH_DASHBOARD_URL="$2"; shift 2;;
    --user)    WAZUH_USER="$2";          shift 2;;
    --pass)    WAZUH_PASS="$2";          shift 2;;
    --dir)     WAZUH_INSTALL_DIR="$2";   shift 2;;
    --no-restart) SKIP_RESTART=true;     shift;;
    --help|-h)
      echo "Usage: $0 [--url URL] [--user USER] [--pass PASS] [--dir PATH] [--no-restart]"
      echo ""
      echo "  --url   URL    Wazuh Dashboard URL (default: https://localhost)"
      echo "  --user  USER   Dashboard admin user (default: admin)"
      echo "  --pass  PASS   Dashboard admin password"
      echo "  --dir   PATH   Wazuh Dashboard install dir (default: /usr/share/wazuh-dashboard)"
      echo "  --no-restart   Skip service restart"
      exit 0;;
    *) die "Unknown flag: $1";;
  esac
done

# ─── prompt for password if not supplied ────────────────────
if [[ -z "$WAZUH_PASS" ]]; then
  echo -n "  Enter Wazuh Dashboard password for '${WAZUH_USER}': "
  read -rs WAZUH_PASS; echo
fi

[[ -z "$WAZUH_PASS" ]] && die "Password cannot be empty."

# ─── root check ─────────────────────────────────────────────
[[ $EUID -ne 0 ]] && die "Run as root:  sudo bash scripts/install.sh"

# ─── dependency check ───────────────────────────────────────
command -v curl  >/dev/null 2>&1 || die "curl is required but not installed."
command -v jq    >/dev/null 2>&1 || warn "jq not found — JSON response checking disabled."

# ─────────────────────────────────────────────────────────────
section "1 / 5  Validating environment"

CSS_FILE="${REPO_ROOT}/theme/sentorix.css"
LOGO_FILE="${REPO_ROOT}/assets/logo.svg"
FAVICON_FILE="${REPO_ROOT}/assets/favicon.svg"

[[ -f "$CSS_FILE"    ]] || die "Cannot find theme/sentorix.css at ${CSS_FILE}"
[[ -f "$LOGO_FILE"   ]] || warn "Logo file not found at ${LOGO_FILE} — logo replacement skipped"
[[ -d "$WAZUH_INSTALL_DIR" ]] || warn "Wazuh install dir not found at ${WAZUH_INSTALL_DIR} — skipping file copy"

ok "Environment validated"

# ─────────────────────────────────────────────────────────────
section "2 / 5  Backing up existing configuration"

BACKUP_DIR="/var/backup/sentorix-$(date +%Y%m%d_%H%M%S)"
mkdir -p "${BACKUP_DIR}"

CONF_FILE="${WAZUH_CONF_DIR}/opensearch_dashboards.yml"
[[ -f "$CONF_FILE" ]] && cp "$CONF_FILE" "${BACKUP_DIR}/opensearch_dashboards.yml.bak" \
  && ok "Backed up opensearch_dashboards.yml"

# Backup logos
for f in \
  "${WAZUH_INSTALL_DIR}/src/core/server/core_app/assets/default_branding/opensearch_logo_default_mode.svg" \
  "${WAZUH_INSTALL_DIR}/src/core/server/core_app/assets/default_branding/opensearch_logo_dark_mode.svg" \
  "${WAZUH_INSTALL_DIR}/src/core/server/core_app/assets/favicons/favicon.ico"
do
  [[ -f "$f" ]] && cp "$f" "${BACKUP_DIR}/" && ok "Backed up $(basename $f)"
done

ok "Backup stored in ${BACKUP_DIR}"

# ─────────────────────────────────────────────────────────────
section "3 / 5  Copying theme files"

# ── 3a: custom CSS directory ──────────────────────────────────
CUSTOM_DIR="${WAZUH_INSTALL_DIR}/plugins/wazuhCheck/public/assets/custom"
if [[ -d "${WAZUH_INSTALL_DIR}/plugins" ]]; then
  mkdir -p "${CUSTOM_DIR}"
  cp "${CSS_FILE}" "${CUSTOM_DIR}/sentorix.css"
  ok "CSS copied → ${CUSTOM_DIR}/sentorix.css"

  # Set ownership
  for u in wazuh-dashboard opensearch-dashboards kibana; do
    if id "$u" &>/dev/null; then
      chown -R "${u}:${u}" "${CUSTOM_DIR}" && ok "Ownership set to ${u}" && break
    fi
  done
else
  warn "Plugin directory not found — skipping file copy (API method will still work)"
fi

# ── 3b: replace logos ─────────────────────────────────────────
BRAND_DIR="${WAZUH_INSTALL_DIR}/src/core/server/core_app/assets/default_branding"
if [[ -f "$LOGO_FILE" && -d "$BRAND_DIR" ]]; then
  cp "${LOGO_FILE}" "${BRAND_DIR}/opensearch_logo_default_mode.svg"
  cp "${LOGO_FILE}" "${BRAND_DIR}/opensearch_logo_dark_mode.svg"
  ok "Logos replaced in ${BRAND_DIR}"
fi

# ── 3c: replace favicon ───────────────────────────────────────
FAVICON_DIR="${WAZUH_INSTALL_DIR}/src/core/server/core_app/assets/favicons"
if [[ -f "$FAVICON_FILE" && -d "$FAVICON_DIR" ]]; then
  cp "${FAVICON_FILE}" "${FAVICON_DIR}/favicon.svg" 2>/dev/null || true
  ok "Favicon replaced"
fi

# ─────────────────────────────────────────────────────────────
section "4 / 5  Injecting theme via API"

CSS_CONTENT=$(cat "${CSS_FILE}")
# Escape for JSON
CSS_ESCAPED=$(printf '%s' "$CSS_CONTENT" \
  | sed 's/\\/\\\\/g' \
  | sed 's/"/\\"/g' \
  | tr '\n' ' ' \
  | sed 's/  */ /g')

info "Connecting to ${WAZUH_DASHBOARD_URL} ..."

# Test connectivity first
HTTP_CODE=$(curl -sk -o /dev/null -w "%{http_code}" \
  -u "${WAZUH_USER}:${WAZUH_PASS}" \
  "${WAZUH_DASHBOARD_URL}/api/status" 2>/dev/null || echo "000")

if [[ "$HTTP_CODE" == "000" ]]; then
  warn "Cannot reach ${WAZUH_DASHBOARD_URL} — is the dashboard running?"
  warn "API injection skipped. Apply CSS manually (see Step 5 below)."
elif [[ "$HTTP_CODE" == "401" ]]; then
  die "Authentication failed. Check username/password."
else
  ok "Connected — HTTP ${HTTP_CODE}"

  # Enable dark mode
  curl -sk -u "${WAZUH_USER}:${WAZUH_PASS}" \
    -X POST "${WAZUH_DASHBOARD_URL}/api/opensearch-dashboards/settings" \
    -H 'osd-xsrf: true' \
    -H 'Content-Type: application/json' \
    -d '{"changes":{"theme:useDarkMode":true}}' \
    -o /dev/null && ok "Dark mode enabled"

  # Inject custom CSS via UI settings API
  INJECT_RESULT=$(curl -sk -u "${WAZUH_USER}:${WAZUH_PASS}" \
    -X POST "${WAZUH_DASHBOARD_URL}/api/opensearch-dashboards/settings" \
    -H 'osd-xsrf: true' \
    -H 'Content-Type: application/json' \
    -d "{\"changes\":{\"theme:userDefined\":\"${CSS_ESCAPED}\"}}" \
    -w "\n%{http_code}" 2>/dev/null || echo "error")

  INJECT_CODE=$(echo "$INJECT_RESULT" | tail -1)
  if [[ "$INJECT_CODE" =~ ^2 ]]; then
    ok "CSS theme injected via API (theme:userDefined)"
  else
    warn "theme:userDefined key not accepted (code: ${INJECT_CODE})"
    info "Falling back to manual CSS paste method (see Step 5)"
  fi

  # Update application title
  curl -sk -u "${WAZUH_USER}:${WAZUH_PASS}" \
    -X POST "${WAZUH_DASHBOARD_URL}/api/opensearch-dashboards/settings" \
    -H 'osd-xsrf: true' \
    -H 'Content-Type: application/json' \
    -d '{"changes":{"pageTitle":"Sentorix — by onlysec"}}' \
    -o /dev/null 2>/dev/null && ok "Page title updated"
fi

# ── update yml branding ───────────────────────────────────────
if [[ -f "$CONF_FILE" ]]; then
  # Don't add if already there
  if ! grep -q "Sentorix" "$CONF_FILE" 2>/dev/null; then
    cat >> "$CONF_FILE" << 'YML'

# ── Sentorix by onlysec ──────────────────────────────────────
opensearchDashboards.branding:
  applicationTitle: "Sentorix — by onlysec"
  useExpandedHeader: false
  darkMode: true
theme.version: v8
YML
    ok "opensearch_dashboards.yml updated"
  else
    info "Branding already present in yml — skipping"
  fi
fi

# ─────────────────────────────────────────────────────────────
section "5 / 5  Restarting service"

if [[ "$SKIP_RESTART" == "true" ]]; then
  warn "Restart skipped (--no-restart flag)"
else
  for svc in wazuh-dashboard opensearch-dashboards kibana; do
    if systemctl list-units --type=service --all 2>/dev/null | grep -q "${svc}.service"; then
      info "Restarting ${svc}..."
      systemctl restart "${svc}" && sleep 3
      if systemctl is-active --quiet "${svc}"; then
        ok "${svc} restarted successfully"
      else
        warn "${svc} didn't start — check: journalctl -u ${svc} -n 40"
      fi
      break
    fi
  done
fi

# ─────────────────────────────────────────────────────────────
echo
echo -e "${B}${C}━━  INSTALLATION COMPLETE  ━━${N}"
echo
echo -e "${B}If the theme is not visible yet, do this in your browser:${N}"
echo
echo -e "  ${C}1.${N} Open → ${B}${WAZUH_DASHBOARD_URL}${N}"
echo -e "  ${C}2.${N} Log in as ${B}${WAZUH_USER}${N}"
echo -e "  ${C}3.${N} Menu → ${B}Stack Management → Advanced Settings${N}"
echo -e "  ${C}4.${N} Search: ${B}Custom CSS${N}  (or: theme:userDefined)"
echo -e "  ${C}5.${N} Paste the contents of:  ${B}theme/sentorix.css${N}"
echo -e "  ${C}6.${N} Click ${B}Save changes${N}  →  hard-refresh ${B}Ctrl+Shift+R${N}"
echo
echo -e "${D}  Backup: ${BACKUP_DIR}${N}"
echo -e "${D}  Revert: sudo bash scripts/uninstall.sh${N}"
echo
