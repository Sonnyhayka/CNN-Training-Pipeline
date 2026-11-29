# CNN Training Pipeline

A small CNN that reads handwritten digits (MNIST), trained in TensorFlow, squeezed down to 8-bit integers, and built in Verilog. The Verilog version gives the exact same scores as the integer Python model.

The network: 8 filters of 5x5 conv, ReLU, 2x2 max pool, then one fully connected layer to 10 classes.

## Results

On all 10,000 MNIST test images, the float model gets 97.87% and the 8-bit model gets 97.88%. The Verilog matches the integer model bit for bit on 200 test images.

## Layout

- `src/main/` the Verilog design and the weight files (`.mem`)
- `src/sim/` testbenches
- `python/` training, quantizing, test vectors and result charts
- `python/vectors/` the 200 test images and expected scores the Verilog is checked against

## Python side

You need [uv](https://docs.astral.sh/uv/). From the repo root:

```
uv sync
uv run python/train.py
uv run python/quantize_export.py
uv run python/gen_vectors.py
uv run python/run_tests.py
uv run python/plot_results.py
uv run python/show_results.py
```

In order: train the model, turn the weights into 8-bit `.mem` files, write the test vectors, score all 10,000 test images, draw the charts, and print a summary.

To check that the committed weights and vectors still agree (this is what CI runs, and it only needs NumPy):

```
uv run python/check_vectors.py
```

If you retrain or change the quantization, regenerate the `.mem` files and the vectors together, then run that check.

## Verilog side

You need [Icarus Verilog](https://steveicarus.github.io/iverilog/). Pick a testbench from `src/sim/` and run it from the repo root, for example the full MNIST one:

```
mkdir -p build
iverilog -g2012 -s cnn_mnist_tb -o build/cnn_mnist_tb.vvp src/main/*.v src/sim/*.v src/sim/*.sv
vvp build/cnn_mnist_tb.vvp
```

Swap `cnn_mnist_tb` for `zero_pad_tb`, `win_gen_tb`, `relu_tb`, `max_pool_tb`, `fully_connected_tb` or `cnn_pipeline_tb` to run the others. Each one stops with an error if any result is wrong.

## CI

GitHub Actions runs every testbench, a Verilator lint and Yosys check of the RTL, and the Python lint plus `check_vectors.py` on each pull request and push to `main`.
