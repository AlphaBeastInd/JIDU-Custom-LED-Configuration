# JIDU_LED_CONTROL
simple oneclick script to add custom led lighting(sysupgrade persistent) to JIDU units running openwrt snapshot
# JIDU LED Control for OpenWrt

A zero-bloat RGB status LED controller with a native LuCI web interface for **Jio AirFiber AX6000** routers (`JIDU6J11`, `JIDU6111`, `JIDU6401`) running OpenWrt (`apk` / `opkg` snapshots).

* **Zero Extra Packages:** Built exclusively on OpenWrt's native `ash`, `uci`, `procd`, and Linux kernel LED triggers—no `bash`, `curl`, or external dependencies required.
* **Sysupgrade Snapshot Persistent:** Automatically registers all daemon, config, and LuCI files in `/etc/sysupgrade.conf` and `/etc/rc.local` so your configuration survives future OpenWrt snapshot upgrades.
* **Interactive LuCI Web Interface:** Manage colors, solid/blink modes, millisecond timings, live server ping telemetry, and Night Mode (`Off` / `On` / `Dim` 10%–100%) under **System → JIDU LED Control** with automatic conflict graying.

## Features

* **Auto-Detected Sysfs LED Paths:** Dynamically locates Red, Green, and Blue status channels on startup across JIDU hardware revisions.
* **Unified WAN + LAN Detection:** Monitors physical link state across WAN and LAN Ethernet ports as well as USB tethering (`usb0` / `rndis0`).
* **Customizable Primary & Backup Latency Servers:** Enter any IPv4 address or domain name for **Primary Server** and **Backup Server**, with a live **Last Ping** readout box right next to each field (stored strictly in RAM `/tmp` to prevent flash wear).
* **9 Customizable Status Rules:**
  * **Router Overheating:** Alerts when SoC temperature crosses your configured threshold (with optional Night Mode override).
  * **Night Mode (`Off` / `On` / `Dim` 10%–100%):** Full blackout or dimmed brightness schedule directly inside the Status Lights table.
  * **Cable Unplugged:** Instant kernel carrier detection when WAN/LAN and USB cables are disconnected.
  * **No Internet:** Distinguishes physical link-up from upstream ISP outages.
  * **High Gaming Ping:** Measures latency against your Primary and Backup servers and alerts when RTT exceeds your limit.
  * **Internet + VPN:** Detects active `tailscale0` or WireGuard tunnels.
  * **WAN / LAN Online:** Active internet via primary Ethernet connection.
  * **USB Tethering:** Active failover internet via tethered USB device.
  * **AdGuard Active:** Periodic heartbeat pulse confirming `AdGuardHome` is running.
* **Interactive Install & Clean Uninstall:** Run with `install` to deploy or update (preserving existing LuCI settings) or `uninstall` to cleanly remove every file and restore stock LED behavior.

## Quick Installation

1. Connect to your router via SSH:
   ```sh
   ssh root@192.168.1.1
