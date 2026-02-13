`timescale 1ns / 1ps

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

    reg [WIDTH-1:0] mem [0:DEPTH-1];
    integer sp;

    assign empty = (sp == 0);
    assign full  = (sp == DEPTH);
    assign dout  = (sp > 0) ? mem[sp-1] : {WIDTH{1'b0}};

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            sp <= 0;
        end else begin
            // push only
            if (push && !full && !(pop && !empty)) begin
                mem[sp] <= din;
                sp <= sp + 1;
            end
            // pop only
            else if (pop && !empty && !(push && !full)) begin
                sp <= sp - 1;
            end
            // push+pop together -> replace top
            else if (push && pop && !empty && !full) begin
                mem[sp-1] <= din;
            end
        end
    end

endmodule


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

    reg [WIDTH-1:0] mem [0:DEPTH-1];
    integer sp;

    assign empty = (sp == 0);
    assign full  = (sp == DEPTH);
    assign dout  = (sp > 0) ? mem[sp-1] : {WIDTH{1'b0}};

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            sp <= 0;
        end else begin
            if (push && !full && !(pop && !empty)) begin
                mem[sp] <= din;
                sp <= sp + 1;
            end else if (pop && !empty && !(push && !full)) begin
                sp <= sp - 1;
            end else if (push && pop && !empty && !full) begin
                mem[sp-1] <= din;
            end
        end
    end

endmodule

