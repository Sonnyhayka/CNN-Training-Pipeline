import json
import os

import hw_sim
import numpy as np
from quantize_export import NUM_CLASSES, NUM_FILTERS, NUM_INPUTS, quantize
from tensorflow import keras

RESULTS_DIR = "python/results"


def main():
    model = keras.models.load_model("python/model.keras")
    kernels, fc, biases = quantize(model)
    fc_flat = fc.reshape(NUM_CLASSES, NUM_INPUTS * NUM_FILTERS)
    (_, _), (x_test, y_test) = keras.datasets.mnist.load_data()
    y_test = y_test.astype(np.int64)
    float_logits = model.predict(x_test.astype(np.float32) / 255.0, verbose=0)
    float_pred = np.argmax(float_logits, axis=1)
    scores = hw_sim.forward_batch(x_test.astype(np.int64), kernels, fc_flat, biases)
    int_pred = np.argmax(scores, axis=1)

    total = len(y_test)
    int_correct = int(np.sum(int_pred == y_test))
    float_correct = int(np.sum(float_pred == y_test))
    agreement = int(np.sum(int_pred == float_pred))

    confusion = np.zeros((NUM_CLASSES, NUM_CLASSES), dtype=np.int64)
    for t, p in zip(y_test, int_pred):
        confusion[t, p] += 1

    per_class = []
    for d in range(NUM_CLASSES):
        mask = y_test == d
        n = int(np.sum(mask))
        correct = int(np.sum(int_pred[mask] == d))
        per_class.append(
            {"digit": d, "count": n, "correct": correct, "accuracy": correct / n}
        )

    mis_mask = int_pred != y_test
    mis_idx = np.nonzero(mis_mask)[0]
    misclassified = [
        {
            "index": int(i),
            "label": int(y_test[i]),
            "predicted": int(int_pred[i]),
            "float_predicted": int(float_pred[i]),
        }
        for i in mis_idx
    ]

    os.makedirs(RESULTS_DIR, exist_ok=True)
    summary = {
        "test_images": total,
        "float_accuracy": float_correct / total,
        "quantized_accuracy": int_correct / total,
        "float_correct": float_correct,
        "quantized_correct": int_correct,
        "argmax_agreement": agreement / total,
        "num_filters": NUM_FILTERS,
        "per_class": per_class,
        "confusion_matrix": confusion.tolist(),
        "misclassified_count": len(misclassified),
    }
    with open(f"{RESULTS_DIR}/summary.json", "w") as f:
        json.dump(summary, f, indent=2)
    with open(f"{RESULTS_DIR}/confusion_matrix.csv", "w") as f:
        f.write("label\\pred," + ",".join(str(d) for d in range(NUM_CLASSES)) + "\n")
        for d in range(NUM_CLASSES):
            f.write(str(d) + "," + ",".join(str(v) for v in confusion[d]) + "\n")
    with open(f"{RESULTS_DIR}/per_class.csv", "w") as f:
        f.write("digit,count,correct,accuracy\n")
        f.writelines(
            f"{row['digit']},{row['count']},{row['correct']},{row['accuracy']:.4f}\n"
            for row in per_class
        )
    with open(f"{RESULTS_DIR}/misclassified.csv", "w") as f:
        f.write("test_index,label,predicted,float_predicted\n")
        f.writelines(
            f"{row['index']},{row['label']},{row['predicted']},{row['float_predicted']}\n"
            for row in misclassified
        )

    print(f"test images: {total}")
    print(f"float accuracy: {float_correct / total:.4f} ({float_correct}/{total})")
    print(
        f"quantized integer accuracy: {int_correct / total:.4f} ({int_correct}/{total})"
    )
    print(f"argmax agreement: {agreement / total:.4f}")
    print(f"misclassified by integer model: {len(misclassified)}")
    for row in per_class:
        print(
            f"digit {row['digit']}: {row['accuracy']:.4f} ({row['correct']}/{row['count']})"
        )
    print(f"results written to {RESULTS_DIR}/")


if __name__ == "__main__":
    main()
