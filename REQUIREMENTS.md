# Requirements

## Hardware

| Item | Notes |
|---|---|
| USB logic analyzer | 24 MHz 8-channel "Saleae Logic" compatible (Cypress FX2, USB ID `0925:3881`). Any sigrok-supported analyzer works; adjust the driver in `live-console.sh`. |
| 2 jumper wires | Dupont / grabber clips: GND and one channel |
| Multimeter | To find the TX pad and check its idle voltage |
| The set-top box | With its UART pads (TX, RX, G) reachable |

Not required, but used while investigating: a PL2303 and an FT232RL USB-serial
adapter. Neither can read this box directly because its TX is inverted (see
README).

## Software

Tested on Ubuntu with:

| Package | Version tested | Purpose |
|---|---|---|
| `sigrok-cli` | 0.7.2 | Capture + protocol decoding from the command line |
| `libsigrok4` | 0.5.2 | (dependency) hardware drivers |
| `libsigrokdecode4` | 0.5.3 | (dependency) UART decoder |
| `sigrok-firmware-fx2lafw` | 0.1.7 | Firmware sigrok uploads to FX2-based analyzers |

Install with the script (Debian/Ubuntu). It skips packages that are already
installed, reloads the udev rules, and checks that the analyzer is detected:

```bash
./install.sh             # sigrok-cli + fx2lafw firmware
./install.sh --gui       # also PulseView, a graphical waveform viewer
./install.sh --dry-run   # show what it would do, change nothing
```

Or by hand:

```bash
sudo apt install sigrok-cli sigrok-firmware-fx2lafw
```

## Permissions

Your user needs access to the analyzer's USB device. On a desktop session the
logged-in user normally gets it automatically (udev `uaccess`). If
`sigrok-cli --scan` only lists the `demo` device, check:

```bash
lsusb | grep -iE '0925|1d50'
getfacl /dev/bus/usb/<bus>/<device>
```

The libsigrok package ships udev rules for supported analyzers; replug the
analyzer after installing it.
