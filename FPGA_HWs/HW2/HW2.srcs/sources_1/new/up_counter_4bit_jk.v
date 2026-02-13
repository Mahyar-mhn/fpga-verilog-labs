`timescale 1ns / 1ps
// Mahyar Mohammadian
// 40131874
// Question 3

module up_counter_4bit_jk (
    input  wire clk,
    input  wire rst,         // synchronous reset (active-high)
    output wire [3:0] q
);
    // Toggle enables for each bit
    wire t0 = 1'b1;
    wire t1 = q[0];
    wire t2 = q[1] & q[0];
    wire t3 = q[2] & q[1] & q[0];

    // JK as T flip-flop by setting J=K=T
    jk_ff ff0 (.clk(clk), .rst(rst), .j(t0), .k(t0), .q(q[0]));
    jk_ff ff1 (.clk(clk), .rst(rst), .j(t1), .k(t1), .q(q[1]));
    jk_ff ff2 (.clk(clk), .rst(rst), .j(t2), .k(t2), .q(q[2]));
    jk_ff ff3 (.clk(clk), .rst(rst), .j(t3), .k(t3), .q(q[3]));
endmodule