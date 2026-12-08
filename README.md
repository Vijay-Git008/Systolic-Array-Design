# 3×3 Systolic Array Matrix Multiplication Accelerator

A **Verilog HDL implementation of a 3×3 systolic-array accelerator** for signed matrix multiplication. The design combines nine Processing Elements (PEs), an input feeder, an FSM-based control unit, and an output-capture stage into one top-level hardware module.

The aim is to demonstrate how a parallel multiply-accumulate datapath can be integrated with the control and data-management logic needed to operate it as a self-contained accelerator.

---

## Table of Contents

- [Project Overview](#project-overview)
- [Features](#features)
- [Architecture](#architecture)
- [How the Design Works](#how-the-design-works)
- [RTL Modules](#rtl-modules)
- [Data Format and Bus Mapping](#data-format-and-bus-mapping)
- [Example Matrix Multiplication](#example-matrix-multiplication)
- [Simulation and Verification](#simulation-and-verification)
- [Running the Project in Vivado](#running-the-project-in-vivado)
- [Design Parameters](#design-parameters)
- [Current Scope and Possible Improvements](#current-scope-and-possible-improvements)

---

## Project Overview

The accelerator calculates the product of two 3×3 matrices:

\[
C = A \times B
\]

Each output element is calculated as a dot product of one row of matrix **A** and one column of matrix **B**:

\[
C_{ij} = \sum_{k=0}^{2} A_{ik} \times B_{kj}
\]

Instead of calculating all nine output elements using one shared multiply-accumulate unit, the design uses **nine Processing Elements arranged in a 3×3 grid**. Each PE is responsible for one output element and performs multiply-accumulate (MAC) operations as operands move through the array.

The complete design accepts two packed matrix inputs and a `start` request. The input feeder arranges the operands into the required time-skewed streams, the systolic array performs the computation, the controller manages the operation, and the output-capture module packs the nine results into a single output bus.

### Design specifications

| Item | Implementation |
|---|---|
| Operation | 3×3 matrix multiplication |
| Matrix elements | Signed 8-bit values |
| Number of Processing Elements | 9 (3×3 array) |
| PE operation | Multiply and accumulate (MAC) |
| Product width | 16 bits |
| Accumulator width | 20-bit signed |
| Matrix A input width | 72 bits (9 × 8 bits) |
| Matrix B input width | 72 bits (9 × 8 bits) |
| Result output width | 180 bits (9 × 20 bits) |
| Data movement | A moves horizontally; B moves vertically |
| Control | Four-state finite state machine (FSM) |
| HDL | Verilog HDL |
| Simulation environment | AMD/Xilinx Vivado Simulator (XSim) |

> **Width note:** The RTL in this repository uses 20-bit accumulators and a 180-bit result bus. These widths are the ones reflected in the current PE, systolic-array, and output-capture interfaces.

---

## Features

- **Parallel computation:** Nine PEs calculate the nine output matrix elements in a spatially distributed datapath.
- **Signed arithmetic:** The datapath supports signed 8-bit matrix elements and signed accumulation.
- **Systolic data movement:** Matrix A operands propagate horizontally, while matrix B operands propagate vertically.
- **Automatic input scheduling:** The input feeder stores the packed matrices and generates the skewed streams required by the array.
- **FSM-based sequencing:** The control unit coordinates loading, feeding, and completion.
- **Result collection:** The output-capture module registers all nine PE accumulators in one 180-bit bus.
- **Top-level interface:** The `systolic_top` module provides a single interface for starting an operation, monitoring its status, and reading the result.

---

## Architecture

### 1. Complete system block diagram

The top module connects the control path and datapath. The control unit generates the sequencing signals; the input feeder supplies the operands; the systolic array computes the matrix product; and the output-capture module stores the final results.

```mermaid
flowchart LR
    EXT[External system / Testbench]
    CTRL[Control Unit\nFSM: IDLE → LOAD → COMPUTE → DONE]
    FEED[Input Feeder\nMatrix storage + skewing]
    ARRAY[3×3 Systolic Array\nNine Processing Elements]
    CAP[Output Capture\nNine 20-bit results → 180-bit bus]
    RESULT[ C_out\n180-bit result ]

    EXT -- "clk, reset, start" --> CTRL
    EXT -- "A_in[71:0], B_in[71:0]" --> FEED
    CTRL -- "load_en, feed_en" --> FEED
    CTRL -- "clear_acc / array reset" --> ARRAY
    FEED -- "A0–A2, B0–B2, valid_out" --> ARRAY
    ARRAY -- "C00–C22" --> CAP
    CTRL -- "done / capture_enable" --> CAP
    CAP --> RESULT
    CTRL -- "busy, done" --> EXT
```

### 2. Inside the systolic array

The nine Processing Elements form a 3×3 grid. A operands are forwarded from left to right, and B operands are forwarded from top to bottom. Each PE multiplies its current A and B operands and accumulates the product in its local accumulator.

```mermaid
flowchart TB
    subgraph ROW0[Row 0]
      direction LR
      A0[A0] --> PE00[PE00\nC00]
      PE00 --> PE01[PE01\nC01]
      PE01 --> PE02[PE02\nC02]
    end
    subgraph ROW1[Row 1]
      direction LR
      A1[A1] --> PE10[PE10\nC10]
      PE10 --> PE11[PE11\nC11]
      PE11 --> PE12[PE12\nC12]
    end
    subgraph ROW2[Row 2]
      direction LR
      A2[A2] --> PE20[PE20\nC20]
      PE20 --> PE21[PE21\nC21]
      PE21 --> PE22[PE22\nC22]
    end

    B0[B0] --> PE00
    PE00 --> PE10
    PE10 --> PE20

    B1[B1] --> PE01
    PE01 --> PE11
    PE11 --> PE21

    B2[B2] --> PE02
    PE02 --> PE12
    PE12 --> PE22
```

*The diagram shows the operand-forwarding structure conceptually. Each PE contains registered forwarding paths and a local accumulator; the input feeder supplies the time alignment needed for the matrix operation.*

### 3. Control-unit state flow

The control unit uses a four-state FSM to sequence an operation:

```mermaid
stateDiagram-v2
    [*] --> IDLE
    IDLE --> LOAD: start asserted
    LOAD --> COMPUTE: load phase complete
    COMPUTE --> DONE: compute count complete
    DONE --> LOAD: new start
    DONE --> DONE: waiting for next start
```

| State | Main purpose |
|---|---|
| `IDLE` | Waits for a `start` request. |
| `LOAD` | Enables the input feeder to store the matrices and requests the array to be cleared for the new operation. |
| `COMPUTE` | Enables input feeding while the systolic array processes the operands. |
| `DONE` | Indicates that the controller has completed its programmed operation sequence. |

The exact cycle timing depends on the controller counter and the registered timing of the feeder and PE datapath. See [Simulation and Verification](#simulation-and-verification) when checking the complete cycle-level behaviour.

---

## How the Design Works

The normal operation can be understood as the following sequence.

1. **Provide the matrices:** The external system or testbench places matrix A and matrix B on `A_in` and `B_in` and asserts `start`.
2. **Load:** The control unit enters `LOAD`. The input feeder stores the packed matrix data. The controller also asserts `clear_acc`; the top module combines this with the external reset to generate `array_reset`.
3. **Prepare operand streams:** During `COMPUTE`, the control unit asserts `feed_en`. The input feeder generates the row and column streams with the required skewing.
4. **Compute:** The feeder's `A0`, `A1`, `A2`, `B0`, `B1`, and `B2` outputs enter the systolic array. `valid_out` is connected to the array's `enable` input. Each PE performs a signed multiplication and, when enabled, adds the sign-extended product to its accumulator.
5. **Complete:** The control unit advances to `DONE` after its programmed compute count is complete and asserts `done`.
6. **Capture:** `done` is connected to the output-capture module's `capture_enable` input. The output-capture module registers the nine PE results into `C_out` on a rising clock edge when capture is enabled.
7. **Read the result:** The external system reads the packed 180-bit `C_out` bus.

### Processing Element operation

At a high level, each PE performs:

\[
Acc_{next} = Acc_{current} + (A \times B)
\]

The product of two signed 8-bit operands is 16 bits. The current PE RTL sign-extends that product to the 20-bit accumulator width before adding it to `Acc`.

The PE also forwards its A operand to the PE on its right and its B operand to the PE below it. The forwarding registers update on clock edges; the accumulator update is controlled by the PE's `enable` input.

---

## RTL Modules

The design is divided into six modules. Each module has a separate responsibility.

| RTL file | Module | Responsibility |
|---|---|---|
| `processing_element.v` | `processing_element` | Performs signed multiplication, accumulation, and operand forwarding. |
| `systolic_array.v` | `systolic_array` | Instantiates and interconnects the nine PEs in a 3×3 arrangement. |
| `input_feeder.v` | `input_feeder` | Stores the two matrices and generates the skewed A and B input streams. |
| `control_unit.v` | `control_unit` | Implements the FSM and generates load, clear, feed, busy, and done control signals. |
| `output_capture.v` | `output_capture` | Captures the nine 20-bit PE results and packs them into a 180-bit bus. |
| `systolic_top.v` | `systolic_top` | Instantiates and connects the complete accelerator. |

### Top-level ports

| Port | Direction | Width | Description |
|---|---|---:|---|
| `clk` | Input | 1 | Common system clock. |
| `reset` | Input | 1 | Synchronous system reset. |
| `start` | Input | 1 | Requests a matrix multiplication operation. |
| `A_in` | Input | 72 | Packed 3×3 matrix A; nine 8-bit elements. |
| `B_in` | Input | 72 | Packed 3×3 matrix B; nine 8-bit elements. |
| `busy` | Output | 1 | Indicates that the controller is in an active operation state. |
| `done` | Output | 1 | Indicates that the controller has reached its completion state. |
| `C_out` | Output | 180 | Packed result matrix; nine 20-bit elements. |

---

## Data Format and Bus Mapping

### Input matrix packing

Each 3×3 matrix contains nine signed 8-bit elements, so it is supplied as a 72-bit packed vector. The testbench example packs the elements in row-major order, with the last matrix element in the most significant byte and the first element in the least significant byte.

For this packing convention:

| Matrix element | Input bus slice |
|---|---|
| `A00` | `A_in[7:0]` |
| `A01` | `A_in[15:8]` |
| `A02` | `A_in[23:16]` |
| `A10` | `A_in[31:24]` |
| `A11` | `A_in[39:32]` |
| `A12` | `A_in[47:40]` |
| `A20` | `A_in[55:48]` |
| `A21` | `A_in[63:56]` |
| `A22` | `A_in[71:64]` |

The same byte ordering is used for `B_in`.

For example, the matrix

\[
A = \begin{bmatrix}1&2&3\\4&5&6\\7&8&9\end{bmatrix}
\]

is packed in Verilog as:

```verilog
A_in = {
    8'd9, 8'd8, 8'd7,
    8'd6, 8'd5, 8'd4,
    8'd3, 8'd2, 8'd1
};
```

The corresponding `B_in` assignment follows the same convention.

### Output bus mapping

The output-capture module concatenates the nine results in this order:

```verilog
C_out <= {
    C00, C01, C02,
    C10, C11, C12,
    C20, C21, C22
};
```

In a Verilog concatenation, the leftmost item occupies the most significant bits. The result mapping is therefore:

| Output element | `C_out` slice |
|---|---|
| `C00` | `C_out[179:160]` |
| `C01` | `C_out[159:140]` |
| `C02` | `C_out[139:120]` |
| `C10` | `C_out[119:100]` |
| `C11` | `C_out[99:80]` |
| `C12` | `C_out[79:60]` |
| `C20` | `C_out[59:40]` |
| `C21` | `C_out[39:20]` |
| `C22` | `C_out[19:0]` |

Each 20-bit slice contains the two's-complement bit pattern of its signed result. When extracting a slice for signed arithmetic in another Verilog module, interpret it as signed explicitly where required.

---

## Example Matrix Multiplication

For a simple demonstration, use the following matrices:

\[
A = \begin{bmatrix}1&2&3\\4&5&6\\7&8&9\end{bmatrix}
\qquad
B = \begin{bmatrix}1&2&3\\4&5&6\\7&8&9\end{bmatrix}
\]

The output is:

\[
C = A \times B =
\begin{bmatrix}
30&36&42\\
66&81&96\\
102&126&150
\end{bmatrix}
\]

For example, the first output element is calculated as:

\[
C_{00} = (1\times1) + (2\times4) + (3\times7) = 30
\]

The remaining eight PEs perform the corresponding row-by-column dot products.

**Expected result for this test case:**

```text
30   36   42
66   81   96
102  126  150
```

---

## Simulation and Verification

The design can be verified using a Verilog testbench in Vivado Simulator (XSim). The complete-system testbench should:

1. Generate the clock.
2. Apply reset.
3. Drive two packed 72-bit input matrices.
4. Assert `start` for the required request cycle.
5. Wait for `done` or the expected completion window.
6. Read and unpack `C_out`.
7. Compare all nine values with the expected matrix.

### Signals to inspect in the waveform

| Signal | What to verify |
|---|---|
| `clk` | Continuous clock transitions. |
| `reset` | Reset is applied before starting an operation. |
| `start` | A start request is applied. |
| `state` | FSM progresses through its states. |
| `load_en` | Input loading is enabled in the load phase. |
| `feed_en` | Input feeding is enabled during computation. |
| `valid_out` | Feeder indicates when its output stream is valid. |
| `busy` | Indicates the active operation. |
| `done` | Asserted when the controller reaches completion. |
| `C00`–`C22` | PE accumulators contain the expected results. |
| `C_out` | Captured 180-bit result is correct and stable. |

### Important timing checks

Because the feeder outputs and PE datapath are registered, verify signal alignment in the waveform rather than assuming that an asserted control signal affects every module on that same clock edge.

In particular:

- Confirm that the feeder's registered data and `valid_out` align with the systolic array's `enable` input.
- Confirm that the array has completed all required accumulations before the controller asserts `done`.
- `capture_enable` is connected to `done`. Since the output-capture module is also clocked, it samples the previously established value of `done` at a rising edge; the capture therefore occurs on the following rising edge after `done` first becomes asserted.
- Confirm that `clear_acc` resets the PE state before a new operation. In this implementation, `array_reset` is `reset | clear_acc`, and the PE reset clears its accumulator and forwarding registers.
- Test a second operation to ensure stale results do not carry over from the previous operation.

### Recommended additional test cases

- Positive-valued matrices.
- Matrices containing negative signed values.
- Zero matrix multiplied by another matrix.
- Identity matrix multiplied by a test matrix.
- Different matrices for consecutive operations.

A successful positive-number test is a useful first check, but signed and repeated-operation tests provide broader verification of the datapath and control logic.

---

## Running the Project in Vivado

The following is a general Vivado behavioral-simulation flow. Use the actual testbench filename and module name present in the repository.

1. Open **AMD/Xilinx Vivado** and create or open a project.
2. Add the six design RTL files as **Design Sources**:
   - `processing_element.v`
   - `systolic_array.v`
   - `input_feeder.v`
   - `control_unit.v`
   - `output_capture.v`
   - `systolic_top.v`
3. Add the complete-system testbench as a **Simulation Source**.
4. Set the testbench module as the simulation top (not `systolic_top`, when running the testbench).
5. Select **Run Simulation → Run Behavioral Simulation**.
6. Inspect the Tcl Console for the testbench result and open the waveform to examine the control and datapath signals.

If the repository contains separate testbenches for the standalone array and the integrated top module, run both:

- **Standalone array test:** checks the nine-PE systolic datapath with externally driven, time-skewed streams.
- **Complete-system test:** checks matrix loading, automatic input feeding, FSM sequencing, PE computation, output capture, and the top-level interface together.

---

## Design Parameters

| Parameter | Current value | Notes |
|---|---:|---|
| Matrix dimension | 3×3 | Fixed by the current array structure. |
| Input element width | 8 bits | Signed two's-complement values in the datapath. |
| Product width | 16 bits | Result of signed 8-bit × signed 8-bit multiplication. |
| Accumulator width | 20 bits | Used by each PE and by the output bus format. |
| Number of PEs | 9 | One PE per output matrix element. |
| Packed input width | 72 bits per matrix | Nine 8-bit elements. |
| Packed output width | 180 bits | Nine 20-bit results. |

---

## Current Scope and Possible Improvements

This repository contains the RTL for a fixed 3×3 matrix-multiplication accelerator and its module-level integration. Possible next steps include:

- Parameterising the array dimension and data widths.
- Adding per-PE or per-stream valid signals for more explicit pipeline control.
- Adding a `ready` or handshake interface for integration with a processor or bus.
- Expanding the testbench with signed, boundary-value, zero, identity, and repeated-operation tests.
- Running synthesis and reviewing resource utilisation, timing, and maximum operating frequency for a selected FPGA device.
- Connecting the accelerator to an external processor or memory interface for hardware demonstration.

**Implementation status:** The RTL is structured as a complete top-level accelerator and can be exercised in behavioral simulation. FPGA board implementation, timing closure, and measured performance should only be claimed after the relevant synthesis, implementation, and hardware tests have been run.

---

## Repository Structure

A suggested repository layout is:

```text
3x3-systolic-array-matrix-multiplication/
│
├── processing_element.v
├── systolic_array.v
├── input_feeder.v
├── control_unit.v
├── output_capture.v
├── systolic_top.v
│
├── tb_systolic_array.v       # Standalone array testbench, if included
├── tb_systolic_top.v         # Complete-system testbench, if included
│
└── README.md
```

Adjust the testbench filenames in this tree to match the files actually present in the repository.

---

## Key Takeaway

The nine Processing Elements provide the parallel multiply-accumulate computation. The input feeder automates operand scheduling, the FSM coordinates the operation, the output-capture module collects the completed results, and the top module integrates these blocks behind one interface.

**The result is a modular 3×3 systolic-array matrix multiplication accelerator implemented in Verilog HDL.**
