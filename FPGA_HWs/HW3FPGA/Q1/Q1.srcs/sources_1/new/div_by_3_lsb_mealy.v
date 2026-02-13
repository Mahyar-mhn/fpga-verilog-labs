`timescale 1ns / 1ps

// Mealy FSM: checks divisibility by 3 while bits arrive LSB-first.
// State = (remainder mod 3) + (bit position parity: even/odd)
// Output REM is Mealy-style: based on the UPDATED remainder after consuming bit_in.
// Sample REM after the last bit is applied.

module div_by_3_lsb_mealy (
    input  wire clk,
    input  wire rst_n,     // active-low reset
    input  wire bit_in,    // incoming bit stream, LSB first
    input  wire en,        // when 1, consume bit_in on this clock
    output reg  REM        // 0 => divisible by 3, 1 => not divisible
);

    // parity = 0 => current bit index is even  (weight w = 1 mod 3)
    // parity = 1 => current bit index is odd   (weight w = 2 mod 3)
    reg [1:0] rem;   // 0,1,2
    reg       parity;

    reg [1:0] rem_next;
    reg       parity_next;

    // Combinational next-state + Mealy output
    always @(*) begin
        // default: hold
        rem_next    = rem;
        parity_next = parity;

        if (en) begin
            // weight modulo 3 depends on parity: 2^k mod 3 = 1,2,1,2,...
            // add = bit_in ? weight : 0
            if (!parity) begin
                // weight = 1
                case (rem)
                    2'd0: rem_next = bit_in ? 2'd1 : 2'd0;
                    2'd1: rem_next = bit_in ? 2'd2 : 2'd1;
                    2'd2: rem_next = bit_in ? 2'd0 : 2'd2; // 2+1=3 -> 0
                    default: rem_next = 2'd0;
                endcase
            end else begin
                // weight = 2
                case (rem)
                    2'd0: rem_next = bit_in ? 2'd2 : 2'd0;
                    2'd1: rem_next = bit_in ? 2'd0 : 2'd1; // 1+2=3 -> 0
                    2'd2: rem_next = bit_in ? 2'd1 : 2'd2; // 2+2=4 -> 1
                    default: rem_next = 2'd0;
                endcase
            end

            parity_next = ~parity; // next bit index flips parity
        end

        // Mealy output: based on UPDATED remainder (after consuming bit_in if en=1)
        REM = (rem_next == 2'd0) ? 1'b0 : 1'b1;
    end

    // State registers
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            rem    <= 2'd0;   // remainder of empty value = 0
            parity <= 1'b0;   // next bit is index 0 (even), weight=1
        end else if (en) begin
            rem    <= rem_next;
            parity <= parity_next;
        end
    end

endmodule

