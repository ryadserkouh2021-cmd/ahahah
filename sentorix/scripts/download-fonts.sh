#!/usr/bin/env bash
# =============================================================
#  SENTORIX — Offline Font Downloader
#  Run this on a machine WITH internet access, then copy
#  the full sentorix/ folder to your air-gapped server.
# =============================================================
set -euo pipefail

C='\033[0;36m' G='\033[0;32m' R='\033[0;31m' N='\033[0m'
info() { echo -e "${C}[·]${N} $*"; }
ok()   { echo -e "${G}[✔]${N} $*"; }
die()  { echo -e "${R}[✘]${N} $*"; exit 1; }

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
FONT_DIR="${SCRIPT_DIR}/../assets/fonts"
mkdir -p "${FONT_DIR}"

command -v curl >/dev/null 2>&1 || die "curl required"

echo -e "\n${C}Downloading Sentorix fonts for offline use...${N}\n"

# ── Orbitron ──────────────────────────────────────────────────
info "Downloading Orbitron..."
curl -sL "https://fonts.gstatic.com/s/orbitron/v31/yMJMMIlzdpvBhQQL_SC3X9yhF25-T1nyGy6BoWgz.woff2" \
  -o "${FONT_DIR}/Orbitron-Regular.woff2"
curl -sL "https://fonts.gstatic.com/s/orbitron/v31/yMJMMIlzdpvBhQQL_SC3X9yhF25-T1nyKy8BoWgz.woff2" \
  -o "${FONT_DIR}/Orbitron-Bold.woff2"
ok "Orbitron downloaded"

# ── Share Tech Mono ───────────────────────────────────────────
info "Downloading Share Tech Mono..."
curl -sL "https://fonts.gstatic.com/s/sharetechmono/v15/J7aHnp1uDWRBEqV98dVQztYldFc7pAsEIc3Xew.woff2" \
  -o "${FONT_DIR}/ShareTechMono-Regular.woff2"
ok "Share Tech Mono downloaded"

# ── Rajdhani ─────────────────────────────────────────────────
info "Downloading Rajdhani..."
curl -sL "https://fonts.gstatic.com/s/rajdhani/v16/LDI2apCSOBg7S-QT7pasEcOsc-bGkqIw.woff2" \
  -o "${FONT_DIR}/Rajdhani-Regular.woff2"
curl -sL "https://fonts.gstatic.com/s/rajdhani/v16/LDI2apCSOBg7S-QT7pasEcOsc-bGkqIw.woff2" \
  -o "${FONT_DIR}/Rajdhani-SemiBold.woff2"
ok "Rajdhani downloaded"

# ── Patch sentorix.css with local @font-face rules ───────────
CSS_FILE="${SCRIPT_DIR}/../theme/sentorix.css"

# Only patch if not already patched
if ! grep -q "@font-face" "${CSS_FILE}"; then
  info "Patching sentorix.css with local @font-face rules..."

  FONT_FACE=$(cat << 'EOF'
/* ── LOCAL FONTS (offline mode) ── */
@font-face { font-family:'Orbitron';     src:url('../assets/fonts/Orbitron-Regular.woff2') format('woff2');    font-weight:400 600; }
@font-face { font-family:'Orbitron';     src:url('../assets/fonts/Orbitron-Bold.woff2') format('woff2');       font-weight:700 900; }
@font-face { font-family:'Share Tech Mono'; src:url('../assets/fonts/ShareTechMono-Regular.woff2') format('woff2'); }
@font-face { font-family:'Rajdhani';     src:url('../assets/fonts/Rajdhani-Regular.woff2') format('woff2');   font-weight:300 400 500; }
@font-face { font-family:'Rajdhani';     src:url('../assets/fonts/Rajdhani-SemiBold.woff2') format('woff2'); font-weight:600 700; }

EOF
)

  # Prepend font-face rules (remove Google Fonts import line first)
  TMPFILE=$(mktemp)
  echo "$FONT_FACE" > "$TMPFILE"
  grep -v "fonts.googleapis.com" "${CSS_FILE}" >> "$TMPFILE"
  mv "$TMPFILE" "${CSS_FILE}"
  ok "sentorix.css patched for offline fonts"
else
  info "@font-face already present — skipping patch"
fi

echo
ok "Fonts ready in: ${FONT_DIR}"
echo "  Copy the full sentorix/ folder to your air-gapped server and run install.sh"
echo
