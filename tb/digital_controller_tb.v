//-----------------------------------------------------------------------------
// SWYNEX VLSI Design Internship - Task 02: Write Verilog
// Testbench for digital_controller
//
// Verification strategy
// ---------------------
//   1. Exhaustive combinational check: all 16 combinations of
//      {reset, enable, input_a, input_b} from practice-data.csv are
//      applied and output_y is compared with the expected value
//      Y = (~reset) & enable & input_a & input_b.
//   2. Directed sequential checks: reset priority, enable gating,
//      normal ON condition, and the registered output / state after
//      rising clock edges.
//   3. Corner cases: reset asserted while output is HIGH, enable
//      dropped while output is HIGH, and inputs toggling while disabled.
//
// Run with Icarus Verilog:
//   iverilog -o sim.out rtl/digital_controller.v tb/digital_controller_tb.v
//   vvp sim.out
//-----------------------------------------------------------------------------

`timescale 1ns / 1ps

module digital_controller_tb;

    reg        clk;
    reg        reset;
    reg        enable;
    reg        input_a;
    reg        input_b;
    wire       output_y;
    wire       output_y_reg;
    wire [1:0] state;

    integer i;
    integer errors;
    integer checks;
    reg     expected;

    digital_controller dut (
        .clk          (clk),
        .reset        (reset),
        .enable       (enable),
        .input_a      (input_a),
        .input_b      (input_b),
        .output_y     (output_y),
        .output_y_reg (output_y_reg),
        .state        (state)
    );

    // 100 MHz clock (10 ns period)
    initial clk = 1'b0;
    always #5 clk = ~clk;

    task check_output;
        input expected_y;
        input [8*32-1:0] label;
        begin
            checks = checks + 1;
            if (output_y !== expected_y) begin
                errors = errors + 1;
                $display("FAIL %0s: reset=%b enable=%b A=%b B=%b expected Y=%b got Y=%b",
                         label, reset, enable, input_a, input_b,
                         expected_y, output_y);
            end else begin
                $display("PASS %0s: reset=%b enable=%b A=%b B=%b Y=%b state=%b",
                         label, reset, enable, input_a, input_b,
                         output_y, state);
            end
        end
    endtask

    initial begin
        $dumpfile("digital_controller_tb.vcd");
        $dumpvars(0, digital_controller_tb);

        errors  = 0;
        checks  = 0;
        reset   = 1'b1;
        enable  = 1'b0;
        input_a = 1'b0;
        input_b = 1'b0;

        $display("=== Exhaustive truth-table check (16 cases, practice-data.csv) ===");
        for (i = 0; i < 16; i = i + 1) begin
            {reset, enable, input_a, input_b} = i[3:0];
            #10;
            expected = (~reset) & enable & input_a & input_b;
            check_output(expected, "truth-table");
        end

        $display("=== Directed sequential / corner-case checks ===");

        // Normal ON condition, then sample the registered output.
        reset = 0; enable = 1; input_a = 1; input_b = 1;
        #10 check_output(1'b1, "normal-on");
        @(posedge clk); #1;
        checks = checks + 1;
        if (output_y_reg !== 1'b1 || state !== 2'b10) begin
            errors = errors + 1;
            $display("FAIL registered-active: Y_reg=%b state=%b", output_y_reg, state);
        end else
            $display("PASS registered-active: Y_reg=%b state=%b", output_y_reg, state);

        // Reset asserted while output is HIGH: reset must win immediately.
        reset = 1;
        #10 check_output(1'b0, "reset-priority");
        @(posedge clk); #1;
        checks = checks + 1;
        if (output_y_reg !== 1'b0 || state !== 2'b00) begin
            errors = errors + 1;
            $display("FAIL registered-reset: Y_reg=%b state=%b", output_y_reg, state);
        end else
            $display("PASS registered-reset: Y_reg=%b state=%b", output_y_reg, state);

        // Enable dropped while inputs are HIGH: output must go LOW.
        reset = 0; enable = 0; input_a = 1; input_b = 1;
        #10 check_output(1'b0, "enable-gating");
        @(posedge clk); #1;
        checks = checks + 1;
        if (output_y_reg !== 1'b0 || state !== 2'b01) begin
            errors = errors + 1;
            $display("FAIL registered-idle: Y_reg=%b state=%b", output_y_reg, state);
        end else
            $display("PASS registered-idle: Y_reg=%b state=%b", output_y_reg, state);

        // One input LOW while enabled: output must stay LOW.
        enable = 1; input_a = 1; input_b = 0;
        #10 check_output(1'b0, "input-b-low");
        input_a = 0; input_b = 1;
        #10 check_output(1'b0, "input-a-low");

        $display("=== Summary: %0d checks, %0d errors ===", checks, errors);
        if (errors == 0)
            $display("ALL TESTS PASSED");
        else
            $display("TESTS FAILED");

        $finish;
    end

endmodule
