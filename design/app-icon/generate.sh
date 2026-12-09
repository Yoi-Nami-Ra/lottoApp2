#!/bin/sh
# Renders the iOS AppIcon variants and the macOS sizes from icon.svg.tmpl (needs rsvg-convert + ImageMagick).
# Usage: design/app-icon/generate.sh   (run from the repo root)
# macOS (LTA-44): the default artwork is clipped to Apple's 824 px rounded square on a transparent
# 1024 canvas with a soft shadow (AppIcon-mac-1024.png, the master), then downsampled to the mac-*.png sizes.
set -e
D=design/app-icon
OUT=lottoApp2/Assets.xcassets/AppIcon.appiconset
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT
render() { # name gray(0|1) KEY=value... — fills @KEY@ in the template
  name=$1 gray=$2; shift 2
  expr=""
  for kv in "$@"; do expr="$expr;s/@${kv%%=*}@/${kv#*=}/g"; done
  sed -e "${expr#;}" $D/icon.svg.tmpl > "$TMP/$name.svg"
  if grep -q '@[A-Z0-9]*@' "$TMP/$name.svg"; then
    echo "$name: unfilled placeholders: $(grep -o '@[A-Z0-9]*@' "$TMP/$name.svg" | sort -u | tr '\n' ' ')" >&2; exit 1
  fi
  rsvg-convert -w 1024 -h 1024 "$TMP/$name.svg" -o "$TMP/$name.png"
  EXTRA=""; [ "$gray" = 1 ] && EXTRA="-colorspace Gray"
  magick "$TMP/$name.png" -background black -alpha remove -alpha off $EXTRA -depth 8 PNG24:$OUT/$name.png
}
render AppIcon 0 BG0="#2A1658" BG1="#1E3D6C" BG2="#0F8479" \
  BALL0="#FFFDF6" BALL1="#FCEBD7" BALL2="#E2BB93" RING="#D6B591" NUM="#6A4A35" \
  GLASS="#CFE6F7" GLASSOP0=0.42 GLASSOP1=0.26 GHOSTOP=0.3 LINKOP=0.35 EDGE="#DCEBF8" EDGEOP=0.55 \
  AMBER0="#D69538" AMBEROP=0.65 AMBER1="#F4B143" \
  BADGE0="#FFF4DA" BADGE1="#FFC362" GLOW="#FFB43C" GLOWOP=0.75 SHADOWOP=0.6
render AppIcon-Dark 0 BG0="#17171A" BG1="#18191C" BG2="#1F2325" \
  BALL0="#E9E0D3" BALL1="#CDB59C" BALL2="#94734F" RING="#9C846D" NUM="#3E2E24" \
  GLASS="#9FB9C8" GLASSOP0=0.34 GLASSOP1=0.22 GHOSTOP=0.22 LINKOP=0.3 EDGE="#B4C8D4" EDGEOP=0.45 \
  AMBER0="#B06F1F" AMBEROP=0.7 AMBER1="#E99B2B" \
  BADGE0="#FFE9C2" BADGE1="#F6A73A" GLOW="#F59E2B" GLOWOP=0.7 SHADOWOP=0.6
render AppIcon-Tinted 1 BG0="#000000" BG1="#030303" BG2="#0A0A0A" \
  BALL0="#FFFFFF" BALL1="#E4E4E4" BALL2="#9A9A9A" RING="#8C8C8C" NUM="#3A3A3A" \
  GLASS="#BEBEBE" GLASSOP0=0.42 GLASSOP1=0.3 GHOSTOP=0.28 LINKOP=0.35 EDGE="#CFCFCF" EDGEOP=0.5 \
  AMBER0="#9C9C9C" AMBEROP=0.55 AMBER1="#C4C4C4" \
  BADGE0="#FFFFFF" BADGE1="#D2D2D2" GLOW="#FFFFFF" GLOWOP=0.6 SHADOWOP=0.6
render_mac() { # clips the default render ($TMP/AppIcon.png) into the macOS icon shape, then writes the mac-*.png sizes
  M=$D/AppIcon-mac-1024.png
  magick "$TMP/AppIcon.png" -alpha set -resize 824x824 \
    \( -size 824x824 xc:none -fill white -draw "roundrectangle 0,0 823,823 185,185" \) \
    -compose DstIn -composite "$TMP/mac-body.png"
  magick -size 1024x1024 xc:none -fill "rgba(0,0,0,0.4)" -draw "roundrectangle 100,112 923,935 185,185" \
    -channel RGBA -blur 0x14 +channel \
    "$TMP/mac-body.png" -geometry +100+100 -compose Over -composite \
    -define png:exclude-chunks=date,time PNG32:$M
  for s in 16 32 128 256 512; do
    magick $M -filter Lanczos -resize ${s}x${s} -define png:exclude-chunks=date,time PNG32:$OUT/mac-$s.png
    magick $M -filter Lanczos -resize $((s * 2))x$((s * 2)) -define png:exclude-chunks=date,time PNG32:$OUT/mac-$s@2x.png
  done
}
render_mac
