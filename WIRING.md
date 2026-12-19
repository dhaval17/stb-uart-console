# Wiring

Only two wires are needed to read the console:

![Wiring from the set-top box to the logic analyzer](docs/images/wiring-box-to-analyzer.png)

```
  Set-top box UART pads             USB logic analyzer
  ─────────────────────             ──────────────────
        G   ───────────────────────────  GND
        TX  ───────────────────────────  CH1 (sigrok: D0)
        RX      (not connected)
        VCC     (never connect)
```

| Box pad | Analyzer pin | Note |
|---|---|---|
| **G** | **GND** | Common ground. Connect first |
| **TX** | **CH1** (sigrok **D0**) | The box's output; idles ~0 V (inverted) |
| RX | — | Leave open for read-only use |
| VCC / 3.3 V | — | Do **not** connect; both sides have their own power |

Channel labels vary: most of these clone analyzers print `CH1`…`CH8` on the
case, while sigrok numbers the same pins `D0`…`D7`. Use the first channel; if
yours is labelled `CH0`, that is the same pin. To use another channel, pass
it to the script, e.g. `./live-console.sh -c D3`.

## Procedure

1. Unplug the analyzer from USB and power the box **off**.
2. Plug the analyzer into the PC directly (not through a hub) and check it is
   detected: `sigrok-cli --scan` should list `fx2lafw - Saleae Logic`.
3. Connect **GND → G** first, then **CH1 (D0) → TX**.
4. Run `./live-console.sh`.
5. Power the box **on**. Boot messages appear within a second.

Wiring with the box off avoids a ground-potential jump when the clip touches,
which once made the analyzer drop off USB.

## Finding / checking the TX pad

With the box on and nothing connected, multimeter black probe on G, red on
the candidate pad:

| Reading | Meaning |
|---|---|
| ~0.05 V idle, flickers ~0.7–0.8 V during boot | Inverted TTL TX (this box) — use the analyzer |
| ~3.3 V idle, dips during boot | Normal TTL TX — any 3.3 V USB-serial adapter works |
| Negative (−3 to −12 V) | RS-232 levels — needs a MAX3232; do not connect to 3.3 V inputs |
| Steady 0 V or steady 3.3 V, never changes | Probably not TX (could be RX or GND/VCC) |

## Using a plain USB-serial adapter instead

Only possible with an inverter between box TX and adapter RX, for example one
NPN transistor:

```
Box TX ──[10kΩ]──► Base     NPN (2N3904 / BC547 / 2N2222)
                   Emitter ──► GND (box G + adapter GND)
                   Collector ──► adapter RXD
adapter 3.3V ──[10kΩ]──► adapter RXD   (pull-up)
```

Then `screen /dev/ttyUSB0 115200`.
