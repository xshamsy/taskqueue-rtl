# TaskQueue RTL

Synthesizable VHDL memory controller managing a priority-ordered task queue in external RAM.  
Scored full marks (`30L/30`) for area, timing closure, and verification — *Digital Logic Design* (2025/2026), Politecnico di Milano.

### Problem Overview

- External RAM layout: address `0` stores the current task count; addresses `1–63` store tasks sorted by priority
- 8-bit task encoding: `ID_TASK` (6-bit, unique, non-zero → max 63 tasks) + `PRIORITY` (2-bit, `"00"` highest to `"11"` lowest)
- 4-phase `START-DONE` handshake protocol and asynchronous active-high reset (`i_rst`)
- Supported operations (`i_op`):
  - `00` — **Priority decay:** increments priority value of all tasks by 1 (saturating at `"11"`)
  - `01` — **Pop head:** extracts the highest-priority task (`o_task_id`), shifts remaining entries left, decrements count (returns `0` if empty)
  - `10` — **Insert task:** inserts a new task after existing tasks of equal priority, preserving sorted order (no-op if queue is full at 63)
  - `11` — **Clear queue:** resets address `0` to `0x00` in a single write
- Full report & specification: [`docs/report.pdf`](docs/report.pdf) · [`docs/specifications.pdf`](docs/specifications.pdf)

### Architecture

Standard IEEE libraries only (`ieee.std_logic_1164`, `ieee.numeric_std`).

- **Mealy FSM (9 states):** Control unit (`INIT_MEM`, `IDLE`, `EXECUTE`, `SET_NUM_ELEMS`, `RESET_CNT`, `READ`, `WRITE`, `WAIT_DONE`, `DONE`) handling handshake, operation decoding, and RAM control (`o_mem_en`, `o_mem_we`).
- **Shared `READ`/`WRITE` datapath:** Operations `00`, `01`, and `10` share a centralized sequential scan loop instead of duplicating per-operation state branches; `11` bypasses the counter directly.
- **16-bit Bidirectional Counter:** Dedicated address generator computing start/target bounds and scan direction (forward for `00`/`01`, backward for `10`), signaling termination via `o_limit_reached`.
- **Input sampling & async reset:** Samples `i_op`, `i_task_id`, and `i_task_priority` into internal registers (`op_buffer`, `task_to_add`) upon `i_start` assertion to decouple from unstable inputs. Asserting `i_rst` immediately forces `INIT_MEM`, clearing internal registers and writing `0x00` to address `0` while holding `o_done = '1'`.

### Synthesis Results

Target: Xilinx Vivado post-synthesis functional simulation (`20 ns` clock constraint).

| Metric | Used | Available | Utilization |
| :--- | :---: | :---: | :---: |
| **Slice LUTs** (Logic) | 132 | 134,600 | 0.10% |
| **Slice Registers** (Flip-Flops) | 49 | 269,200 | 0.02% |
| **Latches** | 0 | 269,200 | 0.00% |
| **F7 / F8 Muxes** | 0 | 100,950 | 0.00% |
| **Timing Slack (MET)** | **+14.367 ns** | 20.000 ns period | — |

### Simulation & Verification

Verified via behavioral and post-synthesis functional simulations in Vivado and GHDL across nominal flows and edge cases:
- `START-DONE` handshake timing and back-to-back operations
- Insertion attempt on a full queue (64th task ignored without memory corruption)
- Extraction from an empty queue (`o_task_id = 000000`, memory untouched)
- Asynchronous reset asserted mid-`READ`/memory access

Run a single testbench with GHDL + GTKWave:

```bash
ghdl -a src/project_reti_logiche.vhd tb/tb2526.vhd
ghdl -e tb2526
ghdl -r tb2526 --wave=wave.ghw
gtkwave wave.ghw
```

Run all testbenches:

```bash
ghdl -a src/project_reti_logiche.vhd
for tb in tb/*.vhd; do
  name=$(basename "$tb" .vhd)
  ghdl -a "$tb" && ghdl -e "$name" && ghdl -r "$name"
done
```

### Tech Stack

VHDL, Xilinx Vivado, GHDL, GTKWave
