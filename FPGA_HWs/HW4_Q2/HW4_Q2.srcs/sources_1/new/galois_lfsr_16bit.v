`timescale 1ns/1ps

module galois_lfsr_16bit (
    input  wire       clk,
    input  wire       rst_n,   // active-low asynchronous reset
    input  wire       en,      // clock enable
    output wire [15:0] lfsr_out
);

    // Non-zero seed (common choice for 16-bit LFSR)
    localparam [15:0] SEED = 16'hACE1;

    reg [15:0] lfsr_q;

    assign lfsr_out = lfsr_q;

    // Next-state logic signals
    reg [15:0] lfsr_next;
    reg        fb;

    always @* begin
        // Feedback bit (LSB) for right-shift Galois form
        fb = lfsr_q[0];

        // Shift right; feedback enters MSB
        lfsr_next = {fb, lfsr_q[15:1]};

        // Apply taps for polynomial: x^16 + x^14 + x^13 + x^11 + 1
        // Taps at positions 14, 13, 11 (1-based) correspond to indexes 13, 12, 10 (0-based)
        if (fb) begin
            lfsr_next[13] = lfsr_next[13] ^ 1'b1; // tap 14
            lfsr_next[12] = lfsr_next[12] ^ 1'b1; // tap 13
            lfsr_next[10] = lfsr_next[10] ^ 1'b1; // tap 11
        end
    end

    // State register with async active-low reset + enable
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            lfsr_q <= SEED;          // load non-zero seed on reset
        end else if (en) begin
            lfsr_q <= lfsr_next;     // advance LFSR
        end else begin
            lfsr_q <= lfsr_q;        // hold value when disabled
        end
    end

endmodule
