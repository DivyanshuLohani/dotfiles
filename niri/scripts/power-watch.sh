#!/usr/bin/env bash
# Apply once per power transition so manual changes still work.
set -u
state="${XDG_RUNTIME_DIR:?}/niri-power"
mkdir -p "$state" || exit 1
exec 9>"$state/lock"
flock -n 9 || exit 0

lights() {
    local device="$1" limit="$2" current max saved="$state/$1"
    if [[ $ac == 0 ]]; then
        current=$(brightnessctl -d "$device" get) || return
        max=$(brightnessctl -d "$device" max) || return
        if (( current * 100 > max * limit )); then
            [[ -s $saved ]] || echo "$current" > "$saved"
            brightnessctl -q -d "$device" set "$limit%"
        fi
    elif [[ -s $saved ]]; then
        brightnessctl -q -d "$device" set "$(<"$saved")" && rm -f "$saved"
    fi
}
last=''
while [[ -S ${NIRI_SOCKET:?} ]]; do
    if read -r ac < /sys/class/power_supply/AC0/online &&
       [[ $ac =~ ^[01]$ && $ac != "$last" ]]; then
        if [[ $ac == 0 ]]; then
            profile=power-saver
            mode=1920x1200@60.000
        else
            profile=performance
            mode=1920x1200@144.002
        fi
        lights intel_backlight 30
        lights asus::kbd_backlight 0
        # Allow the ASUS power service to finish its own transition.
        sleep 1
        [[ $(</sys/class/power_supply/AC0/online) == "$ac" ]] || continue
        powerprofilesctl set "$profile" || echo "Could not set $profile" >&2
        niri msg output eDP-1 mode "$mode" && last=$ac
    fi
    sleep 4
done
