`timescale 1ns / 1ps
// Mahyar Mohammadian
// 40131874
// Question 2

module ripple_adder_4bit (
    input  wire [3:0] A,
    input  wire [3:0] B,
    input  wire       cin,
    output wire [3:0] SUM,
    output wire       cout
);
    wire c1, c2, c3;

    full_adder fa0 (.a(A[0]), .b(B[0]), .ci(cin), .s(SUM[0]), .co(c1));
    full_adder fa1 (.a(A[1]), .b(B[1]), .ci(c1 ), .s(SUM[1]), .co(c2));
    full_adder fa2 (.a(A[2]), .b(B[2]), .ci(c2 ), .s(SUM[2]), .co(c3));
    full_adder fa3 (.a(A[3]), .b(B[3]), .ci(c3 ), .s(SUM[3]), .co(cout));
endmodule
