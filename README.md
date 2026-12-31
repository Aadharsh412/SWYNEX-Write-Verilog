# SWYNEX VLSI Internship – Task 02: Write Verilog

## 1. Project Overview

- Organization: SWYNEX Technologies
- Domain: VLSI Design
- Task: 02 – Write Verilog
- Project: Digital Controller (simulated project)

This task implements the digital-controller logic specified in Task 01
(Specify Logic) as a small, synthesizable Verilog module, defines its
state-machine behaviour, timing relationships and reset conditions, and
validates it with a self-checking testbench using the supplied synthetic
practice data.

## 2. Objective

- Write Verilog for a digital controller and its interface as a simulated design.
- Define state-machine behaviour, timing relationships, and reset conditions.
- Record interface assumptions and how reset is handled.
- Explain the verification strategy, corner cases, and expected waveforms
  in a short technical report.

## 3. Tools Used

- Icarus Verilog (`iverilog` / `vvp`) – open-source Verilog compiler and simulator
- GTKWave-compatible VCD waveform output from the testbench
- Plain-text editor for RTL, testbench, and documentation

## 4. Design Specification

The controller output is HIGH only when all of the following are true:

- Reset = 0
- Enable = 1
- Input A = 1
- Input B = 1

Boolean expression (from Task 01):

```
Y = R' · E · A · B        Y(R,E,A,B) = Σm(7)
```

### Interface

| Signal         | Direction | Width | Description                                             |
|----------------|-----------|-------|---------------------------------------------------------|
| `clk`          | input     | 1     | System clock, rising-edge active                        |
| `reset`        | input     | 1     | Active-high reset, highest priority                     |
| `enable`       | input     | 1     | Active-high enable                                      |
| `input_a`      | input     | 1     | First data input (A)                                    |
| `input_b`      | input     | 1     | Second data input (B)                                   |
| `output_y`     | output    | 1     | Combinational controller output (Y)                     |
| `output_y_reg` | output    | 1     | `output_y` sampled on the rising clock edge             |
| `state`        | output    | 2     | Current controller state (see state machine below)      |

### Assumptions and decisions

- All inputs are single-bit binary values (0 or 1), matching the supplied
  synthetic `practice-data.csv`. Missing or non-binary values are rejected
  at the data-validation level, as documented in Task 01; they are not
  valid RTL inputs.
- `reset` is **active-high** with the highest priority: whenever
  `reset = 1`, `output_y` is forced LOW combinationally, and the state
  machine and registered output are cleared asynchronously.
- `enable` is **active-high** with the next priority: when `enable = 0`,
  the output is forced LOW regardless of A and B.
- The combinational output `output_y` is kept so the design matches the
  Task 01 truth table exactly, with no clock latency. A registered copy,
  `output_y_reg`, is provided for synchronous downstream logic.
- Inputs are assumed stable around the rising clock edge when
  `output_y_reg` is sampled (normal synchronous design practice; setup/hold
  timing of a physical implementation is out of scope for this simulated
  project).
- Only supplied/synthetic inputs are used. No credentials or personal
  information are included in any file.

## 5. State Machine

| State          | Encoding | Meaning                                   | `output_y`        |
|----------------|----------|-------------------------------------------|-------------------|
| `STATE_RESET`  | `2'b00`  | Reset asserted                            | forced 0          |
| `STATE_IDLE`   | `2'b01`  | Reset released, enable LOW                | forced 0          |
| `STATE_ACTIVE` | `2'b10`  | Reset released, enable HIGH               | `input_a & input_b` |

Transitions are evaluated on the rising edge of `clk`, except reset,
which is asynchronous:

- `reset = 1` (any time) → `STATE_RESET`, `output_y_reg = 0`
- `reset = 0`, `enable = 0` at rising edge → `STATE_IDLE`
- `reset = 0`, `enable = 1` at rising edge → `STATE_ACTIVE`

## 6. Timing Relationships

- `output_y` responds combinationally to `reset`, `enable`, `input_a`,
  and `input_b` (gate-delay only in a physical implementation; zero-delay
  in RTL simulation).
- `output_y_reg` and `state` update on the rising edge of `clk`, one
  cycle after the inputs that caused them, except when `reset` is
  asserted, which clears them immediately (asynchronous reset).
- The testbench uses a 10 ns clock period (100 MHz) purely as a
  simulation timebase; no physical clock frequency is claimed.

## 7. Repository Structure

```
SWYNEX-Write-Verilog/
├── README.md                              <- this report
├── 03_Output/
│   ├── digital_controller.v               <- synthesizable Verilog source
│   ├── digital_controller_tb.v            <- self-checking testbench
│   ├── practice-data.csv                  <- supplied synthetic input data
│   └── Validation_Results.csv             <- expected vs observed results
└── 04_Evidence/
    ├── Verilog_Code.svg                   <- Verilog RTL code (image)
    ├── Waveform.svg                       <- waveform diagram
    ├── Validation_Output.svg              <- testbench PASS output (image)
    ├── Simulation_Log.txt                 <- simulator output (evidence)
    └── digital_controller_tb.vcd          <- waveform dump from simulation
```

## 8. Original-to-Output Workflow

1. Reviewed the Task 02 brief, learning guide, and submission checklist.
2. Used the supplied synthetic `practice-data.csv` (16 input combinations
   with expected outputs) as the golden reference, consistent with the
   Task 01 truth table.
3. Wrote the synthesizable RTL in `03_Output/digital_controller.v`, recording
   interface, reset, and state-machine decisions in the file header.
4. Wrote a self-checking testbench in `03_Output/digital_controller_tb.v` that
   applies all 16 truth-table cases plus directed sequential and
   corner-case checks, and dumps a VCD waveform.
5. Compiled and simulated with Icarus Verilog (commands below) and saved
   the simulator output as validation evidence.
6. Recorded expected vs observed results in
   `03_Output/Validation_Results.csv`.

## 9. How to Reproduce

```bash
iverilog -o sim.out 03_Output/digital_controller.v 03_Output/digital_controller_tb.v
vvp sim.out
```

The testbench prints a PASS/FAIL line for every check, a summary, and
`ALL TESTS PASSED` when every check succeeds. It also writes
`digital_controller_tb.vcd`, which can be opened in GTKWave.

## 10. Verification Strategy and Corner Cases

- **Exhaustive truth-table check:** all 16 combinations of
  `{reset, enable, input_a, input_b}` are applied and `output_y` is
  compared against `practice-data.csv`. Only case T08
  (`reset=0, enable=1, A=1, B=1`) may produce `Y=1`.
- **Normal input:** `reset=0, enable=1, A=1, B=1` → `Y=1`, state becomes
  `STATE_ACTIVE` and `output_y_reg=1` after the next rising edge.
- **Reset priority (corner case):** asserting `reset` while `Y=1` forces
  `Y=0` immediately, without waiting for a clock edge.
- **Enable gating (corner case):** dropping `enable` while `A=B=1` forces
  `Y=0` and returns the controller to `STATE_IDLE`.
- **Single-input-low cases:** `A=1, B=0` and `A=0, B=1` with enable HIGH
  both keep `Y=0`.
- **Missing / constraint-violation inputs:** blank or non-binary values
  (for example `2`) are invalid at the data level and are rejected during
  spreadsheet/data validation, as in Task 01; the RTL contract only
  defines behaviour for binary inputs.

### Expected waveform behaviour

- `output_y` is HIGH only during the window where `reset=0`,
  `enable=1`, and `A=B=1` at the same time.
- `output_y_reg` follows `output_y` delayed to the next rising clock
  edge, and drops immediately when reset is asserted.
- `state` reads `00` in reset, `01` while disabled, and `10` while
  enabled. See `04_Evidence/Waveform.svg` for the expected waveform diagram
  and `04_Evidence/Simulation_Log.txt` for the observed simulator output.

## 11. Validation Results

See `03_Output/Validation_Results.csv` for the case-by-case expected vs
observed results and `04_Evidence/Simulation_Log.txt` for the raw simulator
evidence. Summary: **24 checks, 0 errors — ALL TESTS PASSED** in Icarus Verilog
simulation (16 truth-table cases plus 8 directed sequential/corner-case
checks).

## 12. Limitations

- Simulated project using synthetic practice data; no physical hardware
  implementation, place-and-route, or timing closure is performed.
- Propagation delay, setup/hold times, and metastability are not modelled
  in RTL simulation.
- The controller implements the single specified logic function; wider
  datapaths, handshaking protocols, and error reporting are out of scope.
- Detailed testbench simulation and waveform analysis are expanded in
  Task 03, and timing/result documentation in Task 04.

## 13. Learning Outcomes

- Writing synthesizable Verilog from a Boolean specification.
- Defining a controller interface, state machine, and reset strategy.
- Building a self-checking testbench with exhaustive and corner-case checks.
- Using open-source simulation tools (Icarus Verilog) and VCD waveforms.
- Documenting assumptions, decisions, and limitations for reproducibility.

## 14. Conclusion

The digital controller specified in Task 01 has been implemented in
Verilog as a small synthesizable module with a defined interface, state
machine, timing behaviour, and active-high asynchronous reset. The
self-checking testbench validates the design against all 16 supplied
practice-data cases plus directed corner cases, providing the foundation
for testbench simulation in Task 03.
