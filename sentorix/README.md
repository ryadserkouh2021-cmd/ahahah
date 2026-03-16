# SENTORIX
### Custom Wazuh SIEM Theme — by onlysec

> A dark, tactical interface for Wazuh 4.7+ and OpenSearch Dashboards 2.x.  
> Replaces the default Wazuh GUI with the Sentorix aesthetic: void black, cyan accents, military typography.

---

## Quick Install

```bash
# 1. Clone the repo on your Wazuh server
git clone https://github.com/YOUR_USERNAME/sentorix.git
cd sentorix

# 2. Run the installer (as root)
sudo bash scripts/install.sh --url https://localhost --user admin --pass YOUR_PASSWORD
```

That's it. The installer handles everything automatically.

---

## What It Changes

- Full background, panel and card recoloring (void black `#040608`)
- Custom typography: **Orbitron** (headings) · **Share Tech Mono** (data) · **Rajdhani** (body)
- Severity badge colors: Critical `#ff3355` · High `#ff8c00` · Medium `#ffd200` · Low `#00c8ff`
- Custom scrollbars, spinners, and progress bars
- All tables, forms, modals, tabs, buttons, tooltips, pagination
- Wazuh-specific: agent status dots, compliance tags, MITRE tags, rule level badges
- Scanline CRT overlay effect
- Animated critical alert glow
- Replaces default OpenSearch logo with Sentorix SVG branding

---

## Full Step-by-Step Guide

### Prerequisites

| Requirement | Notes |
|------------|-------|
| Wazuh 4.7+ | With Dashboard service running |
| `curl` | Pre-installed on most Linux distros |
| Root / sudo | Required for file operations |
| Internet access | For Google Fonts (see offline section if air-gapped) |

---

### Step 1 — Log into your Wazuh server via SSH

```bash
ssh root@YOUR_WAZUH_SERVER_IP
```

---

### Step 2 — Install git (if not present)

```bash
# Debian / Ubuntu
apt-get install -y git

# RHEL / CentOS / Amazon Linux
yum install -y git
```

---

### Step 3 — Clone the Sentorix repository

```bash
cd /opt
git clone https://github.com/YOUR_USERNAME/sentorix.git
cd sentorix
```

---

### Step 4 — Run the installer

```bash
sudo bash scripts/install.sh \
  --url  https://localhost \
  --user admin \
  --pass YOUR_WAZUH_DASHBOARD_PASSWORD
```

**All available flags:**

| Flag | Default | Description |
|------|---------|-------------|
| `--url` | `https://localhost` | Your Wazuh Dashboard URL |
| `--user` | `admin` | Dashboard admin username |
| `--pass` | *(prompted)* | Dashboard admin password |
| `--dir` | `/usr/share/wazuh-dashboard` | Wazuh installation directory |
| `--no-restart` | — | Skip automatic service restart |

---

### Step 5 — Apply CSS in the Dashboard UI (required)

The API injection covers most settings automatically.  
For **full theme activation**, paste the CSS manually once:

1. Open your browser → go to `https://YOUR_WAZUH_IP`
2. Log in as **admin**
3. Click the **☰ hamburger menu** (top-left)
4. Go to **Stack Management**
5. In the left sidebar → **Advanced Settings**
6. In the search box type: **`Custom CSS`**
7. Click the text area and paste the contents of `theme/sentorix.css`
8. Click **Save changes**
9. Hard-refresh: **`Ctrl + Shift + R`**  (or `Cmd + Shift + R` on Mac)

✅ Sentorix is now fully active.

---

### Step 6 — Verify

Your Wazuh Dashboard should now show:
- Black/dark void background
- Cyan accent color on navigation and highlights
- Orbitron font in headers
- "Sentorix — by onlysec" in browser tab title
- Custom severity badge colors in alert tables

---

## External Access (non-localhost)

If your Wazuh Dashboard is behind a reverse proxy or has a custom URL:

```bash
sudo bash scripts/install.sh \
  --url  https://siem.yourcompany.com \
  --user admin \
  --pass YOUR_PASSWORD
```

If Wazuh is installed in a non-standard path:

```bash
sudo bash scripts/install.sh \
  --url  https://localhost \
  --user admin \
  --pass YOUR_PASSWORD \
  --dir  /opt/wazuh-dashboard
```

---

## Air-Gapped / Offline Servers

If your server has no internet access, fonts will fall back to system monospace/sans-serif fonts.  
To use the full Sentorix fonts offline:

```bash
# Run this on a machine with internet access
cd sentorix/assets
bash ../scripts/download-fonts.sh

# Then copy the whole sentorix/ folder to your air-gapped server
scp -r sentorix/ root@AIRGAP_SERVER_IP:/opt/sentorix
```

Then re-run the installer on the air-gapped server.

---

## Customization

All colors are CSS variables. Edit `theme/sentorix.css` at the top:

```css
:root {
  --sx-accent:      #00c8ff;   /* Main accent — cyan (default) */
  --sx-accent-dim:  #007aaa;   /* Dimmer version of accent */
  --sx-void:        #040608;   /* Main background */
  --sx-red:         #ff3355;   /* Critical severity */
  --sx-orange:      #ff8c00;   /* High severity */
  --sx-yellow:      #ffd200;   /* Medium severity */
  --sx-green:       #00ff88;   /* OK / online states */
}
```

**Preset accent color palettes:**

| Palette | `--sx-accent` | `--sx-accent-dim` |
|---------|--------------|-------------------|
| Cyan (default) | `#00c8ff` | `#007aaa` |
| Electric green | `#00ff88` | `#00805a` |
| Neon purple | `#b060ff` | `#6030aa` |
| Amber orange | `#ff9900` | `#aa6600` |

After editing, either re-run the installer or paste the updated CSS in Advanced Settings.

---

## Updating the Theme

```bash
cd /opt/sentorix
git pull
sudo bash scripts/install.sh --url https://localhost --user admin --pass YOUR_PASSWORD
```

---

## Uninstall / Revert to Default

```bash
cd /opt/sentorix
sudo bash scripts/uninstall.sh --url https://localhost --user admin --pass YOUR_PASSWORD
```

This will:
- Clear the injected CSS from OpenSearch Dashboards settings
- Restore original logos from backup
- Restore the original `opensearch_dashboards.yml`
- Restart the Wazuh Dashboard service

---

## Troubleshooting

| Problem | Fix |
|---------|-----|
| Theme not showing after install | Paste CSS manually in Advanced Settings (Step 5) |
| Fonts not loading | Server has no internet — use offline font method |
| `curl: (60) SSL cert problem` | Add `-k` flag, or use `--url http://localhost:5601` |
| Service won't restart | `sudo journalctl -u wazuh-dashboard -n 50` |
| CSS reverts after Wazuh update | Re-paste CSS in Advanced Settings after updates |
| Wrong password error | Verify with: `curl -sk -u admin:PASS https://localhost/api/status` |
| Logo still shows default | Clear browser cache: `Ctrl+Shift+Delete` → All time |

---

## File Structure

```
sentorix/
├── README.md                    ← You are here
├── theme/
│   └── sentorix.css             ← Main CSS theme (paste this in Advanced Settings)
├── assets/
│   ├── logo.svg                 ← Sentorix hexagon logo
│   └── favicon.svg              ← Browser tab icon
└── scripts/
    ├── install.sh               ← Main installer
    └── uninstall.sh             ← Revert to default
```

---

## Compatibility

| Component | Tested Version |
|-----------|---------------|
| Wazuh | 4.7.x, 4.8.x |
| OpenSearch Dashboards | 2.6.x, 2.8.x, 2.10.x |
| Wazuh Dashboard | 4.7.x, 4.8.x |
| Browsers | Chrome 120+, Firefox 121+, Edge 120+ |

---

*Sentorix v1.0.0 — by onlysec · Not affiliated with Wazuh, Inc. or OpenSearch*
