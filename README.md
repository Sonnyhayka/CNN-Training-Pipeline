# CNN Training and Inference Pipeline

A convolutional neural network for MNIST digit classification, trained in TensorFlow, quantized to 8 bit integers, and implemented as a streaming Verilog datapath. The Verilog implementation is verified to produce bit exact scores against the integer software model.

## Network

The trained model and the hardware implement the same topology. The input is a 28 by 28 grayscale image with 8 bit unsigned pixels. A convolution layer applies 8 filters of size 5 by 5 with same padding and no bias, producing a 28 by 28 by 8 feature map. ReLU is applied elementwise. Max pooling with a 2 by 2 window and stride 2 reduces the feature map to 14 by 14 by 8. A fully connected layer maps the 1568 resulting values to 10 class scores with a bias per class.

## Numeric format

All hardware arithmetic is integer. Pixels are 8 bit unsigned. Convolution weights and fully connected weights are 8 bit signed, produced by symmetric per tensor quantization. Fully connected biases are 32 bit signed, scaled by both weight scales and by 255 so that they sit in the same domain as the accumulated products.

Accumulator widths are derived from the parameters rather than fixed by hand. The convolution accumulator is 21 bits, from 8 pixel bits plus 8 weight bits plus clog2(25) for the window. The fully connected accumulator is 40 bits, from 21 accumulator bits plus 8 weight bits plus clog2(1568) for the number of products per class.

`python/hw_sim.py` asserts that the worst case convolution and fully connected magnitudes fit inside these widths, so an overflow fails the build rather than corrupting a score silently.

## Repository layout

```text
src/main/: Synthesizable RTL and quantized weight memories
src/sim/: Testbenches and simulation support files
python/: Training, quantization, vector generation, and analysis
python/vectors/: Committed stimulus and expected scores for the RTL testbench
.github/ : Continuous integration workflow
pyproject.toml, uv.lock, .python-version: Python dependency and interpreter pins
```

## Software stage

Dependencies are managed with [uv](https://docs.astral.sh/uv/). They are declared in `pyproject.toml` and pinned in `uv.lock`. Run every command from the repository root.

```powershell
uv sync
```

That creates `.venv` and installs the locked dependency set. `.python-version` pins the interpreter to 3.13, which uv downloads automatically if the machine does not already have it. The pin is required because TensorFlow does not yet publish wheels for 3.14.

`uv run` executes a script inside the project environment, so there is no environment to activate. The scripts are intended to run in the following order.

1. `uv run python/train.py` trains the float model for 5 epochs and writes `python/model.keras`.
2. `uv run python/quantize_export.py` quantizes the trained weights to 8 bit integers, writes the three memory files in `src/main`, and reports float accuracy, quantized accuracy, and argmax agreement.
3. `uv run python/gen_vectors.py` writes 200 test images and their expected 40 bit scores to `python/vectors`.
4. `uv run python/run_tests.py` evaluates both models on all 10000 test images and writes the analysis files in `python/results`.
5. `uv run python/plot_results.py` renders the per digit accuracy chart, the confusion matrix, and the top confusion pairs.
6. `uv run python/show_results.py` prints the summary, the confusion matrix, and the verification chain to the terminal.

`uv run python/check_vectors.py` is the consistency gate. It reloads the committed weight memories and vector files, recomputes every score with the integer reference model, and fails if any score differs. It depends only on NumPy, so it is declared in the `ci` dependency group and continuous integration runs it without installing TensorFlow.

To add or change a dependency, edit `pyproject.toml`, run `uv lock`, and commit the updated `uv.lock`. Continuous integration installs with `--frozen`, so a dependency change that is not locked fails the pull request instead of silently resolving to something else.

## Hardware stage

`src/main/cnn_pipeline.v` connects the stages into one streaming datapath. Pixels enter in raster order at one per clock, and the ten class scores appear on `out_scores` with `out_valid` asserted for a single cycle per image.

`zero_pad.v` inserts the border of zeros required for same padding and deasserts `in_ready` during border cycles, so the upstream source stalls instead of losing a pixel. `line_buffer.v` holds the previous `WINDOW-1` padded rows. `sliding_window_gen.v` assembles the 5 by 5 window from the buffered rows and the live pixel. `conv_block.v` multiplies the window against `conv_kernel.mem` for every filter. `relu.v` clamps negative accumulator values to zero. `max_pool.v` reduces each 2 by 2 block to its maximum, independently per channel, using a single row buffer. `fully_connected.v` accumulates 1568 products per class from `fc_weights.mem`, adds the bias from `fc_biases.mem`, and emits the score vector. `cnn_pipeline.v` is the top level and is parameterized by image size, window size, filter count, and class count.

Weight memories are loaded with `$readmemh` at elaboration. `conv_kernel.mem` holds 200 bytes ordered by filter, row, then column. `fc_weights.mem` holds 15680 bytes ordered by class, spatial position, then channel. `fc_biases.mem` holds 10 words of 32 bits, one per class.

The top level defaults to a 10 by 10 image with one filter so that the unit testbenches stay small. The MNIST testbench overrides the parameters to 28 by 28 with 8 filters.

## Verification

Each testbench covers one part of the datapath. `zero_pad_tb.v` checks the padding geometry and the ready handshake. `win_gen_tb.v` checks window contents and window valid timing. `relu_tb.sv` checks activation behavior on signed inputs. `max_pool_tb.v` checks pooling window selection and output cadence. `fully_connected_tb.v` checks accumulation, bias addition, and score framing. `cnn_pipeline_tb.v` exercises the full datapath on a small parameter set. `cnn_mnist_tb.v` streams 200 MNIST images through the pipeline and compares every score against `python/vectors/mnist_scores.hex`.

`cnn_mnist_tb.v` reports each mismatch by image and class, fails with `$fatal` if any score differs, and fails with `$fatal` if the pipeline does not produce 200 results within 300000 cycles. If the vector files are absent it prints a skip message and exits cleanly.

Every testbench must return a nonzero status through `$fatal` when a result is wrong. A testbench that only prints a message will let a functional failure pass the pull request check.

## Results

Measured on all 10000 MNIST test images, the float model reaches 0.9787 accuracy and the quantized integer model reaches 0.9788. The two models agree on the predicted class for 0.9994 of the test set. The Verilog pipeline matches the integer model bit exactly on the 200 image vector set.

`python/results` holds `summary.json`, the per class and confusion matrix CSV files, the misclassified image list, and three PNG charts. These are generated artifacts and are not tracked by Git.

## Continuous integration

GitHub Actions runs the `Verilog CI` workflow on every pull request, on pushes to `main` and `feature/**`, and on manual dispatch. The workflow has four jobs.

1. Discover testbenches builds a job matrix from every `*_tb.v` and `*_tb.sv` file under `src/sim`, and fails if none exist.
2. Lint and synth check runs Verilator lint with `--Wall` over all RTL, then a Yosys pass with `hierarchy -check` and `proc`.
3. Simulate compiles each discovered testbench with Icarus Verilog in `-g2012` mode and runs it as an independent matrix job, so one failure does not hide the others.
4. Python lint and model consistency installs the `ci` dependency group with `uv sync --only-group ci --frozen`, then runs `ruff check`, `ruff format --check`, and `python/check_vectors.py`.

Discovery is automatic. Adding an RTL file or a testbench requires no workflow edit.

## Adding RTL and tests

1. Place synthesizable `.v` and `.sv` files in `src/main`.
2. Place testbenches and simulation only files in `src/sim`.
3. Name each testbench `*_tb.v` or `*_tb.sv`.
4. Declare a module whose name matches the file name without its extension. For example, `src/sim/filter_tb.v` must declare `module filter_tb`.

If a change alters the trained model or the quantization, regenerate the weight memories and the vectors together, then run `uv run python/check_vectors.py` locally before pushing. A weight file that no longer matches the committed vectors fails continuous integration.

## Branch workflow

```powershell
git checkout -b feature/describe-your-change
git add .
git commit -m "Describe your change"
git push -u origin feature/describe-your-change
```

Open a pull request against `main`, wait for `Verilog CI` to pass, then merge. Administrators should configure a branch ruleset on `main` that requires a pull request and a successful `Verilog CI` check before merging.

## Generated files

Simulation executables, waveforms, `build/`, `src/sim_report/`, `.venv/`, and `python/results/` are ignored by Git. Do not commit generated files. The quantized memory files in `src/main`, the vector files in `python/vectors`, and `uv.lock` are intentionally tracked, because continuous integration verifies the RTL and the dependency set against them.
