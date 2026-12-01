"""Collect real gate/STA logs for the routed netlist and draw its timing-feasible points."""
import csv
from pathlib import Path
import re
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt

here = Path(__file__).resolve().parent
rows = []
for design in ("baseline", "compressor"):
    folder = here / "build" / "routed" / design
    for path in sorted(folder.glob("*.power.log"), key=lambda p: float(p.name.split(".power.log")[0])):
        text = path.read_text()
        period = float(path.name.removesuffix(".power.log"))
        sim = path.with_name(path.name.replace(".power.log", ".sim.log")).read_text()
        if "Gate simulation passed: 1024 valid dots" not in sim:
            raise ValueError(f"Unchecked activity run: {path}")
        total = float(re.search(r"^Total\s+\S+\s+\S+\s+\S+\s+(\S+)", text, re.M)[1])
        slack = float(re.search(r"([-+\d.]+)\s+slack \(",text)[1])
        rows.append(dict(design=design, period_ns=period, frequency_MHz=1000/period,
                         binary_GOPS=128/period, total_mW=1000*total,
                         energy_pJ_per_dot=1000*total*period, setup_slack_ns=slack,
                         annotated_pins=int(re.search(r"Annotated (\d+) pin activities",text)[1]),
                         stage="routed"))
with (here/"summary.csv").open("w",newline="") as output:
    writer = csv.DictWriter(output, fieldnames=rows[0].keys())
    writer.writeheader()
    writer.writerows(rows)

colors = {"baseline":"#235985","compressor":"#b2551c"}
labels = {"baseline":"Adder chain + affine","compressor":"Compressor tree + threshold"}
fig, ax = plt.subplots(figsize=(8.4,4.5),layout="constrained")
good = [r for r in rows if r["setup_slack_ns"] >= 0]
for design in colors:
    series = sorted([r for r in good if r["design"]==design],key=lambda r:r["binary_GOPS"])
    ax.plot([r["binary_GOPS"] for r in series],[r["energy_pJ_per_dot"] for r in series],
            color=colors[design],marker="o",lw=1.6,label=labels[design])
pareto = [r for r in good if not any(q["energy_pJ_per_dot"]<=r["energy_pJ_per_dot"] and
          q["binary_GOPS"]>=r["binary_GOPS"] and
          (q["energy_pJ_per_dot"]<r["energy_pJ_per_dot"] or q["binary_GOPS"]>r["binary_GOPS"]) for q in good)]
ax.scatter([r["binary_GOPS"] for r in pareto], [r["energy_pJ_per_dot"] for r in pareto],
           s=125,facecolors="none",edgecolors="#202830",label="Pareto-efficient sampled point",zorder=4)
ax.set(xlabel="Equivalent binary GOPS (128 ops / dot product)",ylabel="Energy per 64-term dot product (pJ)")
ax.set_title("Post-route energy and throughput",loc="left",fontsize=16,weight="bold")
ax.grid(axis="both",alpha=.18)
ax.margins(x=.07,y=.32)
ax.spines[["top","right"]].set_visible(False)
ax.legend(loc="center left",fontsize=8,frameon=True)
fig.savefig(here/"tradeoff.png",dpi=180)
