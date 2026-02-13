`timescale 1ns / 1ps
// Mahyar Mohammadian
// 40131874
// Question 3

module up_counter_4bit_always (
    input  wire clk,
    input  wire rst,          // synchronous reset, active-high
    output reg  [3:0] q
);
    always @(posedge clk) begin
        if (rst)
            q <= 4'b0000;
        else
            q <= q + 4'b0001;
    end
endmodule
