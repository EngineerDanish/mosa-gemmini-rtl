# mosa-gemmini-rtl

RTL implementation (SystemVerilog, Xilinx Vivado) of the architecture in:

A. Sharma, L. H. Krishna, B. Srinivasu, "High-Performance Gemmini-Based Matrix Multiplication Accelerator for Deep Learning Workloads," IEEE TVLSI, vol. 33, no. 12, Dec. 2025. DOI: 10.1109/TVLSI.2025.3605207

MS Computer Engineering project (Advanced Digital System Design), NUST College of E&ME.

## Approach

Built one module at a time. Each module is tested by hand in Vivado before the next one starts.

## Modules

| # | Module | Paper reference | Status |
|---|---|---|---|
| 1 | Proposed WS PE (`rtl/pe_ws_proposed.sv`) | Section III-A, Fig. 6, Algorithm 1 | In testing |

## Layout

- `rtl/` design sources
- `tb/` testbenches, one test per file
- `docs/` spec notes and design decisions
- `build/` Vivado project output (not tracked)
