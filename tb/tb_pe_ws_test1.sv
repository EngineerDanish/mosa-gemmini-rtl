// ============================================================================
// tb_pe_ws_test1.sv
// Test 1: load a weight into C1, then compute with it
//
// What this test shows:
//   Cycle 1: V=1, P=1  -> B=5 is written into C1 at the clock edge.
//            The MAC uses C2 (still 0 after reset), so PE_out = 3*0 + 10 = 10
//   Cycle 2: V=0, P=0  -> MAC now uses C1 = 5, so PE_out = 3*5 + 10 = 25
//   Cycle 3: V=0, P=0, new A=4, D=2 -> PE_out = 4*5 + 2 = 22 (C1 is held)
//
// How to check (by hand):
//   1. Read the Tcl console: each line prints expected vs actual.
//   2. In the waveform, confirm c1 changes from 0 to 5 exactly at the rising
//      edge at the end of cycle 1, and that c2 stays 0 throughout.
// ============================================================================
`timescale 1ns/1ps

module tb_pe_ws_test1;

    logic               clk = 0;
    logic               rst_n;
    logic signed [7:0]  in_a, in_b;
    logic signed [31:0] in_d;
    logic               valid, propagate;
    logic signed [31:0] pe_out;
    logic signed [7:0]  out_a, out_b;

    pe_ws_proposed dut (.*);

    always #5 clk = ~clk;   // 10 ns period

    initial begin
        // Reset: both weight registers cleared to 0
        rst_n = 0; valid = 0; propagate = 0; in_a = 0; in_b = 0; in_d = 0;
        repeat (2) @(posedge clk);
        @(negedge clk) rst_n = 1;

        // ---- Cycle 1: load C1 = 5 (V=1, P=1), MAC uses C2 = 0 ----
        @(negedge clk);
        valid = 1; propagate = 1; in_a = 3; in_b = 5; in_d = 10;
        #1 $display("Cycle 1: V=1 P=1 A=3 B=5 D=10 | expected pe_out=10 | actual pe_out=%0d", pe_out);
        @(posedge clk);
        #1 $display("         after clock edge: expected c1=5 c2=0 | actual c1=%0d c2=%0d", dut.c1, dut.c2);

        // ---- Cycle 2: compute with C1 (V=0, P=0) ----
        @(negedge clk);
        valid = 0; propagate = 0; in_a = 3; in_b = 0; in_d = 10;
        #1 $display("Cycle 2: V=0 P=0 A=3 D=10     | expected pe_out=25 | actual pe_out=%0d", pe_out);
        @(posedge clk);

        // ---- Cycle 3: new activation, same weight ----
        @(negedge clk);
        valid = 0; propagate = 0; in_a = 4; in_b = 0; in_d = 2;
        #1 $display("Cycle 3: V=0 P=0 A=4 D=2      | expected pe_out=22 | actual pe_out=%0d", pe_out);
        $display("         out_a: expected 4 | actual %0d", out_a);
        @(posedge clk);
        #1 $display("         after clock edge: expected c1=5 c2=0 | actual c1=%0d c2=%0d", dut.c1, dut.c2);

        $finish;
    end

endmodule
