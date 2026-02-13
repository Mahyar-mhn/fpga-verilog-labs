`timescale 1ns / 1ps
// ============================================================
// FIFO using ONLY two stacks (StackA and StackB)
// Pure Verilog (no typedef/enum/logic) -> exam/simulator friendly
//
// Behavior:
//  - Write: push into StackA (input stack)
//  - Read : pop from StackB (output stack)
//  - If rd_en when StackB empty and StackA not empty -> transfer all
//    elements from StackA to StackB (one element per cycle) then read.
//
// Assumed Stack interface (must match your StackA/StackB modules):
//   module StackA #(parameter WIDTH=8, DEPTH=16) (
//     input clk, input rst_n,
//     input push, input pop,
//     input  [WIDTH-1:0] din,
//     output [WIDTH-1:0] dout,   // top element (combinational)
//     output empty, output full
//   );
//   Same for StackB.
//
// Notes:
//  - All synchronous to clk.
//  - No gated clocks.
//  - During transfer (XFER), this FIFO stalls wr/rd for simplicity+correctness.
// ============================================================

module fifo_two_stacks #(
    parameter WIDTH = 8,
    parameter DEPTH = 16
)(
    input  wire             clk,
    input  wire             rst_n,   // active-low reset

    input  wire             wr_en,
    input  wire             rd_en,
    input  wire [WIDTH-1:0] din,

    output reg  [WIDTH-1:0] dout,
    output reg              dout_valid,

    output wire             full,
    output wire             empty
);

    // -------------------------
    // Stack control regs
    // -------------------------
    reg             a_push, a_pop;
    reg             b_push, b_pop;
    reg [WIDTH-1:0] b_din;

    // Stack status/data wires
    wire [WIDTH-1:0] a_dout, b_dout;
    wire             a_empty, a_full;
    wire             b_empty, b_full;

    // -------------------------
    // Instantiate stacks (must exist in your project)
    // -------------------------
    StackA #(.WIDTH(WIDTH), .DEPTH(DEPTH)) u_stackA (
        .clk  (clk),
        .rst_n(rst_n),
        .push (a_push),
        .pop  (a_pop),
        .din  (din),
        .dout (a_dout),
        .empty(a_empty),
        .full (a_full)
    );

    StackB #(.WIDTH(WIDTH), .DEPTH(DEPTH)) u_stackB (
        .clk  (clk),
        .rst_n(rst_n),
        .push (b_push),
        .pop  (b_pop),
        .din  (b_din),
        .dout (b_dout),
        .empty(b_empty),
        .full (b_full)
    );

    // -------------------------
    // FSM state (pure Verilog)
    // -------------------------
    localparam IDLE = 1'b0;
    localparam XFER = 1'b1;

    reg state;
    reg state_next;

    // -------------------------
    // Status outputs
    // -------------------------
    // Simple + safe:
    // - Stall operations during XFER, so advertise full=1 during XFER
    // - Empty only when both stacks empty and not transferring
    assign full  = (state == XFER) ? 1'b1 : a_full;
    assign empty = (state == IDLE) && a_empty && b_empty;

    // -------------------------
    // Next-state and control generation (combinational)
    // -------------------------
    always @(*) begin
        // defaults (hold)
        a_push     = 1'b0;
        a_pop      = 1'b0;
        b_push     = 1'b0;
        b_pop      = 1'b0;
        b_din      = a_dout;
        state_next = state;

        if (state == IDLE) begin
            // WRITE: push into StackA if not full
            if (wr_en && !a_full) begin
                a_push = 1'b1;
            end

            // READ behavior
            if (rd_en) begin
                if (!b_empty) begin
                    // Pop from StackB (output stack)
                    b_pop = 1'b1;
                end else if (!a_empty) begin
                    // Need transfer from A->B first
                    state_next = XFER;
                end
                // else both empty: do nothing
            end
        end else begin
            // XFER: move one element per cycle from A to B
            // (pop A, push into B)
            if (!a_empty) begin
                if (!b_full) begin
                    a_pop  = 1'b1;
                    b_push = 1'b1;
                    b_din  = a_dout;
                end
            end else begin
                // finished transfer
                state_next = IDLE;
            end
        end
    end

    // -------------------------
    // Sequential: update state + generate dout/dout_valid
    // -------------------------
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state      <= IDLE;
            dout       <= {WIDTH{1'b0}};
            dout_valid <= 1'b0;
        end else begin
            state <= state_next;

            // default each clock
            dout_valid <= 1'b0;

            // Provide output when a read actually pops from StackB in IDLE
            // b_dout is the "top" before pop (typical stack behavior)
            if (state == IDLE) begin
                if (rd_en && !b_empty) begin
                    dout       <= b_dout;
                    dout_valid <= 1'b1;
                end
            end
        end
    end

endmodule

