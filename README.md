# stb-uart-console

Reading the debug serial console of a DVB-C cable set-top box from Linux.
The box's UART **TX line is inverted** (it idles low), so an ordinary USB-serial
adapter shows garbage. A cheap USB logic analyzer plus sigrok decodes it cleanly.

- [REQUIREMENTS.md](REQUIREMENTS.md) — hardware and software you need
- [WIRING.md](WIRING.md) — how to connect the wires
- [install.sh](install.sh) — install the required packages
- [live-console.sh](live-console.sh) — start the live console

## Quick start

```bash
# 1. install the software (see REQUIREMENTS.md)
./install.sh            # add --gui for PulseView, --dry-run to preview

# 2. wire the analyzer to the box (see WIRING.md), box powered OFF

# 3. start the live console, then power the box on
./live-console.sh
```

Stop the console with any key or Ctrl-C.

## Console settings

| Setting | Value |
|---|---|
| Baud rate | 115200 |
| Framing | 8N1 |
| Signal polarity | **Inverted** (idle low, ~0 V) |
| Logic level | ~3.3 V peak |

## What I learnt

### 1. The idle voltage tells you the polarity

A normal TTL UART idles **high** (~3.3 V). With a multimeter on box TX vs G:

- During boot it read ~0.7–0.8 V (an average of the fast pulses).
- After boot it idled at **0.05 V**, i.e. idle low = inverted signal.

No negative voltage, so it is not RS-232 and is safe for 3.3 V inputs.

### 2. Symptoms of an inverted UART on a normal adapter

With a PL2303 (3.3 V TTL) adapter, every baud rate from 38400–460800 received
bytes but only 30–48 % were printable. The data still had obvious structure
(repeated lines, runs of one character such as `=====` turning into `aaaaa`).
Simulating "115200 baud, inverted" reproduced those exact bytes. Decoding
inverted UART after the adapter has framed it is lossy, so it cannot be fixed
in software afterwards.

### 3. Adapters that cannot invert

- **PL2303HX**: no inversion option.
- **FT232RL (red clone board)**: the FT232R supports an EEPROM "invert RXD"
  bit, but this board's chip silently ignored every EEPROM write (my own
  writer and `ftdi_eeprom` both reported success; read-back after replug
  showed the original). It is very likely a clone chip.

### 4. What worked: logic analyzer + sigrok

A 24 MHz 8-channel "Saleae Logic" compatible analyzer (USB ID `0925:3881`,
`fx2lafw` driver) sampling at 1 MHz, decoded by sigrok's UART decoder with
`invert_rx=yes`. Measured bit width ~8.4 µs confirmed 115200 baud.

sigrok gotchas found along the way:

- Triggered captures (`--triggers D0=r`) and long `--time` captures stopped
  early ("Device only sent N samples"). `--continuous` streaming works.
- `--continuous` stops on "any key", which includes EOF on stdin. When running
  in the background, give it a stdin that stays open (e.g. `sleep N | sigrok-cli …`).
- Attaching GND made the analyzer re-enumerate a few times once; replugging
  with probes disconnected, then wiring with the box **off**, was reliable.

### 5. What the box is (from the boot log)

| Item | Value |
|---|---|
| OS | eCos RTOS, LZMA-compressed image |
| SoC | MStar (`MDrv_*` / `MApi_*` SDK naming) |
| CPU clock | 552 MHz |
| RAM | 64 MB |
| Flash | 8 MB SPI NOR, 128 × 64 KB sectors |
| Video | 720×576 @ 50 Hz (PAL SD), HDMI + analog |
| Tuner | DVB-C, 6875 kSym/s |
| Notes | `Auth OK` secure-boot check; TSP firmware dated 2012-09-11 |

## Possible next steps

- Connect box **RX** (it probably also expects inverted levels) to test whether
  the console is interactive.
- Capture from the exact moment of power-on to see any bootloader output
  before `LZMA Decompression...`.
