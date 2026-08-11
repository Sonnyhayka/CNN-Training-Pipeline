import hw_sim
import numpy as np
from tensorflow import keras

NUM_FILTERS = 8
WINDOW = 5
NUM_CLASSES = 10
IMAGE_SIZE = 28
POOLED = IMAGE_SIZE // 2
NUM_INPUTS = POOLED * POOLED


def quantize(model):
    conv_w = model.layers[0].get_weights()[0]
    dense_w, dense_b = model.layers[3].get_weights()
    s1 = 127.0 / np.max(np.abs(conv_w))
    s2 = 127.0 / np.max(np.abs(dense_w))
    kernels = np.clip(np.round(conv_w * s1), -127, 127).astype(np.int64)
    kernels = kernels[:, :, 0, :].transpose(2, 0, 1)
    fc = np.clip(np.round(dense_w * s2), -127, 127).astype(np.int64)
    fc = fc.reshape(NUM_INPUTS, NUM_FILTERS, NUM_CLASSES).transpose(2, 0, 1)
    biases = np.round(dense_b * s1 * s2 * 255.0).astype(np.int64)
    return kernels, fc, biases


def to_hex(value, digits):
    return format(int(value) & ((1 << (4 * digits)) - 1), f"0{digits}X")


def write_mems(kernels, fc, biases):
    with open("src/main/conv_kernel.mem", "w") as f:
        for flt in range(NUM_FILTERS):
            for r in range(WINDOW):
                f.writelines(
                    to_hex(kernels[flt, r, c], 2) + "\n" for c in range(WINDOW)
                )
    with open("src/main/fc_weights.mem", "w") as f:
        for k in range(NUM_CLASSES):
            for pos in range(NUM_INPUTS):
                f.writelines(
                    to_hex(fc[k, pos, ch], 2) + "\n" for ch in range(NUM_FILTERS)
                )
    with open("src/main/fc_biases.mem", "w") as f:
        for k in range(NUM_CLASSES):
            f.write(to_hex(biases[k], 8) + "\n")


def main():
    model = keras.models.load_model("python/model.keras")
    kernels, fc, biases = quantize(model)
    write_mems(kernels, fc, biases)
    print("wrote src/main/conv_kernel.mem, fc_weights.mem, fc_biases.mem")
    fc_acc_width = hw_sim.check_widths(None, kernels, fc, IMAGE_SIZE, NUM_FILTERS)
    print(f"widths ok, fc accumulator {fc_acc_width} bits")
    (_, _), (x_test, y_test) = keras.datasets.mnist.load_data()
    float_pred = np.argmax(
        model.predict(x_test.astype(np.float32) / 255.0, verbose=0), axis=1
    )
    float_acc = float(np.mean(float_pred == y_test))
    fc_flat = fc.reshape(NUM_CLASSES, NUM_INPUTS * NUM_FILTERS)
    scores = hw_sim.forward_batch(x_test.astype(np.int64), kernels, fc_flat, biases)
    int_pred = np.argmax(scores, axis=1)
    int_acc = float(np.mean(int_pred == y_test))
    match = float(np.mean(int_pred == float_pred))
    print(f"float accuracy: {float_acc:.4f}")
    print(f"quantized integer accuracy: {int_acc:.4f}")
    print(f"argmax agreement float vs integer: {match:.4f}")


if __name__ == "__main__":
    main()
