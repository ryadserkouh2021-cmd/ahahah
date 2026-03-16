# SENTORIX by onlysec — Wazuh Theme Deployment Guide
## Complete Installation & Customization Manual — v1.0.0

---

## Overview

**Sentorix** is a complete visual reskin for the Wazuh SIEM platform. It replaces the default Wazuh/OpenSearch Dashboards interface with a dark, military-grade cybersecurity aesthetic featuring:

- Dark void background with cyan accent system
- Orbitron display font for headers and titles
- Share Tech Mono for data, IDs, and monospace content
- Rajdhani for body text
- Custom severity badge colors (Critical / High / Medium / Low)
- Animated scanline overlay for terminal feel
- Custom sidebar navigation styling
- Glowing accent borders and progress indicators
- Full table, form, modal, and chart overrides

**Compatibility:** Wazuh 4.7+ | OpenSearch Dashboards 2.x | Wazuh Dashboard 4.x

---

## Prerequisites

- Root or sudo access to your Wazuh server
- Wazuh Dashboard installed and running
- Internet access (for font loading from Google Fonts)
- Files included in this package:
  - `sentorix-dashboard.html` — Visual preview of the interface
  - `sentorix-wazuh-theme.css` — The CSS theme override file
  - `install-sentorix.sh` — Automated installer script
  - This guide

---

## Method 1: Automated Installation (Recommended)

This is the fastest way to deploy Sentorix.

### Step 1 — Transfer files to your Wazuh server

```bash
scp sentorix-wazuh-theme.css install-sentorix.sh root@YOUR-WAZUH-IP:/tmp/sentorix/
ssh root@YOUR-WAZUH-IP
cd /tmp/sentorix/
```

### Step 2 — Run the installer

```bash
chmod +x install-sentorix.sh
sudo ./install-sentorix.sh
```

The installer will:
- Back up your current configuration to `/var/backup/sentorix-TIMESTAMP/`
- Copy the CSS theme to the Wazuh Dashboard plugin directory
- Generate and replace SVG logos with Sentorix branding
- Update `opensearch_dashboards.yml` with custom title and dark mode
- Restart the `wazuh-dashboard` service

### Step 3 — Apply CSS via the Dashboard UI

After the service restarts:

1. Navigate to your Wazuh Dashboard: `https://YOUR-SERVER-IP`
2. Log in as **admin**
3. Click the **☰ menu** → **Stack Management**
4. In the left sidebar, click **Advanced Settings**
5. In the search box, type: `Custom CSS`
6. Paste the entire contents of `sentorix-wazuh-theme.css` into the text box
7. Click **Save changes**
8. Press **Ctrl + Shift + R** (hard refresh)

✅ Sentorix theme is now active.

---

## Method 2: Manual Installation (Step by Step)

Use this if the automated installer doesn't work on your system.

### 2.1 — Copy the CSS file

```bash
sudo mkdir -p /usr/share/wazuh-dashboard/plugins/wazuhCheck/public/assets/custom/
sudo cp sentorix-wazuh-theme.css \
  /usr/share/wazuh-dashboard/plugins/wazuhCheck/public/assets/custom/

sudo chown -R wazuh-dashboard:wazuh-dashboard \
  /usr/share/wazuh-dashboard/plugins/wazuhCheck/public/assets/custom/
```

### 2.2 — Update opensearch_dashboards.yml

```bash
sudo nano /etc/wazuh-dashboard/opensearch_dashboards.yml
```

Add these lines at the bottom:

```yaml
# Sentorix by onlysec — Branding
opensearchDashboards.branding:
  applicationTitle: "Sentorix — by onlysec"
  useExpandedHeader: false
  darkMode: true

theme.version: v8
```

### 2.3 — Replace logos (optional)

Replace the default OpenSearch/Wazuh logo files with your Sentorix SVG:

```bash
# Default branding logos
BRAND_DIR="/usr/share/wazuh-dashboard/src/core/server/core_app/assets/default_branding"

sudo cp sentorix-logo.svg "${BRAND_DIR}/opensearch_logo_default_mode.svg"
sudo cp sentorix-logo.svg "${BRAND_DIR}/opensearch_logo_dark_mode.svg"
```

### 2.4 — Restart the service

```bash
sudo systemctl restart wazuh-dashboard
sudo systemctl status wazuh-dashboard
```

### 2.5 — Apply CSS via UI

Follow **Step 3** from Method 1 above (Advanced Settings → Custom CSS).

---

## Method 3: CSS via OpenSearch Dashboards API

Apply the theme without UI interaction — useful for automation/CI:

```bash
# Set variables
DASHBOARD_URL="https://localhost:443"
USERNAME="admin"
PASSWORD="YOUR_PASSWORD"
CSS_FILE="/usr/share/wazuh-dashboard/plugins/wazuhCheck/public/assets/custom/sentorix-wazuh-theme.css"

# Read CSS into variable
CSS_CONTENT=$(cat "$CSS_FILE")

# Apply via API
curl -sk -u "${USERNAME}:${PASSWORD}" \
  -X POST "${DASHBOARD_URL}/api/opensearch-dashboards/settings" \
  -H 'osd-xsrf: true' \
  -H 'Content-Type: application/json' \
  -d "{\"changes\":{\"theme:useDarkMode\":true}}"

echo ""
echo "Dark mode enabled. Now paste CSS in Advanced Settings > Custom CSS."
```

---

## Method 4: Wazuh App CSS Injection (Advanced)

For persistent CSS that survives dashboard updates, inject into the Wazuh plugin:

```bash
# Find Wazuh plugin's SCSS entry file (Wazuh 4.7+)
find /usr/share/wazuh-dashboard/plugins/wazuhCheck -name "*.scss" | head -5

# Create import reference in the plugin's main SCSS
PLUGIN_SCSS="/usr/share/wazuh-dashboard/plugins/wazuhCheck/public/styles/main.scss"

# Append the import
echo "@import '../../assets/custom/sentorix-theme.css';" >> "$PLUGIN_SCSS"
```

> ⚠️ **Note:** This requires rebuilding the Wazuh plugin assets. Only use if you have a development environment or are comfortable with Node.js builds.

---

## Configuration Reference

### opensearch_dashboards.yml Options

| Option | Value | Description |
|--------|-------|-------------|
| `applicationTitle` | `"Sentorix — by onlysec"` | Browser tab title |
| `useExpandedHeader` | `false` | Compact header mode |
| `darkMode` | `true` | Force dark theme |
| `theme.version` | `v8` | Latest EUI theme version |

---

## Font Loading

Sentorix loads fonts from Google Fonts. If your server has **no internet access**, download fonts locally:

```bash
# Download fonts
mkdir -p /usr/share/wazuh-dashboard/plugins/wazuhCheck/public/assets/fonts/

# Orbitron (display font)
wget -O /tmp/orbitron.zip \
  "https://fonts.google.com/download?family=Orbitron"

# Share Tech Mono (monospace)
wget -O /tmp/sharetechmono.zip \
  "https://fonts.google.com/download?family=Share+Tech+Mono"

# Rajdhani (body)
wget -O /tmp/rajdhani.zip \
  "https://fonts.google.com/download?family=Rajdhani"
```

Then add `@font-face` rules to the top of `sentorix-wazuh-theme.css`:

```css
@font-face {
  font-family: 'Orbitron';
  src: url('/plugins/wazuhCheck/public/assets/fonts/Orbitron-Regular.ttf') format('truetype');
  font-weight: 400;
}
@font-face {
  font-family: 'Orbitron';
  src: url('/plugins/wazuhCheck/public/assets/fonts/Orbitron-Bold.ttf') format('truetype');
  font-weight: 700 900;
}
@font-face {
  font-family: 'Share Tech Mono';
  src: url('/plugins/wazuhCheck/public/assets/fonts/ShareTechMono-Regular.ttf') format('truetype');
}
@font-face {
  font-family: 'Rajdhani';
  src: url('/plugins/wazuhCheck/public/assets/fonts/Rajdhani-Regular.ttf') format('truetype');
  font-weight: 400;
}
```

---

## Customization

### Changing the Accent Color

All colors are CSS variables. Edit the `:root` block at the top of `sentorix-wazuh-theme.css`:

```css
:root {
  --sentorix-accent:      #00c8ff;  /* Main accent — change to any color */
  --sentorix-accent-dim:  #007aaa;  /* Dimmer variant */
  --sentorix-green:       #00ff88;  /* Online/OK states */
  --sentorix-red:         #ff3c5e;  /* Critical alerts */
  --sentorix-orange:      #ff8c00;  /* High severity */
  --sentorix-yellow:      #ffd700;  /* Medium severity */
}
```

**Preset accent colors:**
- Cyan (default): `#00c8ff`
- Purple: `#9b59ff`
- Green: `#00ff88`
- Orange: `#ff6b00`

### Changing the Background

```css
:root {
  --sentorix-void: #040608;   /* Main background */
  --sentorix-deep: #070c10;   /* Sidebar/header */
  --sentorix-card: #0d1520;   /* Panel cards */
}
```

---

## Reverting to Default Theme

### From the UI
1. Go to Stack Management → Advanced Settings
2. Search for "Custom CSS"
3. Clear the text box
4. Save changes

### From the system (automated restore)

```bash
# Find backup directory
ls /var/backup/sentorix-*/

# Restore config
sudo cp /var/backup/sentorix-TIMESTAMP/opensearch_dashboards.yml.bak \
  /etc/wazuh-dashboard/opensearch_dashboards.yml

# Restore logos
sudo cp /var/backup/sentorix-TIMESTAMP/opensearch_logo_*.svg \
  /usr/share/wazuh-dashboard/src/core/server/core_app/assets/default_branding/

# Restart
sudo systemctl restart wazuh-dashboard
```

---

## Troubleshooting

| Problem | Solution |
|---------|----------|
| CSS not applying | Clear browser cache (Ctrl+Shift+Delete) and hard-refresh |
| Fonts not loading | Check for CSP errors in browser console; use local fonts (see above) |
| Service won't start | `journalctl -u wazuh-dashboard -n 50` to check logs |
| Logo still shows original | Clear browser cache; check file permissions on SVG files |
| Style breaks after Wazuh update | Re-apply the CSS via Advanced Settings after each update |
| Colors look wrong | Ensure `theme.version: v8` is set in `opensearch_dashboards.yml` |

---

## Wazuh Dashboard Service Commands

```bash
# Start
sudo systemctl start wazuh-dashboard

# Stop
sudo systemctl stop wazuh-dashboard

# Restart
sudo systemctl restart wazuh-dashboard

# Check status
sudo systemctl status wazuh-dashboard

# View logs
sudo journalctl -u wazuh-dashboard -f

# Check config syntax
sudo /usr/share/wazuh-dashboard/bin/opensearch-dashboards \
  --config /etc/wazuh-dashboard/opensearch_dashboards.yml \
  --dry-run 2>&1 | head -20
```

---

## File Structure

After installation, the following files will be created/modified:

```
/usr/share/wazuh-dashboard/
├── plugins/wazuhCheck/public/assets/
│   ├── custom/
│   │   └── sentorix-theme.css          ← NEW: Theme CSS
│   └── logo.svg                        ← REPLACED: Sentorix logo
└── src/core/server/core_app/assets/
    └── default_branding/
        ├── opensearch_logo_default_mode.svg   ← REPLACED
        └── opensearch_logo_dark_mode.svg      ← REPLACED

/etc/wazuh-dashboard/
└── opensearch_dashboards.yml           ← MODIFIED: Added branding config

/var/backup/sentorix-TIMESTAMP/         ← NEW: Automatic backup
```

---

## Support

This theme is provided by **onlysec** for the Sentorix SIEM platform.

- For theme issues: Check browser console (F12) for CSS errors
- For Wazuh issues: https://documentation.wazuh.com
- For OpenSearch Dashboards API: https://opensearch.org/docs/

---

*Sentorix v1.0.0 — by onlysec | Not affiliated with Wazuh, Inc. or OpenSearch.*
