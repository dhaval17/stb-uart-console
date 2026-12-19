#!/usr/bin/env bash
# Live serial console for a UART captured with a sigrok logic analyzer.
# Defaults match the set-top box documented here: 115200 8N1, inverted TX on channel D0.
# Stop with any key or Ctrl-C.
set -euo pipefail

BAUD=115200
CHANNEL=D0
SAMPLERATE=1m
DRIVER=fx2lafw
INVERT=yes
LOGFILE=""

usage() {
  cat <<EOF
Usage: $(basename "$0") [options]

  -b BAUD     baud rate                     (default: $BAUD)
  -c CHANNEL  analyzer channel with box TX  (default: $CHANNEL)
  -r RATE     sample rate, >= 8x baud       (default: $SAMPLERATE)
  -d DRIVER   sigrok driver                 (default: $DRIVER)
  -n          signal is NOT inverted (normal idle-high UART)
  -l FILE     also append the console text to FILE
  -h          show this help

Example: $(basename "$0") -l logs/boot-\$(date +%F-%H%M).log
EOF
}

while getopts ":b:c:r:d:nl:h" opt; do
  case "$opt" in
    b) BAUD=$OPTARG ;;
    c) CHANNEL=$OPTARG ;;
    r) SAMPLERATE=$OPTARG ;;
    d) DRIVER=$OPTARG ;;
    n) INVERT=no ;;
    l) LOGFILE=$OPTARG ;;
    h) usage; exit 0 ;;
    :) echo "Option -$OPTARG needs a value." >&2; usage >&2; exit 2 ;;
    *) echo "Unknown option -$OPTARG" >&2; usage >&2; exit 2 ;;
  esac
done

die() { echo "error: $*" >&2; exit 1; }

command -v sigrok-cli >/dev/null || die "sigrok-cli not found. Install: sudo apt install sigrok-cli sigrok-firmware-fx2lafw"

if [[ $DRIVER == fx2lafw ]] && ! compgen -G "/usr/share/sigrok-firmware/fx2lafw-*.fw" >/dev/null \
   && ! compgen -G "$HOME/.local/share/sigrok-firmware/fx2lafw-*.fw" >/dev/null; then
  die "fx2lafw firmware not found. Install: sudo apt install sigrok-firmware-fx2lafw"
fi

if pgrep -x sigrok-cli >/dev/null || pgrep -x pulseview >/dev/null; then
  die "the analyzer is already in use by another sigrok-cli or PulseView; stop that first."
fi

if ! sigrok-cli -d "$DRIVER" --scan 2>/dev/null | grep -q "^$DRIVER"; then
  die "no '$DRIVER' analyzer found. Check the USB cable, or whether another program is using it."
fi

echo "Live console: $BAUD baud, channel $CHANNEL, inverted=$INVERT, ${SAMPLERATE}Sa/s via $DRIVER" >&2
[[ -n $LOGFILE ]] && echo "Logging to: $LOGFILE" >&2
echo "Press any key (or Ctrl-C) to stop." >&2
echo "----------------------------------------------------------------" >&2

cmd=(sigrok-cli -d "$DRIVER" --config "samplerate=$SAMPLERATE" --channels "$CHANNEL" --continuous
     -P "uart:rx=$CHANNEL:baudrate=$BAUD:invert_rx=$INVERT" -B uart=rx)

if [[ -n $LOGFILE ]]; then
  mkdir -p "$(dirname "$LOGFILE")"
  # stdbuf keeps output flowing line by line through the pipe instead of in large blocks
  stdbuf -o0 "${cmd[@]}" | tee -a "$LOGFILE"
else
  exec "${cmd[@]}"
fi
