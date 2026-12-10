// ============================================================================
// pe_ws_proposed.sv
// Proposed Gemmini PE with Weight Stationary (WS) dataflow
//
// Source: Sharma, Krishna, Srinivasu, "High-Performance Gemmini-Based Matrix
//         Multiplication Accelerator for Deep Learning Workloads",
//         IEEE TVLSI, vol. 33, no. 12, Dec. 2025.
//         Section III-A, Fig. 6, Algorithm 1.
//
// What the paper specifies (Algorithm 1):
//   Inputs : A (activation), B (weight), D (partial sum from PE above)
//   Control: V (valid), P (propagate)
//   Regs   : C1, C2 (two weight registers, double buffering)
//   Outputs: PE_out, Out_A, Out_B
//
//     V P | MAC weight | register load | Out_B
//     0 0 |    C1      |      none     |  C2
//     0 1 |    C2      |      none     |  C1
//     1 0 |    C1      |    C2 <- B    |  C2
//     1 1 |    C2      |    C1 <- B    |  C1
//   In all cases: PE_out = A x weight + D,  Out_A = A
//
//   One shared MAC unit (paper's change vs. the two-MAC Gemmini PE), and the
//   register-load muxes are driven by AND gates: C1 load = V.P, C2 load = V.P'.
//
// Our design decisions (NOT specified by the paper, documented here):
//   1. Bit widths: the paper does not state them for the WS PE (Table IX has
//      none). Defaults below follow Gemmini's defaults: 8-bit signed
//      activation and weight, 32-bit signed partial sum. All parameterised.
//   2. Timing: only C1 and C2 are clocked. PE_out, Out_A and Out_B are
//      combinational, matching Algorithm 1 where they are produced in the
//      same cycle. Pipeline registers between PEs will be added at the
//      array (mesh) level, as in Gemmini. Fig. 6's optional pipeline cut
//      is not implemented here.
//   3. Out_B shows the register value BEFORE this cycle's load (the
//      register's current output). Algorithm 1 does not state this.
//   4. Multiplier: plain '*' for now. The compressor-based multiplier
//      (Section IV) will replace it after this PE is verified.
//   5. Overflow: PE_out wraps on 32-bit overflow (two's complement), no
//      saturation. The paper does not specify overflow handling.
// ============================================================================

module pe_ws_proposed #(
    parameter int A_W = 8,    // activation width
    parameter int B_W = 8,    // weight width
    parameter int D_W = 32    // partial-sum width
) (
    input  logic                  clk,
    input  logic                  rst_n,      // active-low synchronous reset

    input  logic signed [A_W-1:0] in_a,       // A: activation (from left)
    input  logic signed [B_W-1:0] in_b,       // B: weight to preload (from above)
    input  logic signed [D_W-1:0] in_d,       // D: partial sum (from above)

    input  logic                  valid,      // V: new weight present on in_b
    input  logic                  propagate,  // P: 0 -> use C1, 1 -> use C2

    output logic signed [D_W-1:0] pe_out,     // A x weight + D (to PE below)
    output logic signed [A_W-1:0] out_a,      // A forwarded (to PE on right)
    output logic signed [B_W-1:0] out_b       // idle weight forwarded (to PE below)
);

    // ------------------------------------------------------------------
    // Weight registers (double buffer)
    // ------------------------------------------------------------------
    logic signed [B_W-1:0] c1, c2;

    // Load enables: the paper's AND-gate replacement of the cascaded muxes
    logic load_c1, load_c2;
    assign load_c1 = valid &  propagate;   // V . P
    assign load_c2 = valid & ~propagate;   // V . P'

    always_ff @(posedge clk) begin
        if (!rst_n) begin
            c1 <= '0;
            c2 <= '0;
        end else begin
            if (load_c1) c1 <= in_b;
            if (load_c2) c2 <= in_b;
        end
    end

    // ------------------------------------------------------------------
    // Single shared MAC unit
    // ------------------------------------------------------------------
    logic signed [B_W-1:0]     w_active;   // weight selected for this cycle
    logic signed [A_W+B_W-1:0] product;

    assign w_active = propagate ? c2 : c1;
    assign product  = in_a * w_active;     // to be replaced by compressor multiplier
    assign pe_out   = product + in_d;      // product sign-extends to D_W

    // ------------------------------------------------------------------
    // Forwarding
    // ------------------------------------------------------------------
    assign out_a = in_a;
    assign out_b = propagate ? c1 : c2;    // the register NOT in use

endmodule
