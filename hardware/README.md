# 12 V to 5 V / 2 A Synchronous Buck Converter (Rev B)

4-layer, 68 x 35 mm power-supply board designed in KiCad around the TI LMR33630A (400 kHz synchronous buck).

> Status: design complete, KiCad 9 ERC and DRC pass with 0 errors and 0 warnings. **Not yet built or measured.** All performance figures below are calculated.

## Specification

| Parameter | Value |
|---|---|
| Input | 9-15 V DC (12 V nominal) |
| Output | 5.02 V, 2 A continuous |
| Switching frequency | 400 kHz |
| Efficiency at 12 V, 2 A | 92-93 % (calculated) |
| Protection | Fuse, reverse polarity (P-MOSFET), TVS, UVLO, current limit, thermal shutdown |
| Interface | EN, PG (power-good) on a 2.54 mm header |

## Why Rev B

Rev A used the LM2596, a non-synchronous 150 kHz regulator. Rev B targets its main loss sources.

| | Rev A | Rev B |
|---|---|---|
| Regulator | LM2596S-5.0 | LMR33630A |
| Rectifier | Schottky diode | Integrated MOSFET |
| Reverse-polarity protection | Series Schottky, approx. 450 mW | P-MOSFET, approx. 35 mW |
| Total loss at 2 A (calculated) | approx. 2.3 W | 0.7-0.9 W |
| Efficiency at 2 A (calculated) | approx. 81 % | 92-93 % |
| Inductor | 33 uH, 12.5 x 12.5 mm | 8.2 uH, 6.4 x 6.6 mm |
| Board | 80 x 46 mm, 2 layers | 68 x 35 mm, 4 layers |

## Key calculations

- Output voltage: `1.0 V x (1 + 100k / 24.9k) = 5.02 V`
- UVLO: on at `1.231 V x (1 + 100k / 18k) = 8.1 V`, off at approx. 7.4 V
- Duty cycle at 2 A: 0.435
- Inductor ripple: 0.89 A p-p; peak current 2.45 A (inductor Isat = 8.4 A)
- Output ripple: approx. 6 mV p-p, assuming 60 uF effective capacitance after DC bias
- Input capacitor RMS current: approx. 1.0 A

### Loss budget (12 V in, 5 V / 2 A out)

| Source | Typical RDS(on) | Maximum RDS(on) |
|---|---|---|
| High-side FET conduction | 168 mW | 289 mW |
| Low-side FET conduction | 152 mW | 251 mW |
| Inductor DCR | 98 mW | 98 mW |
| Switching (15 ns total transition, estimate) | 72 mW | 72 mW |
| Gate drive and control (estimate) | 60 mW | 60 mW |
| Inductor core (estimate) | 50 mW | 50 mW |
| Reverse-polarity MOSFET | 35 mW | 36 mW |
| Fuse and ferrite bead | 31 mW | 32 mW |
| LED, dividers, dead time | 30 mW | 30 mW |
| **Total** | **0.69 W (93.5 %)** | **0.92 W (91.6 %)** |

U1 dissipates about 0.5-0.7 W. With the datasheet RthJA of 42.9 C/W (JEDEC board, not this layout) that is a 20-30 C junction rise.

## Layout decisions

- **Hot loop:** the 220 nF capacitor (C5) sits directly at the VIN/PGND pins, followed by two 10 uF capacitors.
- **Inner layer 1** is an uninterrupted ground plane directly under the power stage.
- **Inner layer 2** is ground with a 5 V pour; the bottom layer is a ground and heat-spreading plane.
- **SW copper** is limited to the IC, bootstrap capacitor and inductor pad.
- **Feedback divider** is next to the FB pin; the sense line runs from the output capacitors, away from the SW node.
- **Thermal vias** under U1 connect without thermal relief to all ground layers.

## Test features

- TP5/TP6 across R6 (49.9 ohm): signal injection for a loop-gain (Bode) measurement
- TP2 (SW) and paired VIN/GND and 5V/GND test points

## Bring-up plan

1. Check for shorts between VIN, 5V, SW and GND.
2. Apply 12 V with the supply current-limited to 100 mA, no load. Confirm 5.0 V and the PGOOD LED.
3. Sweep the input to confirm the UVLO on and off thresholds.
4. Load in steps to 2 A while watching U1 temperature.
5. Record efficiency from 0.1 to 2 A, output ripple, SW waveform, 1 A to 2 A load step, and loop gain.
6. Replace the calculated values in this file with measured ones.

## Simulation

`../models/buck_converter_revB.slx` models this board: 400 kHz synchronous power stage, input network, peak-current-mode control and slope compensation. Run `buck_analysis_revB` to reproduce the results.

| Simulated at 12 V in | Result |
|---|---|
| Output voltage | 5.016 V |
| Output ripple at 2 A | 4.7 mV p-p |
| Inductor ripple / peak at 2 A | 0.89 A p-p / 2.44 A |
| Efficiency at 2 A | 93.3 % (typical RDS(on)), 91.5 % (maximum) |
| 1 A to 2 A load step | 4.956 V minimum, within 1 % after 13 us |

Limits of the model:

- Conduction losses are simulated; switching, gate-drive, core and dead-time losses are added as estimates.
- The LMR33630 internal compensation is not published. The model uses a representative compensator (40 kHz crossover, 62 degrees phase margin), so transient and loop results show feasibility, not device behaviour. The board provides loop-injection points to measure the real response.
- Capacitances after DC bias (60 uF output, 12 uF input) are assumptions.
- Light-load frequency foldback is not modelled.

## Suggested stack-up

1.6 mm FR-4, 4 layers, 1 oz outer copper (2 oz lowers temperature further), ENIG finish.
