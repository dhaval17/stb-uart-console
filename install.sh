#!/usr/bin/env bash
# Install everything live-console.sh needs on Debian/Ubuntu.
# Usage: ./install.sh [--gui] [--dry-run]
set -euo pipefail

PACKAGES=(sigrok-cli sigrok-firmware-fx2lafw)
DRY_RUN=no

for arg in "$@"; do
  case "$arg" in
    --gui)     PACKAGES+=(pulseview) ;;
    --dry-run) DRY_RUN=yes ;;
    -h|--help)
      cat <<EOF
Usage: $(basename "$0") [--gui] [--dry-run]

Installs: ${PACKAGES[*]}

  --gui      also install PulseView (graphical waveform viewer)
  --dry-run  show what would be done, change nothing
EOF
      exit 0 ;;
    *) echo "Unknown option: $arg (try --help)" >&2; exit 2 ;;
  esac
done

die() { echo "error: $*" >&2; exit 1; }
run() {
  echo "+ $*"
  [[ $DRY_RUN == yes ]] || "$@"
}

command -v apt-get >/dev/null || die "this script supports Debian/Ubuntu (apt) only. Install ${PACKAGES[*]} with your package manager."

SUDO=()
if [[ $EUID -ne 0 ]]; then
  command -v sudo >/dev/null || die "run as root or install sudo."
  SUDO=(sudo)
fi

missing=()
for p in "${PACKAGES[@]}"; do
  if dpkg-query -W -f='${Status}' "$p" 2>/dev/null | grep -q "install ok installed"; then
    echo "already installed: $p"
  else
    missing+=("$p")
  fi
done

if ((${#missing[@]})); then
  echo "installing: ${missing[*]}"
  run "${SUDO[@]}" apt-get update
  run "${SUDO[@]}" apt-get install -y "${missing[@]}"
  # Apply the analyzer udev rules shipped with libsigrok without a reboot
  run "${SUDO[@]}" udevadm control --reload-rules
  run "${SUDO[@]}" udevadm trigger --subsystem-match=usb
else
  echo "nothing to install."
fi

[[ $DRY_RUN == yes ]] && { echo "(dry run: nothing changed)"; exit 0; }

echo
echo "== check =="
sigrok-cli --version | head -1
if compgen -G "/usr/share/sigrok-firmware/fx2lafw-*.fw" >/dev/null; then
  echo "fx2lafw firmware: OK"
else
  die "fx2lafw firmware missing from /usr/share/sigrok-firmware"
fi
if sigrok-cli -d fx2lafw --scan 2>/dev/null | grep -q '^fx2lafw'; then
  echo "logic analyzer: detected"
else
  echo "logic analyzer: not detected (plug it in, or replug it so the udev rules apply)"
fi
echo
echo "Done. Next: see WIRING.md, then run ./live-console.sh"
