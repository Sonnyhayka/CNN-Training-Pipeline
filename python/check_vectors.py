import sys

import hw_sim
import numpy as np

NUM_FILTERS = 8
WINDOW = 5
NUM_CLASSES = 10
IMAGE_SIZE = 28
NUM_INPUTS = (IMAGE_SIZE // 2) * (IMAGE_SIZE // 2)
NUM_IMAGES = 200


def read_mem(path, bits):
    with open(path) as f:
        values = np.array([int(l, 16) for l in f if l.strip()], dtype=np.int64)
    return np.where(values >= 1 << (bits - 1), values - (1 << bits), values)


def main():
    kernels = read_mem("src/main/conv_kernel.mem", 8).reshape(
        NUM_FILTERS, WINDOW, WINDOW
    )
    fc = read_mem("src/main/fc_weights.mem", 8).reshape(
        NUM_CLASSES, NUM_INPUTS * NUM_FILTERS
    )
    biases = read_mem("src/main/fc_biases.mem", 32)
    images = read_mem("python/vectors/mnist_images.hex", 8).astype(np.uint8)
    images = images.reshape(NUM_IMAGES, IMAGE_SIZE, IMAGE_SIZE)
    expected = read_mem("python/vectors/mnist_scores.hex", 40).reshape(
        NUM_IMAGES, NUM_CLASSES
    )
    scores = hw_sim.forward_batch(images.astype(np.int64), kernels, fc, biases)
    mismatches = int(np.sum(scores != expected))
    if mismatches != 0:
        bad = np.unique(np.nonzero(scores != expected)[0])
        print(
            f"check_vectors failed, {mismatches} score mismatches in images {bad.tolist()}"
        )
        sys.exit(1)
    fc_acc_width = hw_sim.check_widths(images, kernels, fc, IMAGE_SIZE, NUM_FILTERS)
    print(
        f"check_vectors passed, {NUM_IMAGES} images, {NUM_IMAGES * NUM_CLASSES} scores match, fc accumulator {fc_acc_width} bits"
    )


if __name__ == "__main__":
    main()
