# RV32I Regression Suite

Self-checking regression for the 5-stage RV32I processor (with branch predictor). Seven assembly
tests (A to G) are run one after another on the Icarus Verilog testbench. After each test the
register file and data memory are compared with a golden result, and PASS/FAIL is printed with
the test letter, followed by a summary with cycle counts.

## Contents

```
run_tests.ps1            Windows runner (PowerShell)
Makefile                 Linux runner (make + bash); same flow and same messages
```
`X` is the test letter A to G. Keep the `tests` folder next to the runner; the `_info.txt` files are
needed for the cycle and CPI report.

## The tests

| Test | What it checks | Words |
|------|----------------|-------|
| A | ALU ops, LUI/AUIPC, all loads and stores | 226 |
| B | All branches, JAL, JALR (JALR must clear bit 0 of its target) | 164 |
| C | Data hazards: forwarding, load-use, store/load dependencies | 122 |
| D | Control hazards: flush, wrong-path stores and register writes | 118 |
| E | Seeded random stress, heavy back-to-back dependencies | 225 |
| F | Branch predictor patterns (loops, nested loops, alternating, opposite neighbours) | 74 |
| G | Looped random stress, exercises a trained predictor next to loads/stores | 133 |

Every program is under 256 words (1 KB instruction memory), uses data base address 0, and ends in a
spin loop (`jal x0, .`) after writing `0x600D600D` to data address `0x1FC`. No ECALL, FENCE,
misaligned access or CSR is used.

## Requirements

| | Windows | Linux |
|--|---------|-------|
| Simulator | Icarus Verilog (`iverilog`, `vvp` in PATH) | Icarus Verilog (`iverilog`, `vvp` in PATH) |
| Runner | Windows PowerShell | `make`, `bash`, `awk`, `sed`, `diff` |

The processor needs a data RAM of at least 512 bytes starting at address 0, separate from the
instruction memory, and an instruction memory of at least 256 words.

## Running on Windows

1. Run
   ```
   powershell -ExecutionPolicy Bypass -File .\run_tests.ps1
   ```
   (`-ExecutionPolicy Bypass` is needed if your system blocks scripts.)

Options:

| Command | Effect |
|---------|--------|
| `... -File .\run_tests.ps1 -Tests C` | run only test C (or `-Tests A,D,G`) |
| `... -File .\run_tests.ps1 -Cycles 1200` | cycles per test (default 1000) |
| `... -File .\run_tests.ps1 -TB my_tb.sv -Top my_top` | different testbench file / top module |
| `... -File .\run_tests.ps1 -RtlSrcs a.sv,b.sv` | extra files on the compile line (normally not needed) |

## Running on Linux

1. Run:
   ```
   make
   ```

| Command | Effect |
|---------|--------|
| `make` | compile, then run all tests |
| `make test_C` | run only test C |
| `make TESTS="A D G"` | run a chosen set |
| `make CYCLES=1200` | cycles per test (default 1000) |
| `make TB=my_tb.sv TOP=my_top` | different testbench file / top module |
| `make clean` | remove `sim.vvp`, `inst.bin`, `results.txt`, `logs/`, `results/` |

A failing run ends with a `make: *** Error 1` line. That is only make reporting the non-zero exit status.

## What happens for each test

1. `results.txt` is deleted (so a stale file can never be compared).
2. `tests/testX_binary.bin` is copied to `inst.bin`, the file the testbench loads.
3. The simulation runs for the configured number of cycles (`+RUN_CYCLES`, default 1000).
   All programs end in a spin loop, so extra cycles do not change the results.
4. The testbench writes `results.txt`.
5. `results.txt` is compared with `tests/testX_expected.txt`, and PASS or FAIL is printed.
6. The next test starts. The same `inst.bin` and `results.txt` are reused.


## Output files

| File | Content |
|------|---------|
| `results.txt` | result of the test that ran last (overwritten per test) |
| `logs/testX_sim.log` | full console output of that test's simulation |
| `results/testX_result.txt` | kept copy of that test's `results.txt` |
| `results/testX_diff.txt` | written on failure; `<` = got, `>` = expected |

## Debugging a failure

* Open `results/testX_diff.txt`. A `>` line is an expected value your core did not produce, a `<`
  line is a value it produced that was not expected.
* Registers hold the final values; memory lines are word values at byte addresses. Signature words
  are stored at `0x80`, `0x84`, ... in the order listed in each test's assembly source.
* A missing end marker (`MEM 0x000001FC 0x600D600D`) means the program did not finish: the PC went
  somewhere unexpected. Look at the last `PC=` lines in `logs/testX_sim.log`.
* Test B checks that JALR clears bit 0 of its target, so it fails on a core that does not.