# Custom LED Configuration for OpenWrt

A zero-bloat, flash-safe, sub-1% CPU 2-layer RGB status LED controller with a native LuCI web interface for **Jio AirFiber AX6000** routers (`JIDU6J11`, `JIDU6111`, `JIDU6401`) running OpenWrt (`apk` / `opkg` snapshots).

* **Zero Runtime Flash Writes:** All live telemetry and state files run exclusively in volatile RAM (`/tmp` `tmpfs`). Internal SPI-NAND flash is written only when installing, uninstalling, or saving settings in LuCI.
* **Sub-1% CPU Footprint (`~0.1–0.3%`):** Built exclusively on OpenWrt's native `ash`, `uci`, `procd`, and Linux kernel sysfs interfaces with in-memory UCI caching, zero-fork sysfs reads, and merged single-packet latency probing.
* **Sysupgrade Snapshot Persistent:** Automatically registers all daemon, config, CLI manager, and LuCI files in `/etc/sysupgrade.conf` and `/etc/rc.local` so your configuration survives future OpenWrt snapshot upgrades.

## Features

* **Auto-Detected Sysfs LED Paths:** Dynamically locates Red, Green, and Blue status channels on startup across JIDU hardware revisions.
* **Router & Dumb AP Mode Ready:** Monitors physical link state across WAN and LAN Ethernet ports (`wan`, `eth0`, `eth1`, `lan1`–`lan4`) as well as USB tethering (`usb0` / `rndis0`).
* **Toggleable Primary & Backup Latency Servers:** Enable or disable **Primary Server** and **Backup Server** independently (or enter `0` / leave blank), with live **Last Ping** badges beside each field stored strictly in RAM (`/tmp`). Disabling both automatically disables **High Ping** alerts.
* **LuCI Status Lights Table (`System → Custom LED Configuration`):**
  * **Simple Color & Mode Controls:** Pick any of 7 RGB colors (`Red`, `Green`, `Blue`, `Yellow`, `Cyan`, `Violet`, `White`) or `Off`, and choose `Solid` or `Blink`.
  * **Smart Blink Cadence:** Layer 1 blinking states (such as **No Internet**) flash rapidly (`1s On / 1s Off`), while Layer 2 alerts (**Overheating**, **High Ping**, **AdGuard Off**) pulse for `1s` every `3s` over your active Layer 1 color—staggering sequentially if multiple alerts trigger together.
  * **Fault-Only `AdGuard Off` Monitor:** Silent while AdGuard Home is running normally; checks every 30 minutes and triggers a Layer 2 alert only if AdGuard stops.
  * **Night Mode (`Off` / `On`):** Scheduled blackout hours directly inside the Status Lights table with **Start** and **End** hour pickers.
  * **Automatic Conflict Prevention:** Graying out duplicate `(Color, Mode)` combinations in real time.
* **Interactive Install & Clean Uninstall:** Run with `install` to deploy or update (preserving existing LuCI settings) or `uninstall` to cleanly remove every file and restore stock LED behavior.

## Quick Installation

1. Connect to your router via SSH:
   ```sh
   ssh root@192.168.1.1
2. Run the blow given code or copy paste the whole code from custom_led_configuration.sh
   ```sh
   uclient-fetch -O /tmp/custom_led_configuration.sh [https://raw.githubusercontent.com/AlphaBeastInd/JIDU_LED_CONTROL/main/custom_led_configuration.sh](https://raw.githubusercontent.com/AlphaBeastInd/JIDU_LED_CONTROL/main/custom_led_configuration.sh) && sh /tmp/custom_led_configuration.sh && rm -f /tmp/custom_led_configuration.sh
3. type "install" for installing and "uninstall" for clean uninstalling no strings attached
