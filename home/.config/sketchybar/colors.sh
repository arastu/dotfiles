#!/usr/bin/env bash
# Liquid Glass palette (0xAARRGGBB), picked per appearance.
#
# Apple's "regular" glass blurs the backdrop and adjusts its luminosity so text
# stays legible; it has a light and a dark variant and the system swaps them.
# We do the same from AppleInterfaceStyle (plugins/appearance.sh reloads the
# bar when it changes). Semantic tints come from Catppuccin Latte (light) and
# Macchiato (dark) and are used for state only, never decoration.
# "Reduce transparency" (Accessibility) makes every glass fill opaque.

export APPEARANCE="$(defaults read -g AppleInterfaceStyle 2>/dev/null || echo Light)"
REDUCE="$(defaults read com.apple.universalaccess reduceTransparency 2>/dev/null || echo 0)"

export TRANSPARENT=0x00000000
export BAR_COLOR=0x01000000           # invisible, but alpha>0 so the bar blur is applied (see sketchybarrc)
export WHITE=0xffffffff
export BLACK=0xff1b1f33

if [ "$APPEARANCE" = "Dark" ]; then
  # ── dark glass: smoked, lit from above ──
  export GLASS=0x4d1c1c22               # fill: ink at 30 % over the blur (Dock-like, see-through)
  export GLASS_RIM=0x40ffffff           # 1 px specular rim: white at 25 %
  export GLASS_HI=0x4dffffff            # raised lozenge (selection / hover): white 30 %
  export GLASS_HI_RIM=0x59ffffff        # its rim: white 35 %
  export GLASS_SHADOW=0x80000000
  export GLASS_TINT=0x5932304a          # lavender-tinted glass (prominent action)
  export POPUP_BG=0xe61c1c22

  export TEXT=0xf2f2f2f7                # label
  export TEXT2=0xb3f2f2f7               # secondaryLabel
  export TEXT3=0x80f2f2f7               # tertiaryLabel

  export MAUVE=0xffc6a0f6;  export BLUE=0xff8aadf4;  export LAVENDER=0xffb7bdf8
  export SAPPHIRE=0xff7dc4e4; export SKY=0xff91d7e3; export TEAL=0xff8bd5ca
  export GREEN=0xffa6da95;  export YELLOW=0xffeed49f; export PEACH=0xfff5a97f
  export MAROON=0xffee99a0; export RED=0xffed8796;   export PINK=0xfff5bde6
  export FLAMINGO=0xfff0c6c6
else
  # ── light glass: frosted white ──
  export GLASS=0x33ffffff               # fill: white at 20 % over the blur (Dock-like, see-through)
  export GLASS_RIM=0x8cffffff           # rim: white at 55 %
  export GLASS_HI=0x99ffffff            # raised lozenge: white 60 %
  export GLASS_HI_RIM=0xe6ffffff
  export GLASS_SHADOW=0x33000000
  export GLASS_TINT=0x4de3dcff
  export POPUP_BG=0xe6f2f2f7

  export TEXT=0xf01b1d2b
  export TEXT2=0xb31b1d2b
  export TEXT3=0x801b1d2b

  export MAUVE=0xff8839ef;  export BLUE=0xff1e66f5;  export LAVENDER=0xff7287fd
  export SAPPHIRE=0xff209fb5; export SKY=0xff04a5e5; export TEAL=0xff179299
  export GREEN=0xff40a02b;  export YELLOW=0xffdf8e1d; export PEACH=0xfffe640b
  export MAROON=0xffe64553; export RED=0xffd20f39;   export PINK=0xffea76cb
  export FLAMINGO=0xffdd7878
fi

if [ "$REDUCE" = "1" ]; then
  export GLASS="0xff${GLASS:4}" GLASS_TINT="0xff${GLASS_TINT:4}" POPUP_BG="0xff${POPUP_BG:4}"
fi

export ACCENT=$MAUVE
export SELECTED=$TEXT
