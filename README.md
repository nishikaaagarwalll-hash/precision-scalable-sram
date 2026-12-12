# Precision-Scalable SRAM for Neural Network Accelerators

**90 nm CMOS · Cadence Virtuoso · SPICE · Verilog**

A reconfigurable SRAM for quantized neural network accelerators. One physical 128 × 64 array stores **8-, 4-, 2- or 1-bit weights**, selected by a 2-bit `MODE[1:0]` signal. Low-precision weights are packed densely, and each access returns as many weights as fit in one 8-bit segment. Compared with fixed 8-bit storage, the 1-bit mode stores **8× more weights per row** and spends **87.5 % less read energy per weight**.

The circuits were designed at transistor level in **Cadence Virtuoso** (90 nm) and characterized with DC and transient simulation. The precision-mode control logic is written in **Verilog** with a self-checking testbench. All simulation decks and scripts are included, so every number below can be reproduced.

Done as part of the B.Tech ECE VLSI course at **VIT Chennai** (2026).

---

## Team

| Name | Reg. No. |
|---|---|
| Poorvi Tarakesh | 24BEC1100 |
| Nishika Agarwal | 24BEC1214 |
| Aarnav S Nambiar | 24BEC1048 |
| Soumyodeep Mallick | 24BEC1101 |

**Guide:** Prof. Girija Shankar Sahoo, School of Electronics Engineering (SENSE), VIT Chennai

---

## Key results

90 nm CMOS, VDD = 1.0 V, 27 °C, 100 fF bitlines.

| Metric | Value |
|---|---|
| Read SNM (6T cell) | **200 mV** (156 mV at 125 °C, 239 mV at −40 °C) |
| Hold SNM | 326 mV |
| Read access time (WL → data out) | **309 ps** |
| Sense-amplifier resolution time | 59 ps, rail-to-rail output (0 V / 1 V) |
| Bitline differential at sense enable | 158 mV |
| Write time (WL → cell flips) | 16–33 ps |
| Row-decoder delay (worst case) | 170 ps, one-hot on all addresses |
| Read energy, one 8-bit segment access | 427 fJ (53 fJ/bit) |
| **Energy per weight, 1-bit mode** | **53 fJ (−87.5 % vs 8-bit)** |
| **Storage density, 1-bit mode** | **64 weights/row (8×)** |

---

## Motivation

Edge AI models are increasingly quantized to 8, 4, 2 or even 1 bit. Conventional SRAM uses a fixed word width, so a 2-bit weight stored in an 8-bit word wastes 75 % of that word. Reading it also costs as much energy as a full 8-bit word. This design matches storage and access to the precision of the data.

## Architecture

```
                 ┌──────── 64 columns = 8 segments × 8 columns ────────┐
 A[6:0] ─► Row ─► Global WL ─┬─ AND(SEG_EN0) ─► local WL ─► 8 × 6T cells  (segment 0)
         Decoder             ├─ AND(SEG_EN1) ─► local WL ─► 8 × 6T cells  (segment 1)
                             └─ ...                                         ...
 MODE[1:0], weight addr ─► Mode Control ─► SEG_EN[7:0]  (only one segment's bitlines discharge)
                                       └─► SA_EN[63:0]  (sense amps of the selected weights)

 Each column:  PREB ─► Precharge/Equaliser ─► BL/BLB ─► Latch Sense Amp ─► OUT/OUTB ─► DOUT latch
                                   Write Driver (WE, D) ─┘
```

**Read sequence:** `PREB` low (precharge both bitlines to VDD) → `WL` pulse (cell develops ~150 mV differential) → `SA_EN` (bitlines isolated, latch regenerates to full swing, data latched).

### Precision modes

| `MODE[1:0]` | Weight | Weights / row | Density | Weights per access (burst) | Read energy / weight |
|---|---|---|---|---|---|
| `00` | 8-bit | 8 | 1× | 1 | 427 fJ |
| `01` | 4-bit | 16 | 2× | 2 | 214 fJ (−50 %) |
| `10` | 2-bit | 32 | 4× | 4 | 107 fJ (−75 %) |
| `11` | 1-bit | 64 | 8× | 8 | **53 fJ (−87.5 %)** |

Energy per weight uses the simulated energy of the decoder, segment wordline, bitlines and sense amplifiers (`sim/results/summary.md`).

How it works:
1. **Divided wordline.** A row is split into eight 8-column segments. Only the addressed segment's local wordline fires, so the other 56 columns do not discharge their bitlines (measured: ≈1 fJ per idle column vs 24 fJ per active bitline pair).
2. **Mode-aware column addressing.** `MODE` reinterprets the weight address as 8 / 16 / 32 / 64 words per row.
3. **Grouped sense amplifiers.** In burst mode all 8 sense amps of the segment fire together and deliver 8 / width weights per access. In single mode only the sense amps of the addressed weight fire.

---

## Simulation results

### 6T cell stability: butterfly curves and SNM
![Butterfly](sim/results/snm_butterfly.png)
![SNM corners](sim/results/snm_corners.png)

Cell sizing: pull-up 120 nm, pull-down 400 nm, access 150 nm (cell ratio 2.67), L = 100 nm.

### Full read/write cycle: WRITE 1 → READ → WRITE 0 → READ
![Read/write cycle](sim/results/read_write_cycle.png)

### Read access (zoom)
![Read access](sim/results/read_access_zoom.png)

### Sense amplifier (100 mV input → rail-to-rail output)
![Sense amp](sim/results/senseamp.png)

### Precharge and equaliser
![Precharge](sim/results/precharge.png)

### Hierarchical row decoder (4:16 from two 2:4 predecoders)
![Decoder](sim/results/decoder.png)

### Precision modes: energy and density
![Precision modes](sim/results/precision_modes.png)

### Mode control logic (Verilog)
`rtl/mode_control.v` generates the segment (local wordline) enables and sense-amp enables for every mode.

![Mode control map](sim/results/mode_control_map.png)

The self-checking testbench covers every mode × every weight address × single/burst access:

```
MODE 00 | 8-bit weights |  8 weights/row | 1 of 8 segments active | single: 8 SA(s), burst: 8 SAs -> 1 weights/access | PASS
MODE 01 | 4-bit weights | 16 weights/row | 1 of 8 segments active | single: 4 SA(s), burst: 8 SAs -> 2 weights/access | PASS
MODE 10 | 2-bit weights | 32 weights/row | 1 of 8 segments active | single: 2 SA(s), burst: 8 SAs -> 4 weights/access | PASS
MODE 11 | 1-bit weights | 64 weights/row | 1 of 8 segments active | single: 1 SA(s), burst: 8 SAs -> 8 weights/access | PASS
ALL 241 CHECKS PASSED
```

---

## Cadence Virtuoso design

### 6T SRAM cell
| Schematic | Layout (DRC run completed) |
|---|---|
| ![6T schematic](images/01_6t_sram_cell/6t_cell_schematic.png) | ![6T layout](images/01_6t_sram_cell/6t_cell_layout_drc.jpg) |

### Precharge circuit and latch-based sense amplifier
| Precharge | Sense amplifier |
|---|---|
| ![Precharge](images/02_precharge/precharge_schematic.png) | ![SA](images/03_sense_amplifier/sense_amp_schematic.png) |

### Row decoder
| 2:4 decoder symbol | Predecoder schematic |
|---|---|
| ![2:4](images/04_row_decoder/decoder_2to4_symbol.png) | ![Predecoder](images/04_row_decoder/predecoder_schematic.jpg) |

### Top-level read path (hierarchical symbols)
![Top level](images/05_top_level_read_path/top_level_schematic.jpg)

### 8×1 SRAM array
| Schematic | Transient |
|---|---|
| ![Array](images/06_sram_array_8x1/sram_array_8x1_schematic.png) | ![Array sim](images/06_sram_array_8x1/sram_array_8x1_transient.png) |

### Mode control logic
![Mode ctrl](images/07_mode_control_logic/mode_control_schematic.png)

---

## Reproduce the results

```bash
# Ubuntu / WSL
sudo apt install ngspice iverilog python3-numpy python3-matplotlib
git clone https://github.com/nishikaagarwal/precision-scalable-sram.git
cd precision-scalable-sram
./sim/run_all.sh          # runs all testbenches, regenerates sim/results/*.png and summary.md
```

| Testbench | What it checks |
|---|---|
| `sim/netlists/snm.sp`, `snm_temp.sp` | Butterfly curves; hold/read SNM at −40/27/125 °C and 0.9/1.0/1.1 V |
| `sim/netlists/precharge.sp` | Bitline restore and equalisation on 100 fF bitlines |
| `sim/netlists/senseamp.sp` | Sense-amp regeneration from ±10 mV to ±100 mV inputs |
| `sim/netlists/decoder.sp` | 4:16 hierarchical decoder, all 16 addresses, delay and energy |
| `sim/netlists/read_write.sp` | Full column: write 1, read, write 0, read; timing and energy per block; idle-segment column |
| `rtl/tb_mode_control.v` | Precision-mode control, 241 self-checks |

`sim/results/summary.md` and `sim/results/metrics.json` hold every measured value.

---

## Repository structure

```
precision-scalable-sram/
├── README.md
├── LICENSE
├── sim/                              # SPICE testbenches, scripts and results
│   ├── run_all.sh
│   ├── models/ptm90.lib              # 90 nm BSIM4 device models
│   ├── netlists/                     # cells.sp (shared subcircuits) + testbenches
│   ├── scripts/                      # measurement + plotting scripts
│   └── results/                      # plots, summary.md, metrics.json
├── rtl/
│   ├── mode_control.v                # precision-mode control logic
│   └── tb_mode_control.v             # self-checking testbench
├── images/                           # Cadence Virtuoso schematics, waveforms, layout
└── docs/
    ├── report/                       # project report (PDF + DOCX)
    └── presentations/                # final review deck (PPTX + PDF)
```

## Tools
- **Cadence Virtuoso 6.1.8**: Schematic XL, ADE L, Layout Suite XL, Spectre APS, Assura DRC (gpdk090)
- **ngspice** with 90 nm BSIM4 (PTM) device models
- **Icarus Verilog 12**
- **Python 3** (NumPy, Matplotlib) for SNM extraction, measurements and plots

## References
1. S. Kumar, C. S. Vinitha, "Design and optimization of 6T SRAM cell at different technology nodes using CMOS for low power and high-speed neural network computation," *2025 Int. Conf. on Electronics, AI and Computing (EAIC)*, pp. 1–5, 2025. doi:10.1109/EAIC66483.2025.11101463 (base paper)
2. E. Seevinck, F. J. List, J. Lohstroh, "Static-noise margin analysis of MOS SRAM cells," *IEEE JSSC*, 22(5), 1987.
3. Y.-H. Chen, T. Krishna, J. Emer, V. Sze, "Eyeriss: An Energy-Efficient Reconfigurable Accelerator for Deep CNNs," *IEEE JSSC*, 52(1), 2017.
4. D. Bankman, L. Yang, B. Moons, M. Verhelst, B. Murmann, "An Always-On 3.8 µJ/86% CIFAR-10 Mixed-Signal Binary CNN Processor With All Memory on Chip in 28nm CMOS," *IEEE JSSC*, 54(1), 2019.
5. C. Zhu, S. Han, H. Mao, W. J. Dally, "Trained Ternary Quantization," arXiv:1612.01064, 2016.
6. Predictive Technology Model (PTM), Arizona State University, http://ptm.asu.edu/

## License
Netlists, RTL, scripts and documentation are released under the MIT License (see `LICENSE`). The PTM model file is from Arizona State University and keeps its own terms. The Cadence gpdk090 PDK is not included.
