`timescale 1ns / 1ps

// ============================================================
// Generic synchronous stack + wrappers StackA and StackB
// - push/pop synchronous to clk
// - dout is combinational "top of stack" (mem[sp-1])
// - full/empty flags
// - simultaneous push+pop: replaces the top element with din
//   (sp stays same), which is a common clean behavior.
// ============================================================

module StackGeneric #(
    parameter WIDTH = 8,
    parameter DEPTH = 16
)(
    input  wire             clk,
    input  wire             rst_n,   // active-low
    input  wire             push,
    input  wire             pop,
    input  wire [WIDTH-1:0] din,
    output wire [WIDTH-1:0] dout,
    output wire             empty,
    output wire             full
);

    reg [WIDTH-1:0] mem [0:DEPTH-1];
    reg [$clog2(DEPTH+1)-1:0] sp; // stack pointer = number of items (0..DEPTH)

    assign empty = (sp == 0);
    assign full  = (sp == DEPTH);

    // top of stack (combinational)
    assign dout  = (sp != 0) ? mem[sp-1] : {WIDTH{1'b0}};

    wire push_ok = push && !full;
    wire pop_ok  = pop  && !empty;

    integer i;
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            sp <= 0;
            // optional: clear memory (not required for synthesis)
            // for (i = 0; i < DEPTH; i = i + 1) mem[i] <= 0;
        end else begin
            case ({push_ok, pop_ok})
                2'b10: begin
                    // push only
                    mem[sp] <= din;
                    sp <= sp + 1;
                end
                2'b01: begin
                    // pop only
                    sp <= sp - 1;
                end
                2'b11: begin
                    // push and pop same cycle -> replace top element
                    // (sp unchanged)
                    mem[sp-1] <= din;
                    sp <= sp;
                end
                default: begin
                    sp <= sp;
                end
            endcase
        end
    end

endmodule


// Wrapper with required name StackA
module StackA #(
    parameter WIDTH = 8,
    parameter DEPTH = 16
)(
    input  wire             clk,
    input  wire             rst_n,
    input  wire             push,
    input  wire             pop,
    input  wire [WIDTH-1:0] din,
    output wire [WIDTH-1:0] dout,
    output wire             empty,
    output wire             full
);
    StackGeneric #(.WIDTH(WIDTH), .DEPTH(DEPTH)) U (
        .clk(clk), .rst_n(rst_n),
        .push(push), .pop(pop),
        .din(din),
        .dout(dout),
        .empty(empty), .full(full)
    );
endmodule


// Wrapper with required name StackB
module StackB #(
    parameter WIDTH = 8,
    parameter DEPTH = 16
)(
    input  wire             clk,
    input  wire             rst_n,
    input  wire             push,
    input  wire             pop,
    input  wire [WIDTH-1:0] din,
    output wire [WIDTH-1:0] dout,
    output wire             empty,
    output wire             full
);
    StackGeneric #(.WIDTH(WIDTH), .DEPTH(DEPTH)) U (
        .clk(clk), .rst_n(rst_n),
        .push(push), .pop(pop),
        .din(din),
        .dout(dout),
        .empty(empty), .full(full)
    );
endmodule

