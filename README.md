# 12 V to 5 V / 2 A Synchronous Buck Converter

A DC-DC step-down converter taken from hand calculations through a Simulink switching model to a fabrication-ready 4-layer PCB. Built around the TI LMR33630A (400 kHz synchronous buck).

![3D render of the Rev B board](docs/images/board_3d.png)

> **Status:** design and simulation complete; KiCad ERC and DRC pass with 0 errors and 0 warnings. The board has **not been built or measured yet**, so all figures below are simulated or calculated.

## Results

12 V input, 5 V output. Reproduce with `buck_analysis_revB`.

| | Simulated |
|---|---|
| Efficiency at 2 A | 93.3 % (typical RDS(on)), 91.5 % (maximum RDS(on)) |
| Output ripple at 2 A | 4.7 mV p-p |
| Inductor current at 2 A | 0.89 A p-p ripple, 2.44 A peak |
| 1 A to 2 A load step | 60 mV dip, back within 1 % after 13 us |

![Simulated start-up, load step and ripple](results/results_revB.png)

## Design highlights

- **Protected input:** fuse, P-MOSFET reverse-polarity protection, TVS diode and undervoltage lockout (on at 8.1 V).
- **Compact layout:** 68 x 35 mm, 4 layers, with a solid ground plane under the power stage and the high-frequency input capacitor at the regulator pins.
- **Built to be tested:** loop-injection resistor with test points for Bode measurements, plus SW, VIN and 5 V test points.
- **Manufacturing files included:** Gerbers, BOM and component positions.

Calculations, loss budget, layout decisions and bring-up plan: [hardware/README.md](hardware/README.md)

![Schematic](docs/images/schematic.png)

![Top copper layer](docs/images/layout_top.png)

## From Rev A to Rev B

The first design used an LM2596. A loss calculation showed about 2.3 W lost at full load, mainly in the regulator's switch, the rectifier diode and the series input diode, so I redesigned the board around those losses.

| | Rev A | Rev B |
|---|---|---|
| Regulator | LM2596, 150 kHz, non-synchronous | LMR33630A, 400 kHz, synchronous |
| Total loss at 2 A (calculated) | approx. 2.3 W | 0.7-0.9 W |
| Efficiency at 2 A (calculated) | approx. 81 % | 92-93 % |
| Board | 80 x 46 mm, 2 layers | 68 x 35 mm, 4 layers |

Rev A is kept in [archive/rev_a](archive/rev_a).

## Simulation model

Peak-current-mode control with slope compensation, a synchronous power stage with component parasitics, and the input network.

![Simulink control loop](results/model_revB_top_level.png)

Known limits:

- The LMR33630A's internal compensation is not published. The model uses a representative compensator, so the load-step result shows feasibility rather than exact device behaviour.
- Conduction losses are simulated; switching, gate-drive, core and dead-time losses are estimates.
- Capacitance after DC bias is assumed (60 uF output, 12 uF input), and light-load frequency foldback is not modelled.

## Running it

Requires MATLAB (developed in R2026b) with Simulink, Simscape, Simscape Electrical and Control System Toolbox.

1. Open `BuckConverter_12V_5V.prj` in MATLAB.
2. Run `buck_analysis_revB` to simulate and regenerate the files in `results/`.
3. Change component values in `scripts/buck_params_revB.m`.

The PCB opens in KiCad 9: `hardware/BuckConverter_RevB.kicad_pro`.

## Repository structure

```
hardware/        KiCad project, schematic PDF, fabrication files
models/          Simulink model
scripts/         Parameters, analysis and model-building scripts
results/         Simulation results and model screenshots
docs/images/     Images used in this README
archive/rev_a/   First design (LM2596), kept for comparison
```
