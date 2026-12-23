#!/usr/bin/env bash
# ==============================================================================
# NOOVO NH11D-1112 USB-C Hub Diagnostic & Stability Monitor
# ==============================================================================
# Tracks physical link stability, USB enumeration speeds, Ethernet status,
# connected block devices, and display outputs in real time.
# ==============================================================================

# Target Vendor & Product IDs found in the NOOVO NH11D-1112
GENESYS_21_ID="05e3:0610"
GENESYS_31_ID="05e3:0626"
REALTEK_ETH_ID="0bda:8153"
TERMINUS_HUB_ID="1a40:0101"

# ANSI Color Codes
GREEN="\033[1;32m"
RED="\033[1;31m"
YELLOW="\033[1;33m"
CYAN="\033[1;36m"
BOLD="\033[1m"
RESET="\033[0m"

clear
echo -e "${CYAN}${BOLD}======================================================${RESET}"
echo -e "${CYAN}${BOLD}   NOOVO NH11D-1112 Real-Time Diagnostic Monitor     ${RESET}"
echo -e "${CYAN}${BOLD}======================================================${RESET}"
echo -e "Press ${BOLD}Ctrl+C${RESET} to stop.\n"

prev_state="DISCONNECTED"
flap_count=0
connected_since=""

while true; do
    timestamp=$(date "+%H:%M:%S")

    # 1. Check for presence of hub chips
    has_genesys21=$(lsusb -d "$GENESYS_21_ID" 2>/dev/null)
    has_genesys31=$(lsusb -d "$GENESYS_31_ID" 2>/dev/null)
    has_realtek=$(lsusb -d "$REALTEK_ETH_ID" 2>/dev/null)
    has_terminus=$(lsusb -d "$TERMINUS_HUB_ID" 2>/dev/null)

    if [[ -n "$has_genesys21" || -n "$has_genesys31" || -n "$has_realtek" ]]; then
        curr_state="CONNECTED"
    else
        curr_state="DISCONNECTED"
    fi

    # 2. Detect State Transitions (Flapping)
    if [[ "$curr_state" != "$prev_state" ]]; then
        if [[ "$curr_state" == "CONNECTED" ]]; then
            connected_since=$(date "+%H:%M:%S")
            echo -e "\a[${timestamp}] ${GREEN}${BOLD}>>> HUB CONNECTED! <<<${RESET}"
        else
            ((flap_count++))
            echo -e "\a[${timestamp}] ${RED}${BOLD}>>> HUB DISCONNECTED! <<<${RESET} (Flap count: ${flap_count})"
        fi
        prev_state="$curr_state"
    fi

    # 3. Print Detailed Status if Connected
    if [[ "$curr_state" == "CONNECTED" ]]; then
        # Check Ethernet Interface
        eth_iface=$(ip -o link show 2>/dev/null | grep -E "enp[0-9]+s|enx" | awk -F': ' '{print $2}' | grep -v "wlp" | head -n 1)
        eth_status="Not Found"
        if [[ -n "$eth_iface" ]]; then
            carrier=$(cat "/sys/class/net/$eth_iface/carrier" 2>/dev/null || echo "0")
            operstate=$(cat "/sys/class/net/$eth_iface/operstate" 2>/dev/null || echo "unknown")
            if [[ "$carrier" == "1" ]]; then
                eth_status="${GREEN}LINK ACTIVE ($operstate)${RESET}"
            else
                eth_status="${YELLOW}NO CABLE ($operstate)${RESET}"
            fi
        fi

        # Check External Monitors (DRM)
        ext_monitors=$(grep -H "^connected" /sys/class/drm/card*-DP-*/status /sys/class/drm/card*-HDMI-*/status 2>/dev/null | awk -F'/' '{print $5}' | tr '\n' ' ')
        [[ -z "$ext_monitors" ]] && ext_monitors="None"

        # Check Attached Block Devices (USB flash drives / SD cards)
        removable_disks=$(lsblk -o NAME,SIZE,RM,MODEL -n 2>/dev/null | awk '$3=="1" && $1!~/nvme/ {print $1 " (" $2 ", " $4 ")"}' | tr '\n' ' ')
        [[ -z "$removable_disks" ]] && removable_disks="None"

        echo -ne "\r\033[K[${timestamp}] State: ${GREEN}ONLINE${RESET} (since ${connected_since}) | Realtek: $([[ -n "$has_realtek" ]] && echo -e "${GREEN}YES${RESET}" || echo -e "${RED}NO${RESET}") | USB3: $([[ -n "$has_genesys31" ]] && echo -e "${GREEN}5G/10G${RESET}" || echo -e "${YELLOW}2.0 (480M)${RESET}") | Eth: ${eth_status} | Displays: ${CYAN}${ext_monitors}${RESET} | Storage: ${CYAN}${removable_disks}${RESET}"
    else
        echo -ne "\r\033[K[${timestamp}] State: ${RED}OFFLINE${RESET} | Flaps: ${YELLOW}${flap_count}${RESET} | Waiting for physical contact..."
    fi

    sleep 1
done
