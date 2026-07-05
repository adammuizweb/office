# o.lan — Libre Office on-demand via browser (noVNC + Xvfb)

Access **Libre Office** (Writer, Calc, Impress) from any device browser — no Desktop Environment required. On-demand, auto-stops when idle.

## Architecture

```
Browser (client)
    ↓ HTTPS
Nginx (o.lan:443)
    ↓
noVNC / websockify (:6081)
    ↓ WebSocket → VNC
x11vnc (:5901)
    ↓
Xvfb (:98, 1920×1080)
    ↓
openbox + tint2 + Libre Office
```

## Features

- **On-demand**: Start via web UI, auto-stops after 30 min idle
- **Zero bloat**: No DE, no display manager, no compositor
- **Lightweight**: ~50 MB idle, Libre Office RAM only when active
- **Full office suite**: Writer, Calc, Impress, Draw, Math
- **File access**: Browse, open, save documents on server filesystem

## Quick Install

```bash
sudo bash install.sh
```

Custom domain:
```bash
DOMAIN=o.lan sudo bash install.sh
```

## Usage

1. Open `https://o.lan` in browser
2. Click "Mulai Session"
3. Libre Office Start Center appears in the noVNC frame
4. Choose Writer, Calc, or Impress
5. Close tab when done — session auto-stops after 30 min

## Manual Start/Stop

```bash
sudo systemctl start office-session.service   # Start
sudo systemctl stop office-session.service    # Stop
sudo systemctl status office-session.service  # Status
```

## Idle Auto-Stop

- Service stops automatically after 30 minutes with no VNC connection
- Timer resets on any mouse click/key press inside the VNC session
- Idle check runs every 1 minute via `office-idle.timer`

## Files

```
o.lan/
├── install.sh                    # Automated installer
├── server/
│   ├── office-session.sh         # Session launcher script
│   ├── office-session.service    # Systemd service unit
│   ├── idle-check.sh             # Idle detection script
│   ├── vnc-idle.service          # Idle check oneshot
│   └── vnc-idle.timer            # Idle check timer (1 min)
└── web/
    ├── index.html                # Web UI (offline + running states)
    ├── office.php                # Start/stop API
    ├── status.php                # Session status API
    ├── heartbeat.php             # Activity heartbeat
    ├── office-offline.html       # Offline fallback page
    └── nginx/
        └── o.lan.conf            # Nginx config template
```

## Dependencies

- Xvfb (virtual framebuffer)
- x11vnc (VNC server)
- websockify + noVNC (WebSocket → VNC bridge)
- openbox + tint2 (window manager + taskbar)
- Libre Office (with GTK3 integration)

## License

MIT
