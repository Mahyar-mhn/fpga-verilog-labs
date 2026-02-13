`timescale 1ns / 1ps
// Mahyar Mohammadian
// 40131874
// Question 1


module q1 (
    input  a,
    input  b,
    input  c,
    input  clk,
    output reg  q1,   // top DFF Q
    output reg  q2    // bottom DFF Q
);

    wire d1 = a & b;
    wire d2 = b | c;

    always @(posedge clk) begin
        q1 <= d1;
        q2 <= d2;
    end

endmodule














