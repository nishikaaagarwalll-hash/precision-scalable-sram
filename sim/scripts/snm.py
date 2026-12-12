"""Butterfly curves and Static Noise Margin (largest embedded square, Seevinck method)."""
import numpy as np, matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
from common import load, RES, style

def snm(x, y):
    # curve A: (x, f(x)); curve B (mirror): (f(x), x). Rotate by 45 degrees.
    r = np.sqrt(2)
    uA, vA = (x - y) / r, (x + y) / r
    uB, vB = (y - x) / r, (y + x) / r
    oA, oB = np.argsort(uA), np.argsort(uB)
    u = np.linspace(max(uA.min(), uB.min()), min(uA.max(), uB.max()), 4000)
    d = np.interp(u, uA[oA], vA[oA]) - np.interp(u, uB[oB], vB[oB])
    lobe1, lobe2 = d.max() / r, (-d).max() / r
    return min(lobe1, lobe2), (lobe1, lobe2)

def run():
    style()
    out = {}
    fig, axs = plt.subplots(1, 2, figsize=(10, 4.6))
    for ax, mode in zip(axs, ["hold", "read"]):
        x, y = load(f"vtc_{mode}.dat")
        s, lobes = snm(x, y)
        out[mode] = s
        ax.plot(x, y, color="#2563eb", lw=2, label="Inverter 1 VTC")
        ax.plot(y, x, color="#dc2626", lw=2, label="Inverter 2 VTC (mirrored)")
        # draw the embedded square in the upper-left lobe
        r = np.sqrt(2); uA = (x - y) / r
        # find square location: corner on curve B where lobe max occurs
        best = None
        for xi in np.linspace(0, 1, 2001):
            # square with lower-left corner (xi, yb) where yb on mirrored curve, side s
            yb = np.interp(xi, np.sort(y), x[np.argsort(y)])
            xt = xi + s
            if xt > 1: break
            ya = np.interp(xt, x, y)
            if ya >= yb + s - 1e-3 and (best is None or ya - yb > best[2]):
                best = (xi, yb, ya - yb)
        if best:
            ax.add_patch(plt.Rectangle((best[0], best[1]), s, s, fill=False, ec="#16a34a", lw=2, ls="--"))
        ax.set_title(f"{mode.capitalize()} SNM = {s*1000:.0f} mV")
        ax.set_xlabel("V(Q) [V]"); ax.set_ylabel("V(QB) [V]")
        ax.set_xlim(0, 1); ax.set_ylim(0, 1); ax.set_aspect("equal")
        ax.legend(loc="upper right", fontsize=8)
    fig.suptitle("6T SRAM butterfly curves - 90 nm, VDD = 1 V")
    fig.tight_layout(); fig.savefig(RES / "snm_butterfly.png", dpi=150)
    return out

if __name__ == "__main__":
    print({k: f"{v*1000:.1f} mV" for k, v in run().items()})
