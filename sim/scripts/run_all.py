"""
Run every ngspice testbench, extract the measurements, draw the plots and
compute the precision-mode energy / density model.

    cd sim && python3 scripts/run_all.py

Outputs go to sim/results/ (plots, metrics.json, summary.md).
"""
import json, re, subprocess
from pathlib import Path
import numpy as np, matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
from common import RES, load, load_multi, style
import snm as snm_mod

NET = Path(__file__).resolve().parent.parent / "netlists"
RES.mkdir(exist_ok=True)
BLUE, RED, GREEN, PURPLE, ORANGE, GRAY = "#2563eb", "#dc2626", "#16a34a", "#9333ea", "#ea580c", "#6b7280"


def spice(netlist):
    """Run ngspice in batch mode and return {measure_name: value}."""
    out = subprocess.run(["ngspice", "-b", netlist], cwd=NET, capture_output=True, text=True).stdout
    meas = {}
    for line in out.splitlines():
        m = re.match(r"^\s*([a-z_0-9]+)\s*=\s*([-+0-9.eE]+)", line)
        if m:
            meas[m.group(1)] = float(m.group(2))
    return meas


def fmt(v, unit):
    scale = {"ps": 1e12, "ns": 1e9, "fJ": 1e15, "mV": 1e3, "V": 1}[unit]
    return f"{v * scale:.1f} {unit}" if unit != "V" else f"{v:.3f} V"


style()
M = {}

# ---------------------------------------------------------------- 1. SNM
spice("snm.sp")
spice("snm_temp.sp")
snm_nom = snm_mod.run()
corners = {}
for tag, f in [("-40 °C", "vtc_read_T-40.dat"), ("27 °C", "vtc_read_T27.dat"), ("125 °C", "vtc_read_T125.dat"),
               ("0.9 V", "vtc_read_V0.9.dat"), ("1.1 V", "vtc_read_V1.1.dat")]:
    x, y = load(f)
    corners[tag] = snm_mod.snm(x, y)[0]
M["snm_hold"], M["snm_read"], M["snm_read_corners"] = snm_nom["hold"], snm_nom["read"], corners

fig, ax = plt.subplots(figsize=(6.5, 3.6))
labels = list(corners)
vals = [corners[k] * 1000 for k in labels]
bars = ax.bar(labels, vals, color=[BLUE, BLUE, BLUE, PURPLE, PURPLE])
for b, v in zip(bars, vals):
    ax.text(b.get_x() + b.get_width() / 2, v + 4, f"{v:.0f}", ha="center", fontsize=9)
ax.set_ylabel("Read SNM [mV]")
ax.set_title("Read SNM across temperature (VDD = 1 V) and supply (27 °C)")
ax.set_ylim(0, max(vals) * 1.2)
fig.tight_layout(); fig.savefig(RES / "snm_corners.png", dpi=150); plt.close(fig)

# ---------------------------------------------------------------- 2. precharge
M.update({k: v for k, v in spice("precharge.sp").items() if k.startswith("t_")})
d = load_multi("precharge.dat")
t = d["time"] * 1e9
fig, ax = plt.subplots(figsize=(7, 3.4))
ax.plot(t, d["v(preb)"], color=GRAY, lw=1.5, ls="--", label="PREB (active low)")
ax.plot(t, d["v(bl)"], color=BLUE, lw=2, label="BL (starts at 0 V)")
ax.plot(t, d["v(blb)"], color=RED, lw=2, label="BLB (starts at 1 V)")
ax.set_xlabel("time [ns]"); ax.set_ylabel("V"); ax.legend(loc="center right", fontsize=8)
ax.set_title(f"Precharge + equaliser, 100 fF bitlines: BL at 95 % VDD in {M['t_pc_95']*1e12:.0f} ps")
fig.tight_layout(); fig.savefig(RES / "precharge.png", dpi=150); plt.close(fig)

# ---------------------------------------------------------------- 3. sense amplifier
sa = spice("senseamp.sp")
M["t_sa_standalone"] = sa["t_sa"]
d = load_multi("senseamp_100mV.dat")
t = d["time"] * 1e9
fig, axs = plt.subplots(2, 1, figsize=(7, 4.8), sharex=True)
axs[0].plot(t, d["v(sae)"], color=GRAY, ls="--", label="SA_EN")
axs[0].plot(t, d["v(xsa.s)"], color=BLUE, lw=2, label="latch node S (BL side)")
axs[0].plot(t, d["v(xsa.sb)"], color=RED, lw=2, label="latch node SB (BLB side)")
axs[0].set_ylabel("V"); axs[0].legend(fontsize=8, loc="center right")
axs[0].set_title("Sense amplifier resolving a 100 mV bitline differential")
axs[1].plot(t, d["v(out)"], color=GREEN, lw=2, label="OUT")
axs[1].plot(t, d["v(outb)"], color=PURPLE, lw=2, label="OUTB")
axs[1].set_ylabel("V"); axs[1].set_xlabel("time [ns]"); axs[1].legend(fontsize=8, loc="center right")
fig.tight_layout(); fig.savefig(RES / "senseamp.png", dpi=150); plt.close(fig)

# ---------------------------------------------------------------- 4. decoder
dec = spice("decoder.sp")
M.update(dec)
d = load_multi("decoder.dat")
t = d["time"]
wls = np.array([d[f"v(wl{i})"] for i in range(16)])
onehot_ok, swing_min = True, 1.0
for k in range(16):                       # sample the middle of every 4 ns address slot
    idx = np.argmin(abs(t - (4e-9 * k + 3e-9)))
    hi = np.where(wls[:, idx] > 0.5)[0]
    onehot_ok &= (len(hi) == 1 and hi[0] == k)
    swing_min = min(swing_min, wls[k, idx])
M["decoder_onehot_all_16"] = bool(onehot_ok)
M["decoder_min_high_level"] = float(swing_min)
fig, ax = plt.subplots(figsize=(8, 5.2))
for i in range(16):
    ax.plot(t * 1e9, wls[i] * 0.8 + i, lw=1.4, color=plt.cm.viridis(i / 15))
ax.set_yticks(range(16)); ax.set_yticklabels([f"WL{i}" for i in range(16)])
ax.set_xlabel("time [ns]  (address counts 0 → 15, 4 ns per address)")
ax.set_title("Hierarchical 4:16 row decoder (2 × 2:4 predecoders) - one-hot, full-swing wordlines")
ax.grid(axis="y", alpha=0.15)
fig.tight_layout(); fig.savefig(RES / "decoder.png", dpi=150); plt.close(fig)

# ---------------------------------------------------------------- 5. read / write column
rw = spice("read_write.sp")
M.update(rw)
d = load_multi("read_write.dat")
t = d["time"] * 1e9
fig, axs = plt.subplots(4, 1, figsize=(11.5, 8), sharex=True)
axs[0].plot(t, d["v(preb)"], color=GRAY, label="PREB")
axs[0].plot(t, d["v(lwl1)"] + 0.0, color=ORANGE, label="WL")
axs[0].plot(t, d["v(we)"], color=GREEN, ls="--", label="WE")
axs[0].plot(t, d["v(sae)"], color=PURPLE, ls=":", lw=2, label="SA_EN")
axs[0].set_ylabel("control")
axs[1].plot(t, d["v(bl)"], color=BLUE, label="BL"); axs[1].plot(t, d["v(blb)"], color=RED, label="BLB")
axs[1].set_ylabel("bitlines [V]")
axs[2].plot(t, d["v(q)"], color=BLUE, label="Q"); axs[2].plot(t, d["v(qb)"], color=RED, label="QB")
axs[2].set_ylabel("cell [V]")
axs[3].plot(t, d["v(out)"], color=GREEN, label="OUT")
axs[3].plot(t, d["v(outb)"], color=PURPLE, label="OUTB")
axs[3].plot(t, d["v(dout)"], color="black", lw=2, ls="--", label="DOUT (latched)")
axs[3].set_ylabel("outputs [V]"); axs[3].set_xlabel("time [ns]")
for ax in axs:
    for x0 in (0, 20, 40, 60):
        ax.axvline(x0, color="k", lw=0.5, alpha=0.3)
    ax.legend(fontsize=8, loc="center left", bbox_to_anchor=(1.01, 0.5))
for x0, lab in [(0, "WRITE 1"), (20, "READ → 1"), (40, "WRITE 0"), (60, "READ → 0")]:
    axs[0].text(x0 + 10, 1.15, lab, ha="center", fontsize=9, fontweight="bold")
axs[0].set_ylim(-0.1, 1.3)
fig.suptitle("SRAM column: precharge + 6T cell + write driver + sense amplifier (90 nm, VDD = 1 V, 100 fF bitlines)")
fig.tight_layout(); fig.savefig(RES / "read_write_cycle.png", dpi=150); plt.close(fig)

# zoom on read access
fig, ax = plt.subplots(figsize=(8, 3.6))
m = (t > 24.8) & (t < 26.5)
ax.plot(t[m], d["v(lwl1)"][m], color=ORANGE, label="WL")
ax.plot(t[m], d["v(sae)"][m], color=PURPLE, ls=":", lw=2, label="SA_EN")
ax.plot(t[m], d["v(bl)"][m], color=BLUE, lw=2, label="BL")
ax.plot(t[m], d["v(blb)"][m], color=RED, lw=2, label="BLB")
ax.plot(t[m], d["v(out)"][m], color=GREEN, lw=2, label="OUT")
dv = rw["bl_at_sae1"] - rw["blb_at_sae1"]
ax.set_title(f"Read access: ΔV = {dv*1000:.0f} mV at SA_EN, WL → OUT = {rw['t_wl_out1']*1e12:.0f} ps")
ax.set_xlabel("time [ns]"); ax.set_ylabel("V"); ax.legend(fontsize=8, loc="center left", bbox_to_anchor=(1.01, 0.5))
fig.tight_layout(); fig.savefig(RES / "read_access_zoom.png", dpi=150); plt.close(fig)

# ---------------------------------------------------------------- 6. precision-mode energy model
E_row = abs(dec["e_dec"]) / 15                         # decoder + global WL per access
E_lwl = abs(rw["e_lwl_read"])                          # segment (local) WL driver
E_bl = abs(rw["e_pc_read"]) + abs(rw["e_cell_read"])   # one bitline pair restored after read
E_sa = abs(rw["e_sa_read"])                            # one sense amplifier + output latch
E_idle = abs(rw["e_unsel_pc"]) + abs(rw["e_unsel_cell"]) + abs(rw["e_unsel_lwl"])  # column in an idle segment
E_seg = E_row + E_lwl + 8 * E_bl + 8 * E_sa + 56 * E_idle   # one 8-column segment access
E_conv = E_row + 64 * E_bl + 8 * E_sa                       # conventional row (no divided wordline)
model = []
for mode, w in [("00", 8), ("01", 4), ("10", 2), ("11", 1)]:
    per_access_single = E_row + E_lwl + 8 * E_bl + w * E_sa + 56 * E_idle
    model.append(dict(mode=mode, width=w, weights_per_row=64 // w, density=8 // w,
                      weights_per_burst=8 // w,
                      e_weight_burst=E_seg / (8 // w), e_weight_single=per_access_single,
                      saving_burst=1 - (E_seg / (8 // w)) / E_seg,
                      saving_single=1 - per_access_single / E_seg))
M["energy_components_fJ"] = {k: v * 1e15 for k, v in dict(E_row=E_row, E_lwl=E_lwl, E_bl=E_bl, E_sa=E_sa,
                                                         E_idle=E_idle, E_seg=E_seg, E_conv=E_conv).items()}
M["precision_model"] = model

fig, axs = plt.subplots(1, 2, figsize=(10, 3.8))
ws = [f"{r['width']}-bit" for r in model]
eb = [r["e_weight_burst"] * 1e15 for r in model]
bars = axs[0].bar(ws, eb, color=[GRAY, BLUE, BLUE, GREEN])
for b, v, r in zip(bars, eb, model):
    axs[0].text(b.get_x() + b.get_width() / 2, v + 5, f"{v:.0f} fJ\n(-{r['saving_burst']*100:.1f} %)" if r["width"] < 8 else f"{v:.0f} fJ",
                ha="center", fontsize=8)
axs[0].set_ylabel("read energy per weight [fJ]"); axs[0].set_ylim(0, max(eb) * 1.3)
axs[0].set_title("Energy per weight (burst read of one segment)")
dens = [r["weights_per_row"] for r in model]
bars = axs[1].bar(ws, dens, color=[GRAY, BLUE, BLUE, GREEN])
for b, v, r in zip(bars, dens, model):
    axs[1].text(b.get_x() + b.get_width() / 2, v + 1, f"{v} ({r['density']}×)", ha="center", fontsize=9)
axs[1].set_ylabel("weights stored per 64-bit row"); axs[1].set_ylim(0, 75)
axs[1].set_title("Storage density vs fixed 8-bit words")
fig.suptitle("Precision-scalable modes - read energy per weight and storage density")
fig.tight_layout(); fig.savefig(RES / "precision_modes.png", dpi=150); plt.close(fig)

# ---------------------------------------------------------------- 7. summary
(RES / "metrics.json").write_text(json.dumps(M, indent=2, default=float))
c = M["energy_components_fJ"]
lines = [
    "# Simulation summary (auto-generated by scripts/run_all.py)",
    "",
    "PTM 90 nm bulk CMOS, VDD = 1.0 V, 27 °C, ngspice.",
    "",
    "| Metric | Value |",
    "|---|---|",
    f"| Hold SNM | {fmt(M['snm_hold'], 'mV')} |",
    f"| Read SNM | {fmt(M['snm_read'], 'mV')} |",
    "| Read SNM -40 / 27 / 125 °C | " + " / ".join(f"{corners[k]*1000:.0f}" for k in ["-40 °C", "27 °C", "125 °C"]) + " mV |",
    "| Read SNM VDD 0.9 / 1.0 / 1.1 V | " + " / ".join(f"{v*1000:.0f}" for v in [corners['0.9 V'], M['snm_read'], corners['1.1 V']]) + " mV |",
    f"| Write time (WL → Q flips), write 1 / write 0 | {fmt(M['t_write1'], 'ps')} / {fmt(M['t_write0'], 'ps')} |",
    f"| Bitline differential at SA_EN | {fmt(M['bl_at_sae1'] - M['blb_at_sae1'], 'mV')} |",
    f"| Read access time (WL → OUT) | {fmt(M['t_wl_out1'], 'ps')} |",
    f"| Sense-amp delay (SA_EN → OUT) | {fmt(M['t_sae_out1'], 'ps')} |",
    f"| Sense-amp output levels | {M['out_hi1']:.3f} V / {abs(M['dout_after_read0']):.3f} V (rail-to-rail) |",
    f"| Precharge: BL 0 → 95 % VDD (100 fF) | {fmt(M['t_pc_95'], 'ps')} |",
    f"| Decoder delay (address → WL), worst case 7 → 8 | {fmt(M['t_dec_7to8'], 'ps')} |",
    f"| Decoder one-hot for all 16 addresses | {'yes' if M['decoder_onehot_all_16'] else 'NO'} (min high level {M['decoder_min_high_level']:.3f} V) |",
    f"| Energy: decoder + global WL per access | {c['E_row']:.1f} fJ |",
    f"| Energy: one bitline pair (read) | {c['E_bl']:.1f} fJ |",
    f"| Energy: one sense amplifier (read) | {c['E_sa']:.1f} fJ |",
    f"| Energy: one 8-column segment read | {c['E_seg']:.1f} fJ ({c['E_seg']/8:.1f} fJ/bit) |",
    f"| Energy: column in an idle segment | {c['E_idle']:.2f} fJ |",
    "",
    "## Precision modes",
    "",
    "| MODE | Weight | Weights / row | Density | Weights / access (burst) | Energy / weight (burst) | Saving |",
    "|---|---|---|---|---|---|---|",
]
for r in model:
    lines.append(f"| `{r['mode']}` | {r['width']}-bit | {r['weights_per_row']} | {r['density']}× | {r['weights_per_burst']} | "
                 f"{r['e_weight_burst']*1e15:.1f} fJ | {r['saving_burst']*100:.1f} % |")
(RES / "summary.md").write_text("\n".join(lines) + "\n")
print("\n".join(lines))
