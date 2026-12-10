#!/usr/bin/env bash
dir="${IRIS_SDDM_DIR:-/usr/share/sddm/themes/iris}"
[ -w "$dir" ] || exit 0

theme="${IRIS_THEME_DIR:-$HOME/.config/iris/theme}"
wallpaper="${IRIS_WALLPAPER:-$(ls -t "$theme/backgrounds/"* 2>/dev/null | head -1)}"

cp "$theme/sddm-theme.conf.user" "$dir/theme.conf.user"
rm -f "$dir"/background.*
if [ -n "$wallpaper" ]; then
    python3 -I -W ignore - "$wallpaper" "$dir/background.jpg" <<'PY'
import sys
from PIL import Image, ImageEnhance, ImageFilter
im = Image.open(sys.argv[1]).convert("RGB")
im.thumbnail((2560, 2560))
im = im.filter(ImageFilter.GaussianBlur(10))
im = ImageEnhance.Brightness(im).enhance(0.45)
im.save(sys.argv[2], "JPEG", quality=90)
PY
    echo "background=background.jpg" >> "$dir/theme.conf.user"
fi
chmod a+r "$dir"/*
exit 0
