cat << 'EOF' > /tmp/jidu-led.sh
#!/bin/sh
# ==============================================================================
# JIDU LED Control for OpenWrt (Jio AirFiber AX6000 / JIDU6J11 / 6111 / 6401)
# Author: AlphaBeastInd (https://github.com/AlphaBeastInd/JIDU_LED_CONTROL)
# License: GNU GPL v3.0
# Credits & Inspiration:
#   - u/dapotatopapi (https://www.reddit.com/user/dapotatopapi/)
#   - RandomDelta6 (https://github.com/RandomDelta6/Jio-Router-LED-Configuration)
# ==============================================================================
set -e

SIG_ID="alphabeastind_jidu_led_v4"

print_banner() {
    echo "================================================================"
    echo "  JIDU LED Control for OpenWrt  |  by AlphaBeastInd"
    echo "  Repo: https://github.com/AlphaBeastInd/JIDU_LED_CONTROL"
    echo "  Credits: u/dapotatopapi & RandomDelta6"
    echo "================================================================"
}

is_installed() {
    [ -f /usr/sbin/jidu-led ] || \
    [ -f /etc/init.d/jidu-led ] || \
    [ -f /etc/config/jidu_led ] || \
    [ -f /www/luci-static/resources/view/system/jidu_led.js ] || \
    [ -f /usr/share/luci/menu.d/luci-app-jidu-led.json ] || \
    [ -f /usr/share/rpcd/acl.d/luci-app-jidu-led.json ]
}

restore_stock_leds() {
    for d in /sys/class/leds/*; do
        [ -d "$d" ] || continue
        case "${d##*/}" in
            *red*status*|*status*red*|*green*status*|*status*green*|*blue*status*|*status*blue*)
                echo "none" > "$d/trigger" 2>/dev/null || true
                echo "0" > "$d/brightness" 2>/dev/null || true
                ;;
        esac
    done
}

do_uninstall() {
    if ! is_installed; then
        echo "Already uninstalled - JIDU LED Control is not present on this router."
        exit 0
    fi

    echo "[1/4] Stopping and disabling jidu-led service..."
    if [ -x /etc/init.d/jidu-led ]; then
        /etc/init.d/jidu-led stop 2>/dev/null || true
        /etc/init.d/jidu-led disable 2>/dev/null || true
    fi
    killall -9 jidu-led 2>/dev/null || true

    echo "[2/4] Removing daemon, config, and LuCI files..."
    rm -f /usr/sbin/jidu-led \
          /etc/init.d/jidu-led \
          /etc/config/jidu_led \
          /www/luci-static/resources/view/system/jidu_led.js \
          /usr/share/luci/menu.d/luci-app-jidu-led.json \
          /usr/share/rpcd/acl.d/luci-app-jidu-led.json \
          /tmp/jidu_led_ping1 \
          /tmp/jidu_led_ping2 \
          /tmp/jidu_led_state \
          /tmp/jidu_led_state.tmp

    echo "[3/4] Cleaning sysupgrade persistence and rc.local..."
    if [ -f /etc/sysupgrade.conf ]; then
        sed -i '/\/usr\/sbin\/jidu-led/d' /etc/sysupgrade.conf
        sed -i '/\/etc\/init.d\/jidu-led/d' /etc/sysupgrade.conf
        sed -i '/\/etc\/config\/jidu_led/d' /etc/sysupgrade.conf
        sed -i '/jidu_led\.js/d' /etc/sysupgrade.conf
        sed -i '/luci-app-jidu-led\.json/d' /etc/sysupgrade.conf
    fi
    if [ -f /etc/rc.local ]; then
        sed -i '/# BEGIN JIDU_LED/,/# END JIDU_LED/d' /etc/rc.local
    fi

    echo "[4/4] Resetting hardware LEDs and refreshing LuCI..."
    restore_stock_leds
    rm -rf /tmp/luci-indexcache /tmp/luci-modulecache
    /etc/init.d/rpcd restart 2>/dev/null || true

    echo "Uninstalled completely! All JIDU LED Control files have been removed."
}

do_install() {
    echo "[1/6] Cleaning up any legacy LED scripts..."
    for svc in internet_led internet-led jidu-led; do
        if [ -x "/etc/init.d/$svc" ]; then
            "/etc/init.d/$svc" stop 2>/dev/null || true
            [ "$svc" != "jidu-led" ] && "/etc/init.d/$svc" disable 2>/dev/null || true
        fi
    done
    killall -9 jidu-led 2>/dev/null || true
    rm -f /usr/bin/internet_led.sh /usr/sbin/internet-led /etc/init.d/internet_led /etc/init.d/internet-led

    echo "[2/6] Configuring /etc/config/jidu_led..."
    if [ ! -f /etc/config/jidu_led ]; then
        cat << 'CFG' > /etc/config/jidu_led
config global 'settings'
    option enabled '1'
    option overheat_override '1'
    option overheat_temp '80'
    option ping_limit '95'
    option ping_en1 '1'
    option ping_target1 '165.21.83.88'
    option ping_en2 '1'
    option ping_target2 '119.73.128.1'
    option signature 'alphabeastind_jidu_led_v4'

config state 'overheat'
    option color 'violet'
    option mode 'blink'
    option on_ms '400'
    option off_ms '400'

config state 'night'
    option color 'off'
    option mode '23'
    option on_ms '6'
    option off_ms '800'

config state 'unplugged'
    option color 'red'
    option mode 'solid'
    option on_ms '800'
    option off_ms '800'

config state 'no_internet'
    option color 'red'
    option mode 'blink'
    option on_ms '800'
    option off_ms '800'

config state 'high_ping'
    option color 'yellow'
    option mode 'blink'
    option on_ms '800'
    option off_ms '800'

config state 'vpn_online'
    option color 'cyan'
    option mode 'solid'
    option on_ms '800'
    option off_ms '800'

config state 'lan_online'
    option color 'green'
    option mode 'solid'
    option on_ms '800'
    option off_ms '800'

config state 'usb_online'
    option color 'blue'
    option mode 'solid'
    option on_ms '800'
    option off_ms '800'

config state 'adguard'
    option color 'blue'
    option mode 'blink'
    option on_ms '400'
    option off_ms '9600'
CFG
    else
        OLD_NM=$(uci -q get jidu_led.settings.night_mode || echo "")
        OLD_NS=$(uci -q get jidu_led.settings.night_start || echo "23")
        OLD_NE=$(uci -q get jidu_led.settings.night_end || echo "6")
        if [ -n "$OLD_NM" ]; then
            uci set jidu_led.night='state'
            if [ "$OLD_NM" = "1" ]; then
                uci set jidu_led.night.color='on'
            else
                uci set jidu_led.night.color='off'
            fi
            uci set jidu_led.night.mode="$OLD_NS"
            uci set jidu_led.night.on_ms="$OLD_NE"
            uci set jidu_led.night.off_ms='800'
            uci delete jidu_led.settings.night_mode 2>/dev/null || true
            uci delete jidu_led.settings.night_start 2>/dev/null || true
            uci delete jidu_led.settings.night_end 2>/dev/null || true
        fi
        if ! uci -q get jidu_led.night >/dev/null 2>&1; then
            uci set jidu_led.night='state'
            uci set jidu_led.night.color='off'
            uci set jidu_led.night.mode='23'
            uci set jidu_led.night.on_ms='6'
            uci set jidu_led.night.off_ms='800'
        fi
        CUR_NIGHT_COL=$(uci -q get jidu_led.night.color || echo "off")
        [ "$CUR_NIGHT_COL" = "dim" ] && uci set jidu_led.night.color='on'
        [ -z "$(uci -q get jidu_led.settings.ping_en1 || echo '')" ] && uci set jidu_led.settings.ping_en1='1'
        [ -z "$(uci -q get jidu_led.settings.ping_en2 || echo '')" ] && uci set jidu_led.settings.ping_en2='1'
        for st in overheat night unplugged no_internet high_ping vpn_online lan_online usb_online adguard; do
            uci delete "jidu_led.${st}.brightness" 2>/dev/null || true
        done
        uci set jidu_led.settings.signature="$SIG_ID"
        uci commit jidu_led
    fi

    echo "[3/6] Installing decoupled real-time LED daemon /usr/sbin/jidu-led..."
    cat << 'DAEMON' > /usr/sbin/jidu-led
#!/bin/sh
# JIDU LED Control Daemon (Decoupled Real-Time 2-Layer Engine) | Author: AlphaBeastInd
# https://github.com/AlphaBeastInd/JIDU_LED_CONTROL

find_led_dir() {
    col="$1"
    for d in /sys/class/leds/*; do
        [ -d "$d" ] || continue
        name="${d##*/}"
        case "$name" in
            *"$col"*status*|*status*"$col"*)
                echo "$d"
                return 0
                ;;
        esac
    done
    for d in /sys/class/leds/*; do
        [ -d "$d" ] || continue
        name="${d##*/}"
        case "$name" in
            *wlan*|*phy*|*wifi*) continue ;;
            *"$col"*)
                echo "$d"
                return 0
                ;;
        esac
    done
    echo "/sys/class/leds/${col}:status"
}

RED_DIR=$(find_led_dir red)
GREEN_DIR=$(find_led_dir green)
BLUE_DIR=$(find_led_dir blue)

R_MAX=$(cat "$RED_DIR/max_brightness" 2>/dev/null || echo 255)
G_MAX=$(cat "$GREEN_DIR/max_brightness" 2>/dev/null || echo 255)
B_MAX=$(cat "$BLUE_DIR/max_brightness" 2>/dev/null || echo 255)

PING1_FILE="/tmp/jidu_led_ping1"
PING2_FILE="/tmp/jidu_led_ping2"
STATE_FILE="/tmp/jidu_led_state"
BUFFER_SEC="0.18"
MAIN_PID="$$"

ms_to_sec() {
    ms="$1"
    [ -z "$ms" ] && ms=800
    [ "$ms" -lt 50 ] && ms=50
    printf '%d.%03d' $((ms / 1000)) $((ms % 1000))
}

min_ms() {
    [ "$1" -lt "$2" ] && echo "$1" || echo "$2"
}

set_raw_solid() {
    [ -d "$RED_DIR" ] && { echo "none" > "$RED_DIR/trigger" 2>/dev/null; echo "$1" > "$RED_DIR/brightness" 2>/dev/null; }
    [ -d "$GREEN_DIR" ] && { echo "none" > "$GREEN_DIR/trigger" 2>/dev/null; echo "$2" > "$GREEN_DIR/brightness" 2>/dev/null; }
    [ -d "$BLUE_DIR" ] && { echo "none" > "$BLUE_DIR/trigger" 2>/dev/null; echo "$3" > "$BLUE_DIR/brightness" 2>/dev/null; }
}

apply_color_solid() {
    case "$1" in
        red)    set_raw_solid "$R_MAX" 0 0 ;;
        green)  set_raw_solid 0 "$G_MAX" 0 ;;
        blue)   set_raw_solid 0 0 "$B_MAX" ;;
        yellow) set_raw_solid "$R_MAX" "$G_MAX" 0 ;;
        cyan)   set_raw_solid 0 "$G_MAX" "$B_MAX" ;;
        violet) set_raw_solid "$R_MAX" 0 "$B_MAX" ;;
        white)  set_raw_solid "$R_MAX" "$G_MAX" "$B_MAX" ;;
        *)      set_raw_solid 0 0 0 ;;
    esac
}

blackout_buffer() {
    apply_color_solid "off"
    sleep "$BUFFER_SEC"
}

try_hw_timer() {
    ch_dir="$1"
    on_ms="$2"
    off_ms="$3"
    [ -d "$ch_dir" ] || return 1
    set_raw_solid 0 0 0
    echo "timer" > "$ch_dir/trigger" 2>/dev/null || return 1
    if [ -f "$ch_dir/delay_on" ] && [ -f "$ch_dir/delay_off" ]; then
        echo "$on_ms" > "$ch_dir/delay_on" 2>/dev/null
        echo "$off_ms" > "$ch_dir/delay_off" 2>/dev/null
        return 0
    fi
    return 1
}

run_sw_blink_window() {
    color="$1"
    on_ms="$2"
    off_ms="$3"
    win_ms="$4"
    on_s=$(ms_to_sec "$on_ms")
    off_s=$(ms_to_sec "$off_ms")
    step_ms=$((on_ms + off_ms))
    [ "$step_ms" -lt 100 ] && step_ms=100
    done_ms=0
    while [ "$done_ms" -lt "$win_ms" ]; do
        apply_color_solid "$color"
        sleep "$on_s"
        apply_color_solid "off"
        sleep "$off_s"
        done_ms=$((done_ms + step_ms))
    done
}

# ----------------------------------------------------------------------
# BACKGROUND PROBE WORKER (Runs all network/sensor checks asynchronously)
# ----------------------------------------------------------------------
probe_worker() {
    p_check_links() {
        P_WIRED=0
        WAN_IF=$(uci -q get network.wan.device || uci -q get network.wan.ifname || echo "")
        for iface in $WAN_IF wan eth0 eth1 lan1 lan2 lan3 lan4; do
            [ -z "$iface" ] && continue
            if [ "$(cat "/sys/class/net/$iface/carrier" 2>/dev/null)" = "1" ]; then
                P_WIRED=1
                break
            fi
        done
        if [ "$P_WIRED" -eq 0 ]; then
            for netdir in /sys/class/net/*; do
                iface="${netdir##*/}"
                case "$iface" in
                    lo|wlan*|phy*|br-*|tailscale*|wg*|usb*|rndis*|wwan*|sit*|gre*|ip6tnl*) continue ;;
                esac
                if [ "$(cat "$netdir/carrier" 2>/dev/null)" = "1" ]; then
                    P_WIRED=1
                    break
                fi
            done
        fi
        P_USB=0
        for uif in usb0 rndis0; do
            if [ "$(cat "/sys/class/net/$uif/carrier" 2>/dev/null)" = "1" ]; then
                P_USB=1
                break
            fi
        done
    }

    p_probe_host() {
        en="$1"
        host="$2"
        out_f="$3"
        if [ "$en" != "1" ] || [ -z "$host" ] || [ "$host" = "0" ]; then
            echo "Disabled" > "$out_f"
            echo "DISABLED"
            return
        fi
        now=$(date +%H:%M:%S)
        out=$(ping -c 1 -W 2 "$host" 2>/dev/null || true)
        rtt_full=$(printf '%s\n' "$out" | sed -n 's/.*time=\([0-9.]*\).*/\1/p' | head -n 1)
        if [ -n "$rtt_full" ]; then
            echo "${rtt_full} ms (${now})" > "$out_f"
            rtt_int="${rtt_full%%.*}"
            [ -z "$rtt_int" ] && rtt_int=0
            echo "$rtt_int"
        else
            echo "Timeout (${now})" > "$out_f"
            echo "TIMEOUT"
        fi
    }

    while kill -0 "$MAIN_PID" 2>/dev/null; do
        P_EN=$(uci -q get jidu_led.settings.enabled || echo 1)
        if [ "$P_EN" != "1" ]; then
            sleep 2
            continue
        fi

        P_OVH_TEMP=$(uci -q get jidu_led.settings.overheat_temp || echo 80)
        P_PING_LIM=$(uci -q get jidu_led.settings.ping_limit || echo 95)
        P_EN1=$(uci -q get jidu_led.settings.ping_en1 || echo 1)
        P_T1=$(uci -q get jidu_led.settings.ping_target1 || echo "")
        P_EN2=$(uci -q get jidu_led.settings.ping_en2 || echo 1)
        P_T2=$(uci -q get jidu_led.settings.ping_target2 || echo "")

        # 1. Thermal check
        P_OVH=0
        max_t=0
        for z in /sys/class/thermal/thermal_zone*/temp; do
            [ -r "$z" ] || continue
            t=$(cat "$z" 2>/dev/null)
            case "$t" in ''|*[!0-9]*) continue ;; esac
            [ "$t" -gt 1000 ] && t=$((t / 1000))
            [ "$t" -gt "$max_t" ] && max_t="$t"
        done
        [ "$max_t" -ge "$P_OVH_TEMP" ] && P_OVH=1

        # 2. Link & Internet check
        p_check_links
        P_ONLINE=0
        P_BASE="unplugged"
        P_HIGH_PING=0
        P_AG_UP=0

        if [ "$P_WIRED" -eq 0 ] && [ "$P_USB" -eq 0 ]; then
            P_BASE="unplugged"
            echo "Offline (unplugged)" > "$PING1_FILE"
            echo "Offline (unplugged)" > "$PING2_FILE"
        elif ! { ping -c 1 -W 1 1.1.1.1 >/dev/null 2>&1 || ping -c 1 -W 1 8.8.8.8 >/dev/null 2>&1; }; then
            P_BASE="no_internet"
            echo "Offline (no internet)" > "$PING1_FILE"
            echo "Offline (no internet)" > "$PING2_FILE"
        else
            P_ONLINE=1
            if [ "$P_USB" -eq 1 ] && { [ "$P_WIRED" -eq 0 ] || ip route get 1.1.1.1 2>/dev/null | grep -Eq 'dev (usb0|rndis0)'; }; then
                P_BASE="usb_online"
            elif ip -4 addr show dev tailscale0 2>/dev/null | grep -q 'inet ' || ip -4 addr show type wireguard 2>/dev/null | grep -q 'inet '; then
                P_BASE="vpn_online"
            else
                P_BASE="lan_online"
            fi

            # 3. Latency check (Primary first, fallback to Backup; both disabled => off)
            r1=$(p_probe_host "$P_EN1" "$P_T1" "$PING1_FILE")
            r2=$(p_probe_host "$P_EN2" "$P_T2" "$PING2_FILE")

            if [ "$r1" = "DISABLED" ] && [ "$r2" = "DISABLED" ]; then
                P_HIGH_PING=0
            elif [ "$r1" != "DISABLED" ] && [ "$r1" != "TIMEOUT" ]; then
                [ "$r1" -gt "$P_PING_LIM" ] && P_HIGH_PING=1
            elif [ "$r2" != "DISABLED" ] && [ "$r2" != "TIMEOUT" ]; then
                [ "$r2" -gt "$P_PING_LIM" ] && P_HIGH_PING=1
            else
                P_HIGH_PING=1
            fi

            # 4. AdGuard process check
            if pidof AdGuardHome >/dev/null 2>&1 || pgrep -f AdGuardHome >/dev/null 2>&1; then
                P_AG_UP=1
            fi
        fi

        cat << STATE > "${STATE_FILE}.tmp"
PROBE_ONLINE=$P_ONLINE
PROBE_BASE="$P_BASE"
PROBE_OVH=$P_OVH
PROBE_HIGH_PING=$P_HIGH_PING
PROBE_AG_UP=$P_AG_UP
STATE
        mv -f "${STATE_FILE}.tmp" "$STATE_FILE"
        sleep 2
    done
}

# ----------------------------------------------------------------------
# MAIN REAL-TIME LED RENDER LOOP (Zero network I/O - pure millisecond timing)
# ----------------------------------------------------------------------
LAST_SIG=""
RELOAD_CFG=1
AG_ELAPSED=0
L2_ACTIVE_KEY=""
L2_PHASE="PAUSE"
L2_REM_MS=0

load_state_vars() {
    st="$1"
    eval "${st}_color=\$(uci -q get jidu_led.${st}.color || echo off)"
    eval "${st}_mode=\$(uci -q get jidu_led.${st}.mode || echo solid)"
    eval "${st}_on=\$(uci -q get jidu_led.${st}.on_ms || echo 800)"
    eval "${st}_off=\$(uci -q get jidu_led.${st}.off_ms || echo 800)"
}

load_config() {
    ENABLED=$(uci -q get jidu_led.settings.enabled || echo 1)
    OVERHEAT_OVR=$(uci -q get jidu_led.settings.overheat_override || echo 1)
    PING_EN1=$(uci -q get jidu_led.settings.ping_en1 || echo 1)
    PING_T1=$(uci -q get jidu_led.settings.ping_target1 || echo "")
    PING_EN2=$(uci -q get jidu_led.settings.ping_en2 || echo 1)
    PING_T2=$(uci -q get jidu_led.settings.ping_target2 || echo "")

    PING_ACTIVE=0
    if { [ "$PING_EN1" = "1" ] && [ -n "$PING_T1" ] && [ "$PING_T1" != "0" ]; } || \
       { [ "$PING_EN2" = "1" ] && [ -n "$PING_T2" ] && [ "$PING_T2" != "0" ]; }; then
        PING_ACTIVE=1
    fi

    for st in overheat night unplugged no_internet high_ping vpn_online lan_online usb_online adguard; do
        load_state_vars "$st"
    done

    LAST_SIG=""
    L2_ACTIVE_KEY=""
    L2_PHASE="PAUSE"
    L2_REM_MS=0
    RELOAD_CFG=0
}

is_night_blackout() {
    [ "$night_color" = "on" ] || return 1
    n_start="${night_mode:-23}"
    n_end="${night_on:-6}"
    case "$n_start" in ''|*[!0-9]*) n_start=23 ;; esac
    case "$n_end" in ''|*[!0-9]*) n_end=6 ;; esac

    hr=$(date +%H | sed 's/^0//')
    [ -z "$hr" ] && hr=0

    if [ "$n_start" -gt "$n_end" ]; then
        [ "$hr" -ge "$n_start" ] || [ "$hr" -lt "$n_end" ]
    elif [ "$n_start" -lt "$n_end" ]; then
        [ "$hr" -ge "$n_start" ] && [ "$hr" -lt "$n_end" ]
    else
        return 1
    fi
}

boot_signature() {
    apply_color_solid "cyan"
    sleep 0.25
    apply_color_solid "violet"
    sleep 0.25
    apply_color_solid "green"
    sleep 0.25
    apply_color_solid "off"
}

echo "Waiting..." > "$PING1_FILE"
echo "Waiting..." > "$PING2_FILE"
cat << INITSTATE > "$STATE_FILE"
PROBE_ONLINE=0
PROBE_BASE="unplugged"
PROBE_OVH=0
PROBE_HIGH_PING=0
PROBE_AG_UP=0
INITSTATE

boot_signature
probe_worker &
PROBE_PID=$!

trap 'RELOAD_CFG=1' HUP
trap 'kill $PROBE_PID 2>/dev/null || true; exit 0' TERM INT EXIT

while true; do
    [ "$RELOAD_CFG" -eq 1 ] && load_config

    if [ "$ENABLED" != "1" ]; then
        if [ "$LAST_SIG" != "DISABLED" ]; then
            apply_color_solid "off"
            LAST_SIG="DISABLED"
            L2_ACTIVE_KEY=""
        fi
        sleep 1
        continue
    fi

    PROBE_ONLINE=0
    PROBE_BASE="unplugged"
    PROBE_OVH=0
    PROBE_HIGH_PING=0
    PROBE_AG_UP=0
    [ -r "$STATE_FILE" ] && . "$STATE_FILE" 2>/dev/null || true

    NIGHT_OFF=0
    is_night_blackout && NIGHT_OFF=1

    # LAYER 1: Base Connection State & Color
    BASE_STATE="$PROBE_BASE"
    if [ "$NIGHT_OFF" -eq 1 ]; then
        BASE_STATE="night_blackout"
        BASE_COLOR="off"
        BASE_MODE="solid"
        BASE_ON=800
        BASE_OFF=800
    else
        if [ "$BASE_STATE" = "usb_online" ] && [ "$usb_online_color" = "off" ]; then
            BASE_STATE="lan_online"
        elif [ "$BASE_STATE" = "vpn_online" ] && [ "$vpn_online_color" = "off" ]; then
            BASE_STATE="lan_online"
        fi
        eval "BASE_COLOR=\$${BASE_STATE}_color"
        eval "BASE_MODE=\$${BASE_STATE}_mode"
        eval "BASE_ON=\$${BASE_STATE}_on"
        eval "BASE_OFF=\$${BASE_STATE}_off"
    fi

    # LAYER 2: Active Overlay Alerts
    L2_LIST=""
    L2_COUNT=0

    if [ "$PROBE_OVH" -eq 1 ] && [ "$overheat_color" != "off" ] && { [ "$OVERHEAT_OVR" = "1" ] || [ "$NIGHT_OFF" -eq 0 ]; }; then
        L2_LIST="$L2_LIST overheat"
        L2_COUNT=$((L2_COUNT + 1))
    fi

    if [ "$PROBE_ONLINE" -eq 1 ] && [ "$NIGHT_OFF" -eq 0 ] && [ "$PING_ACTIVE" -eq 1 ] && [ "$PROBE_HIGH_PING" -eq 1 ] && [ "$high_ping_color" != "off" ]; then
        L2_LIST="$L2_LIST high_ping"
        L2_COUNT=$((L2_COUNT + 1))
    fi

    if [ "$PROBE_ONLINE" -eq 1 ] && [ "$NIGHT_OFF" -eq 0 ] && [ "$adguard_color" != "off" ]; then
        AG_WAIT="${adguard_off:-9600}"
        if [ "$AG_ELAPSED" -ge "$AG_WAIT" ]; then
            if [ "$PROBE_AG_UP" -eq 1 ]; then
                L2_LIST="$L2_LIST adguard"
                L2_COUNT=$((L2_COUNT + 1))
            else
                AG_ELAPSED=0
            fi
        fi
    else
        AG_ELAPSED=0
    fi

    # RENDER: Layer 1, Single Layer 2 with Blackout Buffer, or Staggered Queue
    if [ "$L2_COUNT" -eq 0 ]; then
        if [ -n "$L2_ACTIVE_KEY" ]; then
            blackout_buffer
            L2_ACTIVE_KEY=""
            L2_PHASE="PAUSE"
            L2_REM_MS=0
            LAST_SIG=""
        fi

        SIG="L1|${BASE_STATE}|${BASE_COLOR}|${BASE_MODE}|${BASE_ON}|${BASE_OFF}"
        if [ "$BASE_COLOR" = "off" ] || [ "$BASE_MODE" = "solid" ]; then
            if [ "$SIG" != "$LAST_SIG" ]; then
                apply_color_solid "$BASE_COLOR"
                LAST_SIG="$SIG"
            fi
            sleep 1
        else
            HW_OK=0
            if [ "$SIG" != "$LAST_SIG" ]; then
                case "$BASE_COLOR" in
                    red)   try_hw_timer "$RED_DIR" "$BASE_ON" "$BASE_OFF" && HW_OK=1 ;;
                    green) try_hw_timer "$GREEN_DIR" "$BASE_ON" "$BASE_OFF" && HW_OK=1 ;;
                    blue)  try_hw_timer "$BLUE_DIR" "$BASE_ON" "$BASE_OFF" && HW_OK=1 ;;
                esac
                if [ "$HW_OK" -eq 1 ]; then
                    LAST_SIG="HW|${SIG}"
                else
                    LAST_SIG="SW|${SIG}"
                fi
            else
                case "$LAST_SIG" in
                    HW\|*) HW_OK=1 ;;
                esac
            fi

            if [ "$HW_OK" -eq 1 ]; then
                sleep 1
            else
                run_sw_blink_window "$BASE_COLOR" "$BASE_ON" "$BASE_OFF" 1000
            fi
        fi
        [ "$PROBE_ONLINE" -eq 1 ] && [ "$adguard_color" != "off" ] && AG_ELAPSED=$((AG_ELAPSED + 1000))

    elif [ "$L2_COUNT" -eq 1 ]; then
        for al in $L2_LIST; do
            eval "AL_COLOR=\$${al}_color"
            eval "AL_MODE=\$${al}_mode"
            eval "AL_ON=\$${al}_on"
            eval "AL_OFF=\$${al}_off"
            KEY="${al}|${AL_COLOR}|${AL_MODE}|${AL_ON}|${AL_OFF}"

            if [ "$al" = "adguard" ]; then
                blackout_buffer
                apply_color_solid "$AL_COLOR"
                sleep "$(ms_to_sec "$AL_ON")"
                blackout_buffer
                apply_color_solid "$BASE_COLOR"
                AG_ELAPSED=0
                L2_ACTIVE_KEY=""
                LAST_SIG=""
                sleep 1
            elif [ "$AL_MODE" = "solid" ]; then
                if [ "$L2_ACTIVE_KEY" != "$KEY" ]; then
                    blackout_buffer
                    apply_color_solid "$AL_COLOR"
                    L2_ACTIVE_KEY="$KEY"
                    LAST_SIG="L2S|${KEY}"
                fi
                sleep 1
                [ "$PROBE_ONLINE" -eq 1 ] && [ "$adguard_color" != "off" ] && AG_ELAPSED=$((AG_ELAPSED + 1000))
            else
                if [ "$L2_ACTIVE_KEY" != "$KEY" ] || [ "$L2_REM_MS" -le 0 ]; then
                    if [ "$L2_ACTIVE_KEY" != "$KEY" ] || [ "$L2_PHASE" = "PAUSE" ]; then
                        blackout_buffer
                        apply_color_solid "$AL_COLOR"
                        L2_ACTIVE_KEY="$KEY"
                        L2_PHASE="FLASH"
                        L2_REM_MS="$AL_ON"
                    else
                        blackout_buffer
                        apply_color_solid "$BASE_COLOR"
                        L2_PHASE="PAUSE"
                        L2_REM_MS="$AL_OFF"
                    fi
                fi

                if [ "$L2_PHASE" = "FLASH" ]; then
                    apply_color_solid "$AL_COLOR"
                else
                    apply_color_solid "$BASE_COLOR"
                fi
                LAST_SIG="L2B|${KEY}|${L2_PHASE}"

                STEP=$(min_ms "$L2_REM_MS" 1000)
                sleep "$(ms_to_sec "$STEP")"
                L2_REM_MS=$((L2_REM_MS - STEP))
                [ "$PROBE_ONLINE" -eq 1 ] && [ "$adguard_color" != "off" ] && AG_ELAPSED=$((AG_ELAPSED + STEP))
            fi
        done

    else
        L2_ACTIVE_KEY="STAGGER"
        LAST_SIG="STAGGER"
        for al in $L2_LIST; do
            eval "AL_COLOR=\$${al}_color"
            eval "AL_MODE=\$${al}_mode"
            eval "AL_ON=\$${al}_on"
            FLASH_MS=$(min_ms "$AL_ON" 1500)
            [ "$AL_MODE" = "solid" ] && FLASH_MS=800

            blackout_buffer
            apply_color_solid "$AL_COLOR"
            sleep "$(ms_to_sec "$FLASH_MS")"
            blackout_buffer
            apply_color_solid "$BASE_COLOR"
            sleep 1.5

            if [ "$al" = "adguard" ]; then
                AG_ELAPSED=0
            elif [ "$PROBE_ONLINE" -eq 1 ] && [ "$adguard_color" != "off" ]; then
                AG_ELAPSED=$((AG_ELAPSED + FLASH_MS + 1860))
            fi
        done
    fi
done
DAEMON
chmod +x /usr/sbin/jidu-led

    echo "[4/6] Installing procd service /etc/init.d/jidu-led..."
    cat << 'INIT' > /etc/init.d/jidu-led
#!/bin/sh /etc/rc.common

START=99
USE_PROCD=1

start_service() {
    procd_open_instance
    procd_set_param command /usr/sbin/jidu-led
    procd_set_param respawn 3600 5 0
    procd_close_instance
}

reload_service() {
    restart
}

service_triggers() {
    procd_add_reload_trigger "jidu_led"
}
INIT
    chmod +x /etc/init.d/jidu-led

    echo "[5/6] Installing LuCI web interface..."
    mkdir -p /www/luci-static/resources/view/system /usr/share/luci/menu.d /usr/share/rpcd/acl.d

    cat << 'MENU' > /usr/share/luci/menu.d/luci-app-jidu-led.json
{
    "admin/system/jidu_led": {
        "title": "JIDU LED Control",
        "order": 65,
        "action": {
            "type": "view",
            "path": "system/jidu_led"
        },
        "depends": {
            "acl": [ "luci-app-jidu-led" ],
            "uci": { "jidu_led": true }
        }
    }
}
MENU

    cat << 'ACL' > /usr/share/rpcd/acl.d/luci-app-jidu-led.json
{
    "luci-app-jidu-led": {
        "description": "Grant UCI and live ping readout access to JIDU LED Control (AlphaBeastInd/JIDU_LED_CONTROL)",
        "read": {
            "uci": [ "jidu_led" ],
            "file": {
                "/tmp/jidu_led_ping1": [ "read" ],
                "/tmp/jidu_led_ping2": [ "read" ]
            }
        },
        "write": {
            "uci": [ "jidu_led" ]
        }
    }
}
ACL

    cat << 'VIEW' > /www/luci-static/resources/view/system/jidu_led.js
'use strict';
'require view';
'require form';
'require uci';
'require fs';
'require poll';

/*
 * JIDU LED Control - LuCI Web Interface
 * Author: AlphaBeastInd (https://github.com/AlphaBeastInd/JIDU_LED_CONTROL)
 * Credits: u/dapotatopapi & RandomDelta6
 */

var REPO_URL = 'https://github.com/AlphaBeastInd/JIDU_LED_CONTROL';

var STATE_META = {
    overheat:    { title: 'Overheating',      hint: 'Overlay alert when router temperature exceeds limit' },
    night:       { title: 'Night Mode',       hint: 'Scheduled sleeping hours blackout' },
    unplugged:   { title: 'Unplugged',        hint: 'Base state when WAN and LAN cables are disconnected' },
    no_internet: { title: 'No Internet',      hint: 'Base state when cable is connected without internet' },
    high_ping:   { title: 'High Ping',        hint: 'Overlay alert when enabled server latency exceeds limit' },
    vpn_online:  { title: 'Online via VPN',   hint: 'Base state when online with Tailscale or WireGuard' },
    lan_online:  { title: 'WAN / LAN Online', hint: 'Base state when online via WAN or LAN cable' },
    usb_online:  { title: 'Online via USB',   hint: 'Base state when online via tethered USB device' },
    adguard:     { title: 'AdGuard',          hint: 'Periodic overlay pulse while AdGuard Home runs' }
};

var COLOR_KEYS = ['off', 'red', 'green', 'blue', 'yellow', 'cyan', 'violet', 'white'];
var COLOR_NAMES = {
    off: 'Off',
    red: 'Red',
    green: 'Green',
    blue: 'Blue',
    yellow: 'Yellow',
    cyan: 'Cyan',
    violet: 'Violet',
    white: 'White'
};

var NIGHT_STATE_KEYS = ['off', 'on'];
var NIGHT_STATE_VALS = ['Off', 'On'];

var MODE_KEYS = ['solid', 'blink'];
var MODE_NAMES = {
    solid: 'Solid',
    blink: 'Blink'
};

var ACTIVE_COLORS = ['red', 'green', 'blue', 'yellow', 'cyan', 'violet', 'white'];

var HOUR_KEYS = [];
var HOUR_VALS = [];
(function() {
    for (var h = 0; h < 24; h++) {
        HOUR_KEYS.push(String(h));
        if (h === 0) HOUR_VALS.push('12:00 AM');
        else if (h < 12) HOUR_VALS.push(h + ':00 AM');
        else if (h === 12) HOUR_VALS.push('12:00 PM');
        else HOUR_VALS.push((h - 12) + ':00 PM');
    }
})();

function wrapInlineLabel(prefix, el, suffix) {
    var parts = [
        E('span', { 'style': 'font-size:11px;opacity:0.75;white-space:nowrap;' }, prefix),
        el
    ];
    if (suffix)
        parts.push(E('span', { 'style': 'font-size:11px;opacity:0.75;white-space:nowrap;' }, suffix));
    return E('div', { 'style': 'display:inline-flex;align-items:center;gap:4px;' }, parts);
}

function syncConflicts(root) {
    var rows = root.querySelectorAll('tr[data-sid]');
    if (!rows.length)
        return;

    var items = [];
    rows.forEach(function(tr) {
        var sid = tr.getAttribute('data-sid');
        if (!STATE_META[sid] || sid === 'night')
            return;
        var cSel = tr.querySelector('[data-name="color"] select, select[id*=".color"]');
        var mSel = tr.querySelector('[data-name="mode"] select, select[id*=".mode"]');
        if (cSel && mSel) {
            items.push({
                sid: sid,
                label: STATE_META[sid].title,
                cSel: cSel,
                mSel: mSel
            });
        }
    });

    var used = {};
    items.forEach(function(it) {
        var c = it.cSel.value;
        var m = it.mSel.value;
        if (c && c !== 'off' && m) {
            var key = c + ':' + m;
            if (!used[key])
                used[key] = it.label;
        }
    });

    items.forEach(function(it) {
        var c = it.cSel.value;
        var m = it.mSel.value;
        if (c && c !== 'off') {
            var key = c + ':' + m;
            if (used[key] && used[key] !== it.label) {
                var alt = (m === 'solid') ? 'blink' : 'solid';
                if (!used[c + ':' + alt]) {
                    it.mSel.value = alt;
                    it.mSel.dispatchEvent(new Event('change', { bubbles: true }));
                }
            }
        }
    });

    used = {};
    items.forEach(function(it) {
        var c = it.cSel.value;
        var m = it.mSel.value;
        if (c && c !== 'off' && m)
            used[c + ':' + m] = it.label;
    });

    items.forEach(function(it) {
        var curC = it.cSel.value;

        Array.prototype.forEach.call(it.cSel.options, function(opt) {
            var val = opt.value;
            if (val === 'off') {
                opt.disabled = false;
                opt.textContent = COLOR_NAMES.off;
                return;
            }
            var sOwn = used[val + ':solid'];
            var bOwn = used[val + ':blink'];
            var bothTaken = sOwn && sOwn !== it.label && bOwn && bOwn !== it.label;
            opt.disabled = !!bothTaken;
            opt.textContent = bothTaken
                ? (COLOR_NAMES[val] + ' (In use)')
                : COLOR_NAMES[val];
        });

        Array.prototype.forEach.call(it.mSel.options, function(opt) {
            var mVal = opt.value;
            var owner = (curC && curC !== 'off') ? used[curC + ':' + mVal] : null;
            var taken = owner && owner !== it.label;
            opt.disabled = !!taken;
            opt.textContent = taken
                ? (MODE_NAMES[mVal] + ' (Used by ' + owner + ')')
                : MODE_NAMES[mVal];
        });
    });
}

function updatePingBadges() {
    Promise.all([
        fs.read('/tmp/jidu_led_ping1').catch(function() { return ''; }),
        fs.read('/tmp/jidu_led_ping2').catch(function() { return ''; })
    ]).then(function(res) {
        var b1 = document.getElementById('jidu-ping-badge-1');
        var b2 = document.getElementById('jidu-ping-badge-2');
        var t1 = (res[0] || '').trim() || 'Waiting...';
        var t2 = (res[1] || '').trim() || 'Waiting...';
        if (b1) b1.textContent = 'Last Ping: ' + t1;
        if (b2) b2.textContent = 'Last Ping: ' + t2;
    });
}

return view.extend({
    load: function() {
        return Promise.all([
            uci.load('jidu_led'),
            fs.read('/tmp/jidu_led_ping1').catch(function() { return 'Waiting...'; }),
            fs.read('/tmp/jidu_led_ping2').catch(function() { return 'Waiting...'; })
        ]);
    },

    render: function(data) {
        var initPing1 = (data[1] || '').trim() || 'Waiting...';
        var initPing2 = (data[2] || '').trim() || 'Waiting...';
        var m, s, o;

        m = new form.Map('jidu_led', _('JIDU LED Control'),
            _('Customize router status light colors, real-time blink patterns, server latency checks, and night schedule. Conflicting color and mode combinations are grayed out automatically.'));

        s = m.section(form.NamedSection, 'settings', 'global', _('General Settings'));
        s.addremove = false;

        o = s.option(form.Flag, 'enabled', _('LED Controller'),
            _('Turn the status light controller on or off.'));
        o.rmempty = false;

        o = s.option(form.Flag, 'overheat_override', _('Overheat Alert at Night'),
            _('Still flash the Overheating warning even when Night Mode is turned on.'));
        o.rmempty = false;

        o = s.option(form.Value, 'overheat_temp', _('Overheat Limit (C)'),
            _('Trigger Overheating alert when temperature reaches this level.'));
        o.datatype = 'range(40,110)';
        o.default = '80';

        o = s.option(form.Value, 'ping_limit', _('Max Gaming Ping (ms)'),
            _('Trigger High Ping warning when latency exceeds this speed. Turning off both servers below automatically disables High Ping.'));
        o.datatype = 'range(20,500)';
        o.default = '95';

        o = s.option(form.Flag, 'ping_en1', _('Primary Server Check'),
            _('Enable or disable latency checks on Primary Server.'));
        o.rmempty = false;

        var srv1 = s.option(form.Value, 'ping_target1', _('Primary Server'),
            _('Primary IP address or domain name (enter 0 or leave blank to disable).'));
        srv1.datatype = 'or("0",host)';
        srv1.rmempty = true;
        srv1.depends('ping_en1', '1');
        srv1.renderWidget = function(section_id, option_index, cfgvalue) {
            var widget = form.Value.prototype.renderWidget.apply(this, arguments);
            var badge = E('span', {
                'id': 'jidu-ping-badge-1',
                'style': 'display:inline-block;padding:4px 10px;border-radius:4px;border:1px solid rgba(128,128,128,0.35);background:rgba(128,128,128,0.12);font-size:12px;font-weight:600;white-space:nowrap;'
            }, 'Last Ping: ' + initPing1);
            return E('div', {
                'style': 'display:inline-flex;align-items:center;flex-wrap:wrap;gap:8px;'
            }, [ widget, badge ]);
        };

        o = s.option(form.Flag, 'ping_en2', _('Backup Server Check'),
            _('Enable or disable latency checks on Backup Server.'));
        o.rmempty = false;

        var srv2 = s.option(form.Value, 'ping_target2', _('Backup Server'),
            _('Backup IP address or domain name (enter 0 or leave blank to disable).'));
        srv2.datatype = 'or("0",host)';
        srv2.rmempty = true;
        srv2.depends('ping_en2', '1');
        srv2.renderWidget = function(section_id, option_index, cfgvalue) {
            var widget = form.Value.prototype.renderWidget.apply(this, arguments);
            var badge = E('span', {
                'id': 'jidu-ping-badge-2',
                'style': 'display:inline-block;padding:4px 10px;border-radius:4px;border:1px solid rgba(128,128,128,0.35);background:rgba(128,128,128,0.12);font-size:12px;font-weight:600;white-space:nowrap;'
            }, 'Last Ping: ' + initPing2);
            return E('div', {
                'style': 'display:inline-flex;align-items:center;flex-wrap:wrap;gap:8px;'
            }, [ widget, badge ]);
        };

        s = m.section(form.TableSection, 'state', _('Status Lights'),
            _('Layer 1 states set your base connection color. Layer 2 alerts turn off Layer 1 briefly before and after each flash so alerts stay crisp and readable.'));
        s.anonymous = false;
        s.addremove = false;
        s.sortable = false;

        o = s.option(form.DummyValue, '_status', _('Status'));
        o.rawhtml = true;
        o.cfgvalue = function(section_id) {
            var info = STATE_META[section_id] || { title: section_id, hint: '' };
            return '<strong>' + info.title + '</strong><br><small style="opacity:0.75">' + info.hint + '</small>';
        };

        var colorOpt = s.option(form.ListValue, 'color', _('Color / State'));
        COLOR_KEYS.forEach(function(k) { colorOpt.value(k, _(COLOR_NAMES[k])); });
        colorOpt.renderWidget = function(section_id, option_index, cfgvalue) {
            var origK = this.keylist, origV = this.vallist;
            if (section_id === 'night') {
                this.keylist = NIGHT_STATE_KEYS;
                this.vallist = NIGHT_STATE_VALS;
            }
            var el = form.ListValue.prototype.renderWidget.apply(this, arguments);
            this.keylist = origK;
            this.vallist = origV;
            return el;
        };

        var modeOpt = s.option(form.ListValue, 'mode', _('Mode / Start'));
        MODE_KEYS.forEach(function(k) { modeOpt.value(k, _(MODE_NAMES[k])); });
        modeOpt.depends('color', 'on');
        ACTIVE_COLORS.forEach(function(c) {
            modeOpt.depends('color', c);
        });
        modeOpt.renderWidget = function(section_id, option_index, cfgvalue) {
            var origK = this.keylist, origV = this.vallist;
            if (section_id === 'night') {
                this.keylist = HOUR_KEYS;
                this.vallist = HOUR_VALS;
            }
            var el = form.ListValue.prototype.renderWidget.apply(this, arguments);
            this.keylist = origK;
            this.vallist = origV;
            return (section_id === 'night') ? wrapInlineLabel(_('Start:'), el) : el;
        };

        var onOpt = s.option(form.Value, 'on_ms', _('Flash / End'));
        onOpt.default = '800';
        onOpt.depends({ color: 'on' });
        ACTIVE_COLORS.forEach(function(c) {
            onOpt.depends({ color: c, mode: 'blink' });
        });
        onOpt.transformChoices = form.ListValue.prototype.transformChoices;
        onOpt.renderWidget = function(section_id, option_index, cfgvalue) {
            if (section_id === 'night') {
                this.keylist = HOUR_KEYS;
                this.vallist = HOUR_VALS;
                var elNight = form.ListValue.prototype.renderWidget.apply(this, arguments);
                delete this.keylist;
                delete this.vallist;
                return wrapInlineLabel(_('End:'), elNight);
            }
            var elBlink = form.Value.prototype.renderWidget.apply(this, arguments);
            return wrapInlineLabel(_('Flash:'), elBlink, 'ms');
        };
        onOpt.validate = function(section_id, value) {
            var n = Number(value);
            if (section_id === 'night')
                return (Number.isInteger(n) && n >= 0 && n <= 23) ? true : _('Select a valid hour');
            return (Number.isInteger(n) && n >= 50 && n <= 60000) ? true : _('Must be 50 to 60000 ms');
        };

        var offOpt = s.option(form.Value, 'off_ms', _('Pause'));
        offOpt.default = '800';
        ACTIVE_COLORS.forEach(function(c) {
            offOpt.depends({ color: c, mode: 'blink' });
        });
        offOpt.renderWidget = function(section_id, option_index, cfgvalue) {
            var elPause = form.Value.prototype.renderWidget.apply(this, arguments);
            return wrapInlineLabel(_('Pause:'), elPause, 'ms');
        };
        offOpt.validate = function(section_id, value) {
            var n = Number(value);
            return (Number.isInteger(n) && n >= 50 && n <= 60000) ? true : _('Must be 50 to 60000 ms');
        };

        return m.render().then(function(node) {
            syncConflicts(node);
            node.addEventListener('change', function() {
                setTimeout(function() { syncConflicts(node); }, 0);
            });

            poll.add(updatePingBadges, 3);

            var footer = E('div', {
                'class': 'alphabeastind-jidu-footer',
                'style': 'margin-top:16px;padding:10px 12px;border-top:1px solid rgba(128,128,128,0.25);font-size:12px;opacity:0.8;'
            }, [
                'JIDU LED Control by ',
                E('a', { 'href': REPO_URL, 'target': '_blank', 'rel': 'noopener' }, 'AlphaBeastInd'),
                ' | Inspired by ',
                E('a', { 'href': 'https://www.reddit.com/user/dapotatopapi/', 'target': '_blank', 'rel': 'noopener' }, 'u/dapotatopapi'),
                ' & ',
                E('a', { 'href': 'https://github.com/RandomDelta6/Jio-Router-LED-Configuration', 'target': '_blank', 'rel': 'noopener' }, 'RandomDelta6')
            ]);
            node.appendChild(footer);
            return node;
        });
    }
});
VIEW

    echo "[6/6] Enabling sysupgrade snapshot persistence and starting service..."
    touch /etc/sysupgrade.conf
    for path in \
        /usr/sbin/jidu-led \
        /etc/init.d/jidu-led \
        /etc/config/jidu_led \
        /www/luci-static/resources/view/system/jidu_led.js \
        /usr/share/luci/menu.d/luci-app-jidu-led.json \
        /usr/share/rpcd/acl.d/luci-app-jidu-led.json
    do
        grep -Fxq "$path" /etc/sysupgrade.conf || echo "$path" >> /etc/sysupgrade.conf
    done

    touch /etc/rc.local
    sed -i '/# BEGIN JIDU_LED/,/# END JIDU_LED/d' /etc/rc.local
    if grep -q '^exit 0' /etc/rc.local; then
        sed -i '/^exit 0/i \
# BEGIN JIDU_LED\
if [ -x /etc/init.d/jidu-led ] && ! /etc/init.d/jidu-led enabled 2>/dev/null; then\
    /etc/init.d/jidu-led enable\
    /etc/init.d/jidu-led start\
fi\
# END JIDU_LED' /etc/rc.local
    else
        cat << 'RCL' >> /etc/rc.local
# BEGIN JIDU_LED
if [ -x /etc/init.d/jidu-led ] && ! /etc/init.d/jidu-led enabled 2>/dev/null; then
    /etc/init.d/jidu-led enable
    /etc/init.d/jidu-led start
fi
# END JIDU_LED
RCL
    fi

    /etc/init.d/jidu-led enable
    /etc/init.d/jidu-led restart
    rm -rf /tmp/luci-indexcache /tmp/luci-modulecache
    /etc/init.d/rpcd restart 2>/dev/null || true

    echo "================================================================"
    echo "  Installation Complete!"
    echo "  Open LuCI -> System -> JIDU LED Control"
    echo "  GitHub: https://github.com/AlphaBeastInd/JIDU_LED_CONTROL"
    echo "================================================================"
}

print_banner
CHOICE=$(printf '%s' "$1" | tr 'A-Z' 'a-z')

if [ -z "$CHOICE" ]; then
    printf "Type 'install' to install/update or 'uninstall' to remove: "
    read -r CHOICE < /dev/tty
    CHOICE=$(printf '%s' "$CHOICE" | tr -d ' \r\n' | tr 'A-Z' 'a-z')
fi

case "$CHOICE" in
    install)
        do_install
        ;;
    uninstall)
        do_uninstall
        ;;
    *)
        echo "Invalid choice. Please run again and type 'install' or 'uninstall'."
        exit 1
        ;;
esac
EOF
sh /tmp/jidu-led.sh && rm -f /tmp/jidu-led.sh