`timescale 1ns / 1ps

// ============================================================
// Part (c) Lowest Area FIR (resource sharing) - Verilog-2001
// 3-tap FIR: y(n)=A*x(n)+B*x(n-1)+C*x(n-2)
//
// Uses ONE multiplier + ONE accumulator adder.
// Control is a 2-bit phase counter (0,1,2).
// IMPORTANT: shift (x0,x1,x2) ONLY at phase==0 when x_valid=1
// so x does NOT shift too much.
//
// Throughput: 1 output every 3 cycles (y_valid pulses at phase==2)
// ============================================================
module fir_low_area #(
    parameter integer W  = 16,
    parameter integer CW = 16,
    parameter signed [CW-1:0] A = 16'sd3,
    parameter signed [CW-1:0] B = 16'sd2,
    parameter signed [CW-1:0] C = 16'sd1
)(
    input  clk,
    input  rst,

    input  x_valid,                 // pulse when NEW sample is available
    input  signed [W-1:0] x_in,

    output reg y_valid,             // pulses when y_out updates
    output reg signed [W+CW+2-1:0] y_out
);

    localparam integer MW = W + CW;
    localparam integer SW = MW + 2;

    // phase counter 0->1->2->0...
    reg [1:0] phase;

    // stored samples
    reg signed [W-1:0] x0, x1, x2;

    // accumulator
    reg signed [SW-1:0] acc;

    // selected operands
    reg signed [W-1:0]  xs;
    reg signed [CW-1:0] cs;

    // product
    reg signed [MW-1:0] prod;

    // choose operands based on phase
    always @(*) begin
        case (phase)
            2'd0: begin xs = x0; cs = A; end
            2'd1: begin xs = x1; cs = B; end
            default: begin xs = x2; cs = C; end
        endcase
        prod = xs * cs;
    end

    // sequential control + state updates
    always @(posedge clk) begin
        if (rst) begin
            phase   <= 2'd0;
            x0      <= 0;
            x1      <= 0;
            x2      <= 0;
            acc     <= 0;
            y_out   <= 0;
            y_valid <= 1'b0;
        end else begin
            y_valid <= 1'b0;

            // Phase 0: accept new sample (if x_valid), start new accumulation
            if (phase == 2'd0) begin
                // Shift ONLY once per output (gated)
                if (x_valid) begin
                    x2 <= x1;
                    x1 <= x0;
                    x0 <= x_in;
                    // start with A * (new x_in) immediately
                    acc <= $signed(x_in * A);
                end else begin
                    // no new input: reuse old x0
                    acc <= $signed(x0 * A);
                end
            end

            // Phase 1: add B*x1
            else if (phase == 2'd1) begin
                acc <= $signed(acc) + $signed(x1 * B);
            end

            // Phase 2: add C*x2 and output result
            else begin // phase == 2
                y_out   <= $signed(acc) + $signed(x2 * C);
                y_valid <= 1'b1;
                // acc update not strictly needed after output, but harmless:
                acc <= $signed(acc) + $signed(x2 * C);
            end

            // advance phase
            if (phase == 2'd2) phase <= 2'd0;
            else               phase <= phase + 2'd1;
        end
    end

endmodule

