"""
Figures for "Unequal Exposure: Private Resources and Neighborhood Decline
in Cleveland and Detroit."

Run from the repository root:

    python code/figures.py

Reads  : data/manufacturing_employment.csv
Writes : graphs/fig1_manufacturing.png
         graphs/fig2_recovery.png

Requires: matplotlib (pip install matplotlib)

Figure 1 plots BLS manufacturing employment for the two metropolitan areas.
Figure 2 plots housing-market recovery by area within Cuyahoga County, from
Ford (2018). Ford reports numeric recovery shares only for the two eastern
categories and describes the outer and western suburbs as nearly fully
recovered without giving a figure, so that category is drawn as a reference
line rather than a bar. Do not replace it with an invented number.
"""

import csv
import os

import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
from matplotlib.ticker import MultipleLocator

# Colour tokens. The two series colours are checked for colour-vision
# deficiency separation; if you change them, re-check before using.
BLUE, ORANGE = "#2a78d6", "#eb6834"
INK, SECONDARY, MUTED = "#0b0b0b", "#52514e", "#898781"
GRID, AXIS = "#e1e0d9", "#c3c2b7"

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
DATA = os.path.join(ROOT, "data")
OUT = os.path.join(ROOT, "graphs")
os.makedirs(OUT, exist_ok=True)

plt.rcParams.update({
    "font.family": "DejaVu Sans",
    "font.size": 9,
    "axes.edgecolor": AXIS,
    "axes.labelcolor": SECONDARY,
    "xtick.color": MUTED,
    "ytick.color": MUTED,
    "figure.facecolor": "white",
    "axes.facecolor": "white",
})


def load_manufacturing():
    """Return (years, cleveland, detroit) from the CSV."""
    years, cle, det = [], [], []
    path = os.path.join(DATA, "manufacturing_employment.csv")
    with open(path, newline="") as fh:
        for row in csv.DictReader(fh):
            years.append(int(row["year"]))
            cle.append(float(row["cleveland_elyria_msa_thousands"]))
            det.append(float(row["detroit_warren_dearborn_msa_thousands"]))
    return years, cle, det


def figure_one():
    years, cle, det = load_manufacturing()

    fig, ax = plt.subplots(figsize=(6.5, 3.6), dpi=200)
    ax.grid(axis="y", color=GRID, linewidth=0.8, zorder=0)
    ax.set_axisbelow(True)

    ax.plot(years, det, color=ORANGE, linewidth=2, zorder=3,
            label="Detroit–Warren–Dearborn")
    ax.plot(years, cle, color=BLUE, linewidth=2, zorder=3,
            label="Cleveland–Elyria")

    # Direct labels at the line ends, so identity is never carried by colour alone.
    ax.annotate("Detroit", xy=(years[-1], det[-1]), xytext=(6, 0),
                textcoords="offset points", color=ORANGE, fontsize=9,
                fontweight="bold", va="center")
    ax.annotate("Cleveland", xy=(years[-1], cle[-1]), xytext=(6, 0),
                textcoords="offset points", color=BLUE, fontsize=9,
                fontweight="bold", va="center")

    for side in ("top", "right"):
        ax.spines[side].set_visible(False)
    ax.spines["left"].set_color(AXIS)
    ax.spines["bottom"].set_color(AXIS)

    ax.set_xlim(years[0], years[-1] + 7)
    ax.set_ylim(0, 420)
    ax.yaxis.set_major_locator(MultipleLocator(100))
    ax.set_xticks([1990, 1995, 2000, 2005, 2010, 2015, 2020, 2024])
    ax.set_ylabel("Thousands of jobs", color=SECONDARY)
    ax.set_title("Manufacturing employment collapsed in both metros; "
                 "only Detroit's partly returned",
                 color=INK, fontsize=10, fontweight="bold", loc="left", pad=10)
    ax.legend(frameon=False, loc="upper right", fontsize=8.5,
              labelcolor=SECONDARY, bbox_to_anchor=(1.0, 1.0))

    fig.text(0.0, -0.17,
             "All Employees: Manufacturing, seasonally adjusted, January of each year.\n"
             "Source: FRED series CLEV439MFG and DETR826MFG "
             "(U.S. Bureau of Labor Statistics).",
             fontsize=7.5, color=MUTED, ha="left", va="top",
             transform=ax.transAxes)

    path = os.path.join(OUT, "fig1_manufacturing.png")
    fig.savefig(path, bbox_inches="tight", facecolor="white")
    plt.close(fig)
    return path


def figure_two():
    """What lacking a car costs, from the 2017 DMACS survey of Detroit residents."""
    categories = ["Missed work or an appointment\nin the past month",
                  "Satisfied with their\ntransportation options"]
    without_car = [43, 14]   # second value filled below; see pairs
    # Each category pairs the two groups. Values are read from DMACS (2017).
    pairs = {
        "Households without a car": [43, 44],
        "Households with a car":    [14, 61],
    }

    fig, ax = plt.subplots(figsize=(6.5, 3.0), dpi=200)
    ax.grid(axis="y", color=GRID, linewidth=0.8, zorder=0)
    ax.set_axisbelow(True)

    x = [0, 1]
    width = 0.34
    gap = 0.012  # 2px-equivalent surface gap between adjacent bars
    colors = {"Households without a car": ORANGE, "Households with a car": BLUE}

    for i, (label, values) in enumerate(pairs.items()):
        offset = (-width / 2 - gap) if i == 0 else (width / 2 + gap)
        bars = ax.bar([xi + offset for xi in x], values, width, label=label,
                      color=colors[label], zorder=3)
        for bar, value in zip(bars, values):
            ax.annotate(f"{value}%",
                        xy=(bar.get_x() + bar.get_width() / 2, value),
                        xytext=(0, 4), textcoords="offset points",
                        ha="center", color=INK, fontsize=9.5, fontweight="bold")

    for side in ("top", "right"):
        ax.spines[side].set_visible(False)
    ax.spines["left"].set_color(AXIS)
    ax.spines["bottom"].set_color(AXIS)

    ax.set_xticks(x)
    ax.set_xticklabels(categories, color=SECONDARY)
    ax.tick_params(axis="x", length=0)
    ax.set_ylim(0, 72)
    ax.set_yticks([0, 20, 40, 60])
    ax.set_yticklabels(["0", "20%", "40%", "60%"])
    ax.set_title("In Detroit, residents without a car miss work and appointments "
                 "three times as often",
                 color=INK, fontsize=10, fontweight="bold", loc="left", pad=10)
    ax.legend(frameon=False, fontsize=8.5, labelcolor=SECONDARY,
              loc="upper center", ncol=2, bbox_to_anchor=(0.5, 1.02))

    fig.text(0.0, -0.20,
             "Detroit residents, winter 2017 wave, n = 444. Thirty-four percent of respondents "
             "neither owned\nnor shared a vehicle.\n"
             "Source: Detroit Metropolitan Area Communities Study (2017).",
             fontsize=7.5, color=MUTED, ha="left", va="top",
             transform=ax.transAxes)

    path = os.path.join(OUT, "fig2_mobility.png")
    fig.savefig(path, bbox_inches="tight", facecolor="white")
    plt.close(fig)
    return path


if __name__ == "__main__":
    for written in (figure_one(), figure_two()):
        print("wrote", os.path.relpath(written, ROOT))
