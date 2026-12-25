# Rev A (superseded)

First version of the converter: LM2596S-5.0, 150 kHz, non-synchronous, 2-layer 80 x 46 mm board. Replaced by Rev B because of its losses; see the [main README](../../README.md).

| Folder | Contents |
|---|---|
| `hardware/` | KiCad project, schematic PDF, BOM and Gerbers |
| `models/`, `scripts/` | Simulink model and scripts |
| `results/` | Simulation results |

The simulation models an ideal-switch buck with a PID voltage loop, not the LM2596's internal switch. Its 92 % efficiency at 2 A is therefore not the board's expected efficiency, which was calculated at about 81 %.

To run it from the repository root in MATLAB:

```matlab
addpath('archive/rev_a/scripts','archive/rev_a/models')
buck_analysis
```
