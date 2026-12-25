#!/usr/bin/env bash
set -uo pipefail

call() { timeout 2 busctl --user call org.razer "$@" 2>/dev/null; }

for dir in /sys/bus/hid/drivers/razermouse/*/; do
    [ -r "$dir/dpi" ] || continue
    dpi="$(timeout 2 cat "$dir/dpi" 2>/dev/null)"
    [[ "${dpi%%:*}" =~ ^[1-9][0-9]*$ ]] || continue

    IFS=:. read -r _ vendor product _ <<< "$(basename "$dir")"
    ids="ai 2 $((16#$vendor)) $((16#$product))"
    for name in $(call /org/razer razer.devices getDevices | grep -oP '"\K[^"]+'); do
        object="/org/razer/device/$name"
        [ "$(call "$object" razer.device.misc getVidPid)" = "$ids" ] || continue

        if [ "${1:-}" = "set" ]; then
            [ "${dpi%%:*}" = "$2" ] || call "$object" razer.device.dpi setDPI qq "$2" "$2"
            [ "$(cat "$dir/poll_rate")" = "$3" ] || call "$object" razer.device.misc setPollRate q "$3"
            dpi="$(timeout 2 cat "$dir/dpi")"
        fi

        echo "name $(cat "$dir/device_type")"
        echo "dpi ${dpi%%:*}"
        echo "rate $(cat "$dir/poll_rate")"
        echo "max $(call "$object" razer.device.dpi maxDPI | cut -d' ' -f2)"
        echo "rates $(call "$object" razer.device.misc getSupportedPollRates | cut -d' ' -f3-)"
        [ ! -r "$dir/charge_level" ] || echo "charge $(cat "$dir/charge_level")"
        [ ! -r "$dir/charge_status" ] || echo "charging $(cat "$dir/charge_status")"
        exit 0
    done
done
exit 1
