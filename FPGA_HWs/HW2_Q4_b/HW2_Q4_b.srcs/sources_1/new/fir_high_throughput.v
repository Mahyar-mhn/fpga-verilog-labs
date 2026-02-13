`timescale 1ns / 1ps

// ============================================================
// Part (b) Highest Throughput FIR (pipelined) - Verilog-2001
// 3-tap FIR: y(n)=A*x(n)+B*x(n-1)+C*x(n-2)
// Accepts 1 sample every clock, produces 1 output every clock after fill.
// Pipeline stages:
//   S0: multipliers registered
//   S1: first adder registered
//   S2: second adder registered (y_out)
// ============================================================
module fir_high_throughput #(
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
    localparam integer MW = W + CW;  // multiplier width
    localparam integer SW = MW + 2;  // safe sum width for 3 terms

    // Delay line for x(n-1), x(n-2)
    reg signed [W-1:0] x1, x2;

    always @(posedge clk) begin
        if (rst) begin
            x1 <= 0;
            x2 <= 0;
        end else begin
            x2 <= x1;
            x1 <= x_in;
        end
    end

    // Stage 0 regs: multiplier outputs
    reg signed [MW-1:0] p0_r, p1_r, p2_r;

    always @(posedge clk) begin
        if (rst) begin
            p0_r <= 0;
            p1_r <= 0;
            p2_r <= 0;
        end else begin
            p0_r <= x_in * A;
            p1_r <= x1   * B;
            p2_r <= x2   * C;
        end
    end

    // Stage 1 reg: first adder output
    reg signed [SW-1:0] s1_r;

    always @(posedge clk) begin
        if (rst) begin
            s1_r <= 0;
        end else begin
            s1_r <= p0_r + p1_r;
        end
    end

    // Stage 2: final add + output reg
    always @(posedge clk) begin
        if (rst) begin
            y_out <= 0;
        end else begin
            y_out <= s1_r + p2_r;
        end
    end

endmodule
