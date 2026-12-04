# JIDU_LED_CONTROL
simple oneclick script to add custom led lighting(sysupgrade persistent) to JIDU units running openwrt snapshot
# JIDU LED Control for OpenWrt

A zero-bloat, 2-layer RGB status LED controller with a native LuCI web interface for **Jio AirFiber AX6000** routers (`JIDU6J11`, `JIDU6111`, `JIDU6401`) running OpenWrt (`apk` / `opkg` snapshots).

* **Zero Extra Packages:** Built exclusively on OpenWrt's native `ash`, `uci`, `procd`, and Linux kernel LED triggers—no `bash`, `curl`, or external dependencies required.
* **Sysupgrade Snapshot Persistent:** Automatically registers all daemon, config, and LuCI files in `/etc/sysupgrade.conf` and `/etc/rc.local` so your configuration survives future OpenWrt snapshot upgrades.
* **2-Layer Blackout-Buffered Engine:** Layer 1 holds your active connection color while Layer 2 turns off Layer 1 for a crisp 180 ms blackout gap before and after every alert flash so overlaid colors never wash out.

## Features

* **Auto-Detected Sysfs LED Paths:** Dynamically locates Red, Green, and Blue status channels on startup across JIDU hardware revisions.
* **Unified WAN + LAN Detection:** Monitors physical link state across WAN and LAN Ethernet ports as well as USB tethering (`usb0` / `rndis0`).
* **Customizable Primary & Backup Latency Servers:** Enter any IPv4 address or domain name for **Primary Server** and **Backup Server**, paired with live **Last Ping** badges beside each field (stored strictly in RAM `/tmp` to prevent flash wear).
* **5-Column LuCI Status Lights Table (`System → JIDU LED Control`):**
  * **Night Mode (`Off` / `On`):** Scheduled blackout hours directly inside the Status Lights table with **Start** and **End** hour pickers.
  * **Automatic Conflict Prevention:** Graying out duplicate `(Color, Mode)` combinations in real time.
  * **9 Configurable Statuses:**
    * *Layer 1 Base States:* **WAN / LAN Online**, **Internet + VPN** (`tailscale0` / WireGuard), **USB Tethering**, **No Internet**, and **Cable Unplugged**.
    * *Layer 2 Overlay Alerts:* **Router Overheating** (with optional Night Mode override), **High Gaming Ping**, and **AdGuard Active** (`AdGuardHome` periodic heartbeat pulse).
* **Interactive Install & Clean Uninstall:** Run with `install` to deploy or update (preserving existing LuCI settings) or `uninstall` to cleanly remove every file and restore stock LED behavior.

## Quick Installation

1. Connect to your router via SSH:
   ```sh
   ssh root@192.168.1.1
