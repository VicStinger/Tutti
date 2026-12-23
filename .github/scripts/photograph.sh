#!/usr/bin/env bash
# Photographs the app's screens in the booted simulator ($UDID) into ./shots.
#
#   photograph.sh [JOB] [TOTAL]
#
# The shots are dealt out one by one between TOTAL jobs that run side by side. This job takes
# every TOTAL-th one, starting from number JOB (counting from 0). DRY_RUN=1 only prints the
# names of the shots this job would take, without needing a simulator.
set -euo pipefail

job=${1:-0}
total=${2:-1}
# How long, in seconds, this job goes on taking pictures before it gives up on the rest.
limit=${SHOT_LIMIT:-2400}
dry=${DRY_RUN:-}

mkdir -p shots
log="shots/log-$job.txt"
started=$(date +%s)
index=0
serial=0
stuck=0
container=""

if [ -z "$dry" ]; then
  # One launch. After that each screen is asked for by writing a line into the app's
  # Documents folder, which the demo build reads: NUMBER SCREEN THEME [COLORS].
  xcrun simctl launch "$UDID" com.vicstinger.tutti -demo watch
  # The first launch on a fresh simulator is slow.
  sleep 25
  container=$(xcrun simctl get_app_container "$UDID" com.vicstinger.tutti data)
  mkdir -p "$container/Documents"
  rm -f "$container/Documents/demo.txt" "$container/Documents/ack.txt"
fi

# show NAME SCREEN THEME [COLORS]  asks the running app for a screen, waits until the app says
# it is there, and photographs it. How long each took is kept with the pictures.
show() {
  local name="$1" screen="$2" theme="$3" colors="${4:-}"
  index=$((index + 1))
  if [ $(( (index - 1) % total )) -ne "$job" ]; then return 0; fi
  if [ -n "$dry" ]; then echo "$name"; return 0; fi
  if [ $(( $(date +%s) - started )) -gt "$limit" ] || [ "$stuck" -ge 3 ]; then
    echo "$name skipped" | tee -a "$log"
    return 0
  fi
  serial=$((serial + 1))
  echo "$serial $screen $theme $colors" > "$container/Documents/demo.txt"
  local waited=0
  while [ "$(cat "$container/Documents/ack.txt" 2>/dev/null || true)" != "$serial" ] && [ "$waited" -lt 150 ]; do
    sleep 1
    waited=$((waited + 1))
  done
  if [ "$waited" -ge 150 ]; then stuck=$((stuck + 1)); else stuck=0; fi
  sleep 2
  if xcrun simctl io "$UDID" screenshot "shots/$name.png"; then
    # Printed pages are kept at full size, so that their small print can be read.
    case $name in *pdf*) ;; *) sips --resampleWidth 590 "shots/$name.png" > /dev/null ;; esac
  else
    echo "the screenshot of $name failed" | tee -a "$log"
  fi
  echo "$(( $(date +%s) - started ))s in, waited ${waited}s for the app: $name" | tee -a "$log"
}

seasonal="valentine stpatrick easter july4 halloween thanksgiving hanukkah christmas newyear winter spring summer autumn"

# The pictures the README shows come first, so that a slow runner only ever loses the extras.
show hall-intune intune hall
show hall-flat flat hall
show hall-drone drone hall
show hall-metronome metronome hall
for theme in $seasonal; do
  show "$theme-metronome" metronome "$theme"
done
show christmas-intune intune christmas
show halloween-drone drone halloween
show spring-intune intune spring
# The picker, with its Band and Seasonal sections.
show hall-picker picker hall
show hall-picker-holidays pickerholidays hall
show hall-picker-seasons pickerseasons hall
# The icons at the very bottom of the picker, with one ticked.
show hall-picker-icons pickericons hall
show hanukkah-picker-icons pickericons hanukkah
show school-picker picker school 6E1423,FFC629
# The widgets, drawn by the widget views themselves.
show hall-widgets widgets hall
show sheet-widgets widgets sheet
show summer-widgets widgets summer
for theme in sheet stadium chalk pit; do
  show "$theme-metronome" metronome "$theme"
done
show school-maroon-metronome metronome school 6E1423,FFC629
# The speed builder, running and as a sheet.
show hall-speed speed hall
show hall-speedsheet speedsheet hall

# Compose: the shelf, then the editor in each way of putting notes in, and with the music playing.
show hall-compose-shelf composeshelf hall
show hall-compose composetype hall
show hall-compose-staff composestaff hall
show hall-compose-edit composeedit hall
show hall-compose-play composeplay hall
show hall-compose-triplet composetriplet hall
show hall-compose-marks composemarks hall
show hall-compose-dynamics composedynamics hall
show hall-compose-spans composespans hall
# Printing: the share sheet, then the pages themselves.
show hall-compose-share composeshare hall
show compose-pdf-score composepdf hall
show compose-pdf-part composepdfpart hall
show compose-pdf-long composepdflong hall
# The pitch report, filled in and before anything has been played.
for theme in hall sheet stadium chalk pit christmas halloween; do
  show "$theme-report" tunerreport "$theme"
done
show hall-report-empty tunerreportempty hall
# The page in every theme.
for theme in sheet stadium chalk pit school $seasonal; do
  show "$theme-compose" composetype "$theme"
done
show school-maroon-compose composetype school 6E1423,FFC629
# A picked note is drawn in the accent colour on a wash, so each theme gets one.
for theme in sheet stadium chalk pit school $seasonal; do
  show "$theme-compose-edit" composeedit "$theme"
done
# The playhead has its own colour.
for theme in sheet stadium chalk school christmas halloween newyear thanksgiving; do
  show "$theme-compose-play" composeplay "$theme"
done

# The marks pages on a light theme and two seasonal ones.
for theme in sheet christmas halloween; do
  show "$theme-compose-spans" composespans "$theme"
  show "$theme-compose-marks" composemarks "$theme"
done

# Then the rest, to look over.
for theme in $seasonal; do
  case $theme in christmas|spring) ;; *) show "$theme-intune" intune "$theme" ;; esac
  case $theme in halloween) ;; *) show "$theme-drone" drone "$theme" ;; esac
done
for theme in valentine stpatrick easter july4 halloween thanksgiving hanukkah christmas newyear winter spring autumn school; do
  show "$theme-widgets" widgets "$theme"
done
show christmas-picker-holidays pickerholidays christmas
show hanukkah-picker-late pickerlate hanukkah
show newyear-picker-icons pickericons newyear
show spring-picker-seasons pickerseasons spring
# The band themes, to see that nothing changed for them.
for theme in sheet stadium chalk pit school; do
  show "$theme-intune" intune "$theme"
done
show school-metronome metronome school
show school-maroon-intune intune school 6E1423,FFC629
show sheet-speed speed sheet
# The credits at the bottom of Settings.
show winter-credits credits winter
show hall-credits credits hall
# The shelf in a few more themes.
for theme in chalk stadium christmas halloween; do
  show "$theme-compose-shelf" composeshelf "$theme"
done
show chalk-compose-staff composestaff chalk
# The links the widgets send, opened the way the app opens them.
show link-metronome linkmetronome hall
show link-drone linkdrone hall
