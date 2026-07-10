# CNN Project

Verilog implementation and verification project for a CNN pipeline.

## Project structure

```text
src/
main/ Synthesizable Verilog or SystemVerilog RTL
sim/  Testbenches and simulation-only support files
```

Place every synthesizable `.v` or `.sv` file in `src/main`. Place testbenches and simulation support files in `src/sim`.

## Add RTL and tests

1. Add or update RTL files in `src/main`.
2. Add a testbench in `src/sim` for every behavior that needs verification.
3. Name each testbench `*_tb.v` or `*_tb.sv`.
4. Use the same module name as the testbench file name without its extension.

For example, `src/sim/filter_tb.v` must declare `module filter_tb`.

The verification workflow automatically finds every RTL source file and every testbench that follows this naming convention. No CI workflow edits are needed when files are added.

## Commit and create a pull request

1. Create a branch:

```powershell
git checkout -b feature/describe-your-change
```

1. Add your RTL and testbench files.
1. Commit the changes:

```powershell
git add .
git commit -m "Describe your change"
```

1. Push the branch:

```powershell
git push -u origin feature/describe-your-change
```

1. Open a pull request on GitHub with `main` as the target branch.
1. Wait for **Verilog CI** to pass, then merge.

## Continuous integration

GitHub Actions runs automatically for every pull request and every push to `main`. It performs the following checks:

- Discovers all RTL files in `src/main`.
- Discovers every `*_tb.v` and `*_tb.sv` testbench in `src/sim`.
- Runs Verilator lint on RTL.
- Runs a Yosys synthesis and hierarchy check.
- Compiles every discovered testbench with Icarus Verilog.
- Runs every compiled testbench independently.

A testbench must report a nonzero failure status, such as through `$fatal`, when an expected result is incorrect. This ensures a functional simulation failure also fails the pull request check.

No local hook or manual verification command is required. GitHub Actions performs the checks after the branch is pushed or a pull request is opened.

## Generated files

Simulation executables, waveforms, build files, and `src/sim_report` outputs are ignored by Git. Do not add generated files to commits.

## Protect main

Repository administrators should configure a GitHub branch rule or ruleset for `main` that requires pull requests and successful **Verilog CI** checks before merging.
