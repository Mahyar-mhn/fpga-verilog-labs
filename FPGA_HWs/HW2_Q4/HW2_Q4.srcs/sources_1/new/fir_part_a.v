`timescale 1ns / 1ps
module fir_part_a (
    input  clk,
    input  rst,
    input  signed [15:0] x,
    input  signed [15:0] a,
    input  signed [15:0] b,
    input  signed [15:0] c,
    output signed [31:0] y
);

    // Delay registers
    reg signed [15:0] x1, x2;

    // Shift register for input samples
    always @(posedge clk) begin
        if (rst) begin
            x1 <= 16'sd0;
            x2 <= 16'sd0;
        end else begin
            x1 <= x;
            x2 <= x1;
        end
    end

    // Parallel multipliers
    wire signed [31:0] prod_a;
    wire signed [31:0] prod_b;
    wire signed [31:0] prod_c;

    assign prod_a = a * x;    // a * x(n)
    assign prod_b = b * x1;   // b * x(n-1)
    assign prod_c = c * x2;   // c * x(n-2)

    // Combinational sum
    assign y = prod_a + prod_b + prod_c;

endmodule
