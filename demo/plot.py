"""Draw the registered PE waveforms and checked samples from the simulator outputs."""
import csv
from pathlib import Path

import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt


HERE = Path(__file__).resolve().parent
BLUE = "#2563a5"
GREEN = "#168276"
INK = "#152a41"


def read_waves(path):
    names, changes = {}, {}
    time = 0
    for line in path.read_text().splitlines():
        line = line.strip()
        if line.startswith("$var"):
            _, _, _, code, name, *_ = line.split()
            names[code] = name
            changes[name] = []
        elif line.startswith("#"):
            time = int(line[1:]) / 1000  # TB uses 1 ps precision, plot in ns
        elif line.startswith("b") and " " in line:
            value, code = line[1:].split()
            changes[names[code]].append((time, int(value, 2)))
        elif len(line) > 1 and line[0] in "01xz" and line[1:] in names:
            changes[names[line[1:]]].append((time, line[0]))
    return changes


def digital(ax, edges, offset, color):
    for i, (t, bit) in enumerate(edges):
        end = edges[i + 1][0] if i + 1 < len(edges) else 80
        if bit == "x":
            ax.fill_between([t, end], offset, offset + .45, color="#dce1e8", hatch="///")
            continue
        level = offset + .45 * int(bit)
        ax.plot([t, end], [level, level], color=color, lw=2.5, solid_capstyle="butt")
        if i > 0 and edges[i - 1][1] in ("0", "1"):
            ax.vlines(t, offset, offset + .45, color=color, lw=2.5)


base = read_waves(HERE / "baseline.vcd")
comp = read_waves(HERE / "compressor.vcd")
with (HERE / "baseline.csv").open() as fp:
    samples = list(csv.DictReader(fp))

fig = plt.figure(figsize=(11.2, 6.1), layout="constrained")
grid = fig.add_gridspec(2, height_ratios=[3.6, 1.5])
ax = fig.add_subplot(grid[0])
tab = fig.add_subplot(grid[1])
fig.suptitle("C5  |  Registered BNN processing element", x=.023, ha="left",
             fontsize=21, weight="bold", color=INK)
ax.set_title("Input captured on each rising edge. Its classification appears at the next rising edge.",
             loc="left", fontsize=11, color="#40536b", pad=10)
for i, t in enumerate(range(5, 80, 10), start=1):
    ax.axvline(t, color="#b9c4d0", lw=.9, ls="--", zorder=0)
    ax.text(t, 4.05, f"E{i}", ha="center", fontsize=9, color="#59697c")
digital(ax, base["clk"], 3.2, "#52657a")
digital(ax, base["y"], 1.15, BLUE)
digital(ax, comp["y"], .20, GREEN)
for i, (t, count) in enumerate(base["p"]):
    end = base["p"][i+1][0] if i+1 < len(base["p"]) else 80
    ax.fill_between([t, end], 2.17, 2.64, facecolor="#edf1f5", edgecolor="#c3cbd4", lw=1.)
    ax.text((t+end)/2, 2.40, str(count), ha="center", va="center", fontsize=10)
ax.set(ylim=(-.1,4.3), xlim=(0,80), xlabel="Simulation time (ns)")
ax.set_yticks([3.43,2.40,1.38,.43], ["Clock","Match count p","Baseline y","Proposed y"])
ax.tick_params(axis="y", length=0, labelsize=11, pad=9)
ax.tick_params(axis="x", labelsize=10)
for spine in ("left", "top", "right"):
    ax.spines[spine].set_visible(False)
ax.spines["bottom"].set_color("#99a7b6")
tab.set_axis_off()
rows = [
    ["Rising edge"] + [f"E{r['cycle']}" for r in samples],
    ["Input p captured"] + [r["input_p"] for r in samples],
    ["Output belongs to p"] + [r["result_for_p"] or "—" for r in samples],
    ["Both RTL outputs"] + [r["y"].upper() for r in samples],
]
table = tab.table(cellText=rows, cellLoc="center", loc="upper left",
                  colWidths=[.26] + [.09]*8, bbox=[0,.23,1,.74])
table.auto_set_font_size(False)
table.set_fontsize(10)
for (r,c), cell in table.get_celld().items():
    cell.set_edgecolor("#ffffff")
    cell.set_facecolor(("#d8eee8" if c == 5 and r > 1 else
                        "#edf1f5" if r % 2 == 0 else "#f6f8fa"))
    cell.set_text_props(color=INK, ha="left" if c == 0 else "center")
tab.text(0,.02,"E5 returns y = 1 for p = 33 accepted at E4.  X marks the uninitialized first result.  RTL simulation, 10 ns clock.",
         transform=tab.transAxes, fontsize=10, color="#40536b")
fig.savefig(HERE / "boundary.png", dpi=160, facecolor="white")
