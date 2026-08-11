import json

import matplotlib

matplotlib.use("Agg")
import matplotlib.pyplot as plt
import numpy as np
import pandas as pd

RESULTS = "python/results"
ACCENT = "#2a78d6"
INK = "#14181d"
MUTED = "#5a6572"


def style(ax):
    for side in ["top", "right"]:
        ax.spines[side].set_visible(False)
    ax.spines["left"].set_color("#dde3e9")
    ax.spines["bottom"].set_color("#dde3e9")
    ax.tick_params(colors=MUTED, labelsize=9)
    ax.grid(True, axis="x", color="#eef1f4", linewidth=0.8)
    ax.set_axisbelow(True)


def main():
    with open(f"{RESULTS}/summary.json") as f:
        s = json.load(f)

    per_class = pd.DataFrame(s["per_class"])
    per_class["errors"] = per_class["count"] - per_class["correct"]
    confusion = np.array(s["confusion_matrix"], dtype=np.int64)
    conf_df = pd.DataFrame(
        confusion,
        index=[f"true {i}" for i in range(10)],
        columns=[f"pred {j}" for j in range(10)],
    )

    off = confusion.copy()
    np.fill_diagonal(off, 0)
    order = np.argsort(off, axis=None)[::-1][:8]
    rows, cols = np.unravel_index(order, off.shape)
    pairs = pd.DataFrame({"true": rows, "predicted": cols, "errors": off[rows, cols]})

    pd.set_option("display.width", 140)
    print(per_class.to_string(index=False))
    print()
    print(conf_df.to_string())
    print()
    print(pairs.to_string(index=False))

    fig, ax = plt.subplots(figsize=(8, 4.2))
    acc = per_class["accuracy"] * 100
    ax.hlines(per_class["digit"], 94, acc, color="#dde3e9", linewidth=1.5)
    ax.scatter(acc, per_class["digit"], s=70, color=ACCENT, zorder=3)
    for _, r in per_class.iterrows():
        ax.text(
            r["accuracy"] * 100 + 0.12,
            r["digit"],
            f"{r['accuracy'] * 100:.2f}%",
            va="center",
            fontsize=8.5,
            color=INK,
        )
    ax.set_xlim(94, 100.6)
    ax.set_yticks(range(10))
    ax.invert_yaxis()
    ax.set_xlabel("accuracy %", fontsize=9, color=MUTED)
    ax.set_ylabel("digit", fontsize=9, color=MUTED)
    ax.set_title(
        "Per-digit accuracy, quantized int8 model, 10000 MNIST test images",
        fontsize=11,
        color=INK,
        loc="left",
    )
    style(ax)
    ax.grid(True, axis="y", color="#ffffff", linewidth=0)
    fig.tight_layout()
    fig.savefig(f"{RESULTS}/per_digit_accuracy.png", dpi=150)

    fig, ax = plt.subplots(figsize=(7.2, 6.4))
    vmax = off.max()
    ax.imshow(
        np.where(np.eye(10, dtype=bool), np.nan, off), cmap="Blues", vmin=0, vmax=vmax
    )
    for i in range(10):
        ax.add_patch(plt.Rectangle((i - 0.5, i - 0.5), 1, 1, color="#dcebfb"))
    for i in range(10):
        for j in range(10):
            v = confusion[i, j]
            dark = i != j and v > vmax * 0.55
            weight = "bold" if i == j else "normal"
            color = "white" if dark else INK
            shown = v if (i == j or v > 0) else ""
            ax.text(
                j,
                i,
                shown,
                ha="center",
                va="center",
                fontsize=8,
                color=color,
                fontweight=weight,
            )
    ax.set_xticks(range(10))
    ax.set_yticks(range(10))
    ax.set_xlabel("predicted", fontsize=9, color=MUTED)
    ax.set_ylabel("true label", fontsize=9, color=MUTED)
    ax.set_title(
        "Confusion matrix, off-diagonal shaded by error count",
        fontsize=11,
        color=INK,
        loc="left",
    )
    ax.tick_params(colors=MUTED, labelsize=9)
    for spine in ax.spines.values():
        spine.set_visible(False)
    fig.tight_layout()
    fig.savefig(f"{RESULTS}/confusion_matrix.png", dpi=150)

    fig, ax = plt.subplots(figsize=(8, 3.6))
    labels = [f"{t} → {p}" for t, p in zip(pairs["true"], pairs["predicted"])]
    y = np.arange(len(pairs))
    ax.barh(y, pairs["errors"], height=0.55, color=ACCENT)
    for i, v in enumerate(pairs["errors"]):
        ax.text(v + 0.15, i, str(v), va="center", fontsize=9, color=INK)
    ax.set_yticks(y)
    ax.set_yticklabels(labels, fontsize=9)
    ax.invert_yaxis()
    ax.set_xlabel("misclassified images", fontsize=9, color=MUTED)
    ax.set_title(
        "Top confusion pairs, true → predicted", fontsize=11, color=INK, loc="left"
    )
    style(ax)
    fig.tight_layout()
    fig.savefig(f"{RESULTS}/top_confusions.png", dpi=150)

    print()
    print(
        f"wrote {RESULTS}/per_digit_accuracy.png, confusion_matrix.png, top_confusions.png"
    )


if __name__ == "__main__":
    main()
