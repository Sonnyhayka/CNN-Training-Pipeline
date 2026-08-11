import numpy as np

WINDOW = 5
PAD = (WINDOW - 1) // 2
DATA_SIZE = 8
WEIGHT_SIZE = 8
CONV_ACC_WIDTH = DATA_SIZE + WEIGHT_SIZE + int(np.ceil(np.log2(WINDOW * WINDOW)))


def conv_layer(image, kernels):
    h, w = image.shape
    n = kernels.shape[0]
    padded = np.zeros((h + 2 * PAD, w + 2 * PAD), dtype=np.int64)
    padded[PAD : PAD + h, PAD : PAD + w] = image
    out = np.zeros((n, h, w), dtype=np.int64)
    for kr in range(WINDOW):
        for kc in range(WINDOW):
            patch = padded[kr : kr + h, kc : kc + w]
            for f in range(n):
                out[f] += int(kernels[f, kr, kc]) * patch
    return out


def relu_layer(fmap):
    return np.maximum(fmap, 0)


def max_pool_layer(fmap):
    n, h, w = fmap.shape
    return fmap.reshape(n, h // 2, 2, w // 2, 2).max(axis=(2, 4))


def fc_layer(pooled, weights, biases):
    flat = pooled.transpose(1, 2, 0).reshape(-1)
    return weights.reshape(weights.shape[0], -1).astype(
        np.int64
    ) @ flat + biases.astype(np.int64)


def forward(image, kernels, fc_weights, fc_biases):
    conv = conv_layer(image.astype(np.int64), kernels)
    act = relu_layer(conv)
    pooled = max_pool_layer(act)
    return fc_layer(pooled, fc_weights, fc_biases)


def forward_batch(images, kernels, fc_weights, fc_biases):
    return np.stack([forward(img, kernels, fc_weights, fc_biases) for img in images])


def check_widths(images, kernels, fc_weights, image_size, num_filters):
    conv_bound = 255 * WINDOW * WINDOW * 127
    assert conv_bound < 2 ** (CONV_ACC_WIDTH - 1)
    num_inputs = (image_size // 2) * (image_size // 2)
    fc_acc_width = (
        CONV_ACC_WIDTH + WEIGHT_SIZE + int(np.ceil(np.log2(num_inputs * num_filters)))
    )
    fc_bound = (2 ** (CONV_ACC_WIDTH - 1)) * 127 * num_inputs * num_filters
    assert fc_bound < 2 ** (fc_acc_width - 1)
    return fc_acc_width
