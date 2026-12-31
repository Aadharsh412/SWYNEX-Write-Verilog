//-----------------------------------------------------------------------------
// SWYNEX VLSI Design Internship - Task 02: Write Verilog
// Project      : Digital Controller (simulated project)
// Module       : digital_controller
//
// Description
// -----------
// Verilog implementation of the digital-controller logic specified in
// Task 01 (Specify Logic):
//
//     Y = (~reset) & enable & input_a & input_b
//
// The output is HIGH only when reset is LOW, enable is HIGH, and both
// data inputs are HIGH. Reset has the highest priority, followed by
// enable. This module keeps that combinational output (`output_y`) so it
// matches the Task 01 truth table exactly, and adds a small synchronous
// state machine plus a registered output (`output_y_reg`) to define the
// controller's state, timing, and reset behaviour for simulation.
//
// State machine
// -------------
//   STATE_RESET  : reset asserted; outputs forced LOW.
//   STATE_IDLE   : reset released, enable LOW; output forced LOW.
//   STATE_ACTIVE : reset released, enable HIGH; output follows A & B.
//
// Interface assumptions
// ---------------------
//   * All inputs are single-bit, binary (0/1) signals.
//   * reset is active-HIGH and asynchronous for the state/registered
//     output, and combinationally forces `output_y` LOW.
//   * enable is active-HIGH.
//   * Inputs are assumed stable around the rising clock edge when the
//     registered output is sampled (normal synchronous design practice).
//-----------------------------------------------------------------------------

`timescale 1ns / 1ps

module digital_controller (
    input  wire       clk,          // System clock (rising-edge active)
    input  wire       reset,        // Active-high reset, highest priority
    input  wire       enable,       // Active-high enable
    input  wire       input_a,      // First data input  (A)
    input  wire       input_b,      // Second data input (B)
    output wire       output_y,     // Combinational controller output (Y)
    output reg        output_y_reg, // output_y sampled on rising clk edge
    output reg  [1:0] state         // Current controller state
);

    // State encoding
    localparam [1:0] STATE_RESET  = 2'b00;
    localparam [1:0] STATE_IDLE   = 2'b01;
    localparam [1:0] STATE_ACTIVE = 2'b10;

    // Combinational core: exactly the Task 01 Boolean expression.
    // Y = R' . E . A . B   (minterm m7 of R,E,A,B)
    assign output_y = (~reset) & enable & input_a & input_b;

    // Synchronous state machine with asynchronous active-high reset.
    always @(posedge clk or posedge reset) begin
        if (reset) begin
            state        <= STATE_RESET;
            output_y_reg <= 1'b0;
        end else begin
            // Registered copy of the combinational result.
            output_y_reg <= output_y;

            if (!enable)
                state <= STATE_IDLE;
            else
                state <= STATE_ACTIVE;
        end
    end

endmodule
