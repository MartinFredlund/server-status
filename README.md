# Server Status

A KDE Plasma 6 panel widget that monitors whether a web server is online. It displays a colored dot in your panel and provides a popup with status details and a manual refresh button.

## Features

- **Panel indicator** — a colored dot shows server status at a glance (green = online, red = offline, gray = checking)
- **Popup details** — click the dot to see the status label, monitored URL, and a "Check Now" button
- **Tooltip** — hover to see the URL and current status without opening the popup
- **Configurable** — set any URL and check interval (10–3600 seconds) through the standard widget settings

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
| Server URL | `https://fredlund.dev` | The URL to monitor |
| Check interval | 60 seconds | How often to check (10–3600s) |

## Requirements

- KDE Plasma 6.0 or later
- `curl` (used to perform HTTP checks)

## How It Works

A timer periodically runs `curl` against the configured URL via Plasma's executable data source. If the HTTP response code is 2xx or 3xx, the server is considered online. The panel dot and popup update accordingly with a smooth color transition.

## License

GPLv3
