"""Plot the column-enable map produced by rtl/tb_mode_control.v."""
import csv, numpy as np, matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
from matplotlib.patches import Rectangle
from common import RES, style

style()
rows = list(csv.DictReader(open(RES / "mode_control_trace.csv")))
fig, ax = plt.subplots(figsize=(12, 4.6))
labels = []
for r_i, r in enumerate(rows):
    seg = int(r["seg_en"], 16).bit_length() - 1
    sa = int(r["sa_en"], 16)
    y = len(rows) - 1 - r_i
    ax.add_patch(Rectangle((seg * 8, y - 0.45), 8, 0.9, color="#bfdbfe"))      # active segment (local WL on)
    for c in range(64):
        if (sa >> c) & 1:
            ax.add_patch(Rectangle((c + 0.1, y - 0.35), 0.8, 0.7, color="#16a34a"))
    labels.append(f"MODE {int(r['mode']):02b} | {r['width']}-bit | addr {r['addr']:>2} | "
                  f"{'burst ' if r['burst'] == '1' else 'single'} → {r['n_weights']} weight(s)")
for s in range(9):
    ax.axvline(s * 8, color="#6b7280", lw=0.8)
ax.set_xlim(0, 64); ax.set_ylim(-0.6, len(rows) - 0.4)
ax.set_yticks(range(len(rows))); ax.set_yticklabels(labels[::-1], family="monospace", fontsize=8.5)
ax.set_xticks([s * 8 + 4 for s in range(8)]); ax.set_xticklabels([f"segment {s}\n(col {s*8}-{s*8+7})" for s in range(8)], fontsize=8)
ax.grid(False)
ax.add_patch(Rectangle((0, -5), 0, 0, color="#bfdbfe", label="active segment (local wordline on)"))
ax.add_patch(Rectangle((0, -5), 0, 0, color="#16a34a", label="sense amplifier enabled"))
ax.legend(loc="upper center", bbox_to_anchor=(0.5, -0.18), ncol=2, fontsize=9, frameon=False)
ax.set_title("Mode control logic - segment and sense-amp enables for each precision mode (Verilog simulation)")
fig.tight_layout(); fig.savefig(RES / "mode_control_map.png", dpi=150)
