from pathlib import Path
import numpy as np, matplotlib.pyplot as plt
RES = Path(__file__).resolve().parent.parent / "results"

def load(name):
    d = np.loadtxt(RES / name, skiprows=1)
    return d[:, 0], d[:, 1]

def load_multi(name):
    with open(RES / name) as f:
        hdr = f.readline().split()
    d = np.loadtxt(RES / name, skiprows=1)
    return {h: d[:, i] for i, h in enumerate(hdr)}

def style():
    plt.rcParams.update({"axes.grid": True, "grid.alpha": 0.3, "axes.spines.top": False,
                         "axes.spines.right": False, "font.size": 10})
