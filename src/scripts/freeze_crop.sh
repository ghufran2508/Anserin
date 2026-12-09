#!/usr/bin/env bash
# Crop a still taken when a capture mode opened, so the saved photo (or the text / QR code read from it) is
# the frame that was on screen at that moment instead of the live screen seconds later, when a video or a
# scrolling page has already moved on.
#
# The still is the whole monitor in real pixels (e.g. 1920x1080 while the overlay works in 1600x900 logical
# pixels), so the logical rectangle is scaled to the image's size before cropping.
#
# crop_freeze <still.png> <"x,y WxH" logical, monitor-relative> <"WxH" logical monitor size> <out.png>
# Returns 1 when there is no usable still, so callers fall back to a fresh grab.
crop_freeze() {
    local src="$1" geom="$2" screen="$3" out="$4"
    local pos size gx gy gw gh sw sh fw fh rect im
    [ -f "$src" ] || return 1
    [ -n "$geom" ] && [ -n "$screen" ] || return 1
    command -v identify >/dev/null 2>&1 || return 1

    pos="${geom%% *}"; size="${geom##* }"
    gx="${pos%%,*}"; gy="${pos#*,}"
    gw="${size%%x*}"; gh="${size#*x}"
    sw="${screen%%x*}"; sh="${screen#*x}"
    [[ "$sw" =~ ^[0-9]+$ && "$sh" =~ ^[0-9]+$ ]] || return 1
    [ "$sw" -gt 0 ] && [ "$sh" -gt 0 ] || return 1
    fw=""; fh=""
    read -r fw fh <<< "$(identify -format '%w %h' "$src" 2>/dev/null)"
    [[ "$fw" =~ ^[0-9]+$ && "$fh" =~ ^[0-9]+$ ]] || return 1
    [ "$fw" -gt 0 ] && [ "$fh" -gt 0 ] || return 1

    rect="$(awk -v gx="$gx" -v gy="$gy" -v gw="$gw" -v gh="$gh" \
                 -v sw="$sw" -v sh="$sh" -v fw="$fw" -v fh="$fh" 'BEGIN {
        sx = fw / sw; sy = fh / sh
        x = int(gx * sx + 0.5); y = int(gy * sy + 0.5)
        w = int(gw * sx + 0.5); h = int(gh * sy + 0.5)
        if (x < 0) x = 0
        if (y < 0) y = 0
        if (x + w > fw) w = fw - x
        if (y + h > fh) h = fh - y
        if (w < 1 || h < 1) exit 1
        printf "%dx%d+%d+%d\n", w, h, x, y
    }')" || return 1
    [ -n "$rect" ] || return 1

    if command -v magick >/dev/null 2>&1; then im="magick"
    elif command -v convert >/dev/null 2>&1; then im="convert"
    else return 1; fi
    "$im" "$src" -crop "$rect" +repage "$out" 2>/dev/null || return 1
    [ -s "$out" ]
}
