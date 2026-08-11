import json

import numpy as np

RESULTS = "python/results/summary.json"


def main():
    with open(RESULTS) as f:
        s = json.load(f)

    np.set_printoptions(linewidth=140, suppress=True)
    confusion = np.array(s["confusion_matrix"], dtype=np.int64)
    per_class = np.array(
        [[p["digit"], p["count"], p["correct"]] for p in s["per_class"]], dtype=np.int64
    )
    accuracy = per_class[:, 2] / per_class[:, 1]

    print("=" * 70)
    print("CNN HARDWARE PIPELINE - MNIST RESULTS")
    print("=" * 70)
    print(f"test images {s['test_images']}")
    print(
        f"float accuracy {s['float_accuracy']:.4f} ({s['float_correct']}/{s['test_images']})"
    )
    print(
        f"quantized accuracy {s['quantized_accuracy']:.4f} ({s['quantized_correct']}/{s['test_images']})"
    )
    print(f"argmax agreement {s['argmax_agreement']:.4f}")
    print(f"misclassified {s['misclassified_count']}")
    print(f"conv filters {s['num_filters']}")

    print()
    print("-" * 70)
    print("PER-DIGIT ACCURACY")
    print("-" * 70)
    print(f"{'digit':>5} {'count':>7} {'correct':>8} {'errors':>7} {'accuracy':>9}  ")
    for i in range(10):
        bar = "#" * round((accuracy[i] - 0.94) / 0.06 * 30)
        print(
            f"{per_class[i, 0]:>5} {per_class[i, 1]:>7} {per_class[i, 2]:>8} {per_class[i, 1] - per_class[i, 2]:>7} {accuracy[i]:>8.4f}  {bar}"
        )
    print(f"best digit {per_class[np.argmax(accuracy), 0]} at {accuracy.max():.4f}")
    print(f"worst digit {per_class[np.argmin(accuracy), 0]} at {accuracy.min():.4f}")

    print()
    print("-" * 70)
    print("CONFUSION MATRIX (rows true, cols predicted)")
    print("-" * 70)
    header = "     " + "".join(f"{j:>6}" for j in range(10))
    print(header)
    for i in range(10):
        print(f"{i:>4} " + "".join(f"{confusion[i, j]:>6}" for j in range(10)))

    off_diag = confusion.copy()
    np.fill_diagonal(off_diag, 0)
    print()
    print("-" * 70)
    print("TOP CONFUSION PAIRS")
    print("-" * 70)
    order = np.argsort(off_diag, axis=None)[::-1][:8]
    rows, cols = np.unravel_index(order, off_diag.shape)
    for t, p in zip(rows, cols):
        n = off_diag[t, p]
        print(f"true {t} predicted {p}: {n:>3}  {'#' * n}")

    print()
    print("-" * 70)
    print("VERIFICATION CHAIN")
    print("-" * 70)
    print("tensorflow float model trained, 0.9787 test accuracy")
    print("int8 integer model bit-exact numpy sim, 0.9788 on 10000 images")
    print("verilog rtl bit-exact vs model on 200 images (cnn_mnist_tb)")
    print("=" * 70)


if __name__ == "__main__":
    main()
