#!/usr/bin/env bash
# SF Symbols — "adopt standard iconography". The glyphs live in the installed
# SF Pro font (Private Use plane 16); code points were resolved by rendering
# each symbol name with NSImage(systemSymbolName:) and matching it against the
# font. Use with icon.font="SF Pro:<weight>:<size>".

export ICON_APPLE=$'\U001008FA'        # apple.logo
export ICON_CALENDAR=$'\U00100249'     # calendar
export ICON_CALENDAR_FA=$'\U00100249'  # calendar (Persian date)
export ICON_CLOCK=$'\U0010042B'        # clock

# Battery — battery.Npercent; charging shows bolt.fill
export ICON_BATT_100=$'\U001006E8'
export ICON_BATT_75=$'\U00100EB8'
export ICON_BATT_50=$'\U00100EB6'
export ICON_BATT_25=$'\U001006E9'
export ICON_BATT_0=$'\U001006EA'
export ICON_BATT_CHARGING=$'\U001002E6'   # bolt.fill
export ICON_BATT_ALERT=$'\U001006EA'

# Connectivity
export ICON_WIFI=$'\U00100647'         # wifi
export ICON_WIFI_OFF=$'\U00100648'     # wifi.slash

# Input
export ICON_KEYBOARD=$'\U001001F3'     # keyboard

# Media
export ICON_VIDEO=$'\U0010034A'        # video.fill (meeting)
export ICON_MUSIC=$'\U0010046A'        # music.note

# System
export ICON_CPU=$'\U00100AE5'          # cpu
export ICON_RAM=$'\U00100AE6'          # memorychip

# Weather (plugins/weather.sh is not loaded; kept on the Nerd Font set)
export ICON_W_SUNNY=$'\U000F0599'; export ICON_W_NIGHT=$'\U000F0594'
export ICON_W_PARTLY=$'\U000F0595'; export ICON_W_CLOUDY=$'\U000F0590'
export ICON_W_RAINY=$'\U000F0597'; export ICON_W_POUR=$'\U000F0596'
export ICON_W_SNOW=$'\U000F0598'; export ICON_W_FOG=$'\U000F0591'
export ICON_W_STORM=$'\U000F0593'
export ICON_VOL_HIGH=$'\U000F057E'; export ICON_VOL_MID=$'\U000F0580'
export ICON_VOL_LOW=$'\U000F057F'; export ICON_VOL_MUTE=$'\U000F0581'
export ICON_BT=$'\U000F00AF'; export ICON_BT_OFF=$'\U000F00B2'
export ICON_PLAY=$'\U000F040A'; export ICON_PAUSE=$'\U000F03E4'
