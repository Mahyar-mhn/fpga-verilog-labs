`timescale 1ns / 1ps

module fir_low_latency #(
    parameter integer W  = 16,
    parameter integer CW = 16,
    parameter signed [CW-1:0] A = 16'sd3,
    parameter signed [CW-1:0] B = 16'sd2,
    parameter signed [CW-1:0] C = 16'sd1
)(
    input  clk,
    input  rst,
    input  signed [W-1:0] x_in,
    output reg signed [W+CW+2-1:0] y_out
);

    // derived widths
    localparam integer MW = W + CW;
    localparam integer SW = MW + 2;

    // delay registers
    reg signed [W-1:0] x1;
    reg signed [W-1:0] x2;

    // multiplier outputs
    reg signed [MW-1:0] p0;
    reg signed [MW-1:0] p1;
    reg signed [MW-1:0] p2;

    // sum
    reg signed [SW-1:0] sum;

    // delay line
    always @(posedge clk) begin
        if (rst) begin
            x1 <= 0;
            x2 <= 0;
        end else begin
            x2 <= x1;
            x1 <= x_in;
        end
    end

    // combinational FIR math
    always @(*) begin
        p0  = x_in * A;
        p1  = x1   * B;
        p2  = x2   * C;
        sum = p0 + p1 + p2;
    end

    // output register (1-cycle latency)
    always @(posedge clk) begin
        if (rst)
            y_out <= 0;
        else
            y_out <= sum;
    end

endmodule
