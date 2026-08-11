import os

import hw_sim
import numpy as np
from quantize_export import NUM_CLASSES, NUM_FILTERS, NUM_INPUTS, quantize, to_hex
from tensorflow import keras

NUM_IMAGES = 200
FC_ACC_WIDTH = 40


def main():
    model = keras.models.load_model("python/model.keras")
    kernels, fc, biases = quantize(model)
    (_, _), (x_test, y_test) = keras.datasets.mnist.load_data()
    images = x_test[:NUM_IMAGES].astype(np.int64)
    labels = y_test[:NUM_IMAGES]
    fc_flat = fc.reshape(NUM_CLASSES, NUM_INPUTS * NUM_FILTERS)
    scores = hw_sim.forward_batch(images, kernels, fc_flat, biases)
    os.makedirs("python/vectors", exist_ok=True)
    with open("python/vectors/mnist_images.hex", "w") as f:
        for img in images:
            f.writelines(to_hex(v, 2) + "\n" for v in img.reshape(-1))
    with open("python/vectors/mnist_scores.hex", "w") as f:
        for row in scores:
            f.writelines(to_hex(v, FC_ACC_WIDTH // 4) + "\n" for v in row)
    preds = np.argmax(scores, axis=1)
    correct = int(np.sum(preds == labels))
    print(f"wrote {NUM_IMAGES} images and expected scores to python/vectors/")
    print(f"integer model predicts {correct}/{NUM_IMAGES} of these labels correctly")
    for i in range(NUM_IMAGES):
        print(f"image {i}: label {labels[i]} predicted {preds[i]}")


if __name__ == "__main__":
    main()
