# Server Status

A KDE Plasma 6 panel widget that watches several websites and one backup, and sums them up as a single colored dot in your panel. Click it for a line per site and one for the backup.

## Features

- **One dot, worst state wins:**
  - red: a site answers with an HTTP error (Cloudflare's 530 when the tunnel is down, a 502 from the app)
  - orange: the backup's last success is older than the limit (default 26 h), or its last run failed
  - gray: something could not be checked, e.g. the laptop is offline or away from the home network
  - green: everything checked and fine
- **Popup** — one row per site plus the backup's age, and a "Check Now" button
- **Tooltip** — the same rows on hover

## Installation

### From source

```bash
git clone https://github.com/MartinFredlund/server-status.git
cd server-status
kpackagetool6 -t Plasma/Applet -i .
```

To update an existing installation:

```bash
kpackagetool6 -t Plasma/Applet -u .
```

Then restart Plasma or log out and back in:

```bash
plasmashell --replace &
```

### Adding to your panel

1. Right-click your panel and select **Add Widgets...**
2. Search for **Server Status**
3. Drag it onto your panel

## Configuration

Right-click the widget and select **Configure...**

| Option | Default | Description |
|---|---|---|
| Sites | `https://fredlund.dev`, `https://evafredlundkeramik.se` | One URL per line |
| Check sites every | 60 seconds | 10–3600 s |
| Backup SSH host | `homeserver` | An `~/.ssh/config` alias with key login; empty turns the backup check off |
| Marker file | `evakeramik-backups/last-success` | Relative to the host's home folder; the backup job touches it only on success |
| Backup systemd unit | `evakeramik-backup.service` | A user unit; if its last run failed the dot turns orange at once |
| Too old after | 26 hours | A daily job plus some slack |

## Requirements

- KDE Plasma 6.0 or later
- `curl` (site checks) and `ssh` with key login to the backup host (backup check)

## How It Works

Every minute the widget runs `curl` against each site through Plasma's executable data source. A 2xx or 3xx answer is up (redirects count), a 4xx or 5xx is down, and no answer at all counts as "can't check", since that usually means the laptop is offline.

Every 10 minutes it runs one SSH command on the backup host. The host prints its own current time, the marker file's modification time and the unit's state, so the age is measured by the server's clock alone. This is a dead man's switch: the widget doesn't look for errors, it checks that a success happened recently. That also catches a job that silently stopped running.

## License

GPLv3
