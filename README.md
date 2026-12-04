# JIDU_LED_CONTROL
simple oneclick script to add custom led lighting(sysupgrade persistent) to JIDU units running openwrt snapshot
# JIDU LED Control for OpenWrt

A zero-bloat, kernel-timer RGB status LED controller with a native LuCI web interface for **Jio AirFiber AX6000** routers (`JIDU6J11`, `JIDU6111`, `JIDU6401`) running OpenWrt (`apk` / `opkg` snapshots).

* **Zero Extra Packages & ~0% CPU:** Built exclusively on OpenWrt's native `ash`, `uci`, `procd`, and Linux kernel hardware LED triggers—no `bash`, `curl`, `ucode`, or background sub-second polling loops.
* **Sysupgrade Snapshot Persistent:** Automatically registers all daemon, config, and LuCI files in `/etc/sysupgrade.conf` and `/etc/rc.local` so your configuration survives future OpenWrt snapshot upgrades.
* **Clean LuCI Web Interface:** Manage colors, `Solid` / `Blink` modes, server latency checks, and `Night Mode` directly under **System → JIDU LED Control**.

## Features

* **Auto-Detected Sysfs LED Paths:** Dynamically locates Red, Green, and Blue status channels on startup across JIDU hardware revisions.
* **Router & Dumb AP Mode Ready:** Monitors physical link state across WAN and LAN Ethernet ports (`wan`, `eth0`, `eth1`, `lan1`–`lan4`) as well as USB tethering (`usb0` / `rndis0`).
* **Toggleable Primary & Backup Latency Servers:** Enable or disable **Primary Server** and **Backup Server** independently (or enter `0` / leave blank), with live **Last Ping** badges beside each field stored strictly in RAM (`/tmp`). Disabling both automatically disables **High Ping** alerts.
* **LuCI Status Lights Table (`System → JIDU LED Control`):**
  * **Simple Color & Mode Controls:** Pick any of 7 RGB colors (`Red`, `Green`, `Blue`, `Yellow`, `Cyan`, `Violet`, `White`) or `Off`, and choose `Solid` or `Blink`.
  * **Night Mode (`Off` / `On`):** Scheduled blackout hours directly inside the Status Lights table with **Start** and **End** hour pickers.
  * **Automatic Conflict Prevention:** Graying out duplicate `(Color, Mode)` combinations in real time.
  * **9 Configurable Statuses:** **Overheating**, **Night Mode**, **Unplugged**, **No Internet**, **High Ping**, **Online via VPN**, **WAN / LAN Online**, **Online via USB**, and **AdGuard**.
* **Interactive Install & Clean Uninstall:** Run with `install` to deploy or update (preserving existing LuCI settings) or `uninstall` to cleanly remove every file and restore stock LED behavior.

## Quick Installation

1. Connect to your router via SSH:
   ```sh
   ssh root@192.168.1.1
2. Run the blow given code or copy paste the whole code from custom_led_configuration.sh
   ```sh
   uclient-fetch -O /tmp/custom_led_configuration.sh [https://raw.githubusercontent.com/AlphaBeastInd/JIDU_LED_CONTROL/main/custom_led_configuration.sh](https://raw.githubusercontent.com/AlphaBeastInd/JIDU_LED_CONTROL/main/custom_led_configuration.sh) && sh /tmp/custom_led_configuration.sh && rm -f /tmp/custom_led_configuration.sh
