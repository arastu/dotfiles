#!/usr/bin/env bash
# Persian (Jalali / Shamsi) date in Persian script — Gregorian->Jalali conversion, no deps.
# Output e.g. "۲۹ مهر"; the pcal item renders it with Vazirmatn.
source "$CONFIG_DIR/colors.sh"
source "$CONFIG_DIR/helpers/hover.sh"
source "$CONFIG_DIR/icons.sh"

read -r gy gm gd <<< "$(date '+%Y %m %d')"

read -r jy jm jd <<< "$(awk -v gy="$((10#$gy))" -v gm="$((10#$gm))" -v gd="$((10#$gd))" 'BEGIN{
  split("0 31 59 90 120 151 181 212 243 273 304 334", gdm, " ");
  if (gy > 1600) { jy = 979; gy -= 1600 } else { jy = 0; gy -= 621 }
  gy2 = (gm > 2) ? gy + 1 : gy;
  days = 365*gy + int((gy2+3)/4) - int((gy2+99)/100) + int((gy2+399)/400) \
         - 80 + gd + gdm[gm];
  jy += 33 * int(days/12053); days %= 12053;
  jy += 4 * int(days/1461); days %= 1461;
  if (days > 365) { jy += int((days-1)/365); days = (days-1)%365 }
  if (days < 186) { jm = 1 + int(days/31);      jd = 1 + (days%31) }
  else            { jm = 7 + int((days-186)/30); jd = 1 + ((days-186)%30) }
  print jy, jm, jd
}')"

months=(_ فروردین اردیبهشت خرداد تیر مرداد شهریور \
        مهر آبان آذر دی بهمن اسفند)

# ASCII digits -> Persian (Eastern Arabic-Indic) digits.
# (array, not substring, so it works in the C locale sketchybar launches scripts with)
FA_DIGITS=(۰ ۱ ۲ ۳ ۴ ۵ ۶ ۷ ۸ ۹)
fa() { local s="$1" i; for i in 0 1 2 3 4 5 6 7 8 9; do s="${s//$i/${FA_DIGITS[$i]}}"; done; printf '%s' "$s"; }

sketchybar --set pcal label="$(fa "$jd") ${months[$jm]}"
