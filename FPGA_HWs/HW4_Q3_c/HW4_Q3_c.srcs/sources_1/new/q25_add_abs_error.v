`timescale 1ns/1ps

module q25_add_abs_error (
    input  wire signed [7:0] a_q25,         // Q2.5 signed
    input  wire signed [7:0] b_q25,         // Q2.5 signed
    output wire signed [7:0] sum_q25,       // wrapped 8-bit Q2.5 sum
    output wire       [7:0] abs_error_q25   // abs error in Q2.5 LSB units
);

    // 1) Direct Q2.5 addition (wrap)
    wire signed [8:0] sum_ext = a_q25 + b_q25;
    assign sum_q25 = sum_ext[7:0];

    // 2) Promote to Q10.10 (same real value, more fractional bits)
    wire signed [15:0] a_q10_10 = {{8{a_q25[7]}}, a_q25} <<< 5;
    wire signed [15:0] b_q10_10 = {{8{b_q25[7]}}, b_q25} <<< 5;
    wire signed [16:0] ideal_sum_q10_10 = a_q10_10 + b_q10_10;

    // 3) Round back to Q2.5 (drop 5 fractional bits)
    // Symmetric rounding: +16 for positive, -16 for negative
    wire signed [16:0] round_const = ideal_sum_q10_10[16] ? -17'sd16 : 17'sd16;
    wire signed [16:0] ideal_sum_rounded = ideal_sum_q10_10 + round_const;
    wire signed [16:0] ideal_sum_shifted = ideal_sum_rounded >>> 5;

    // Wrap to 8-bit Q2.5
    wire signed [7:0] ideal_sum_q25 = ideal_sum_shifted[7:0];

    // 4) Error and absolute value (LSB units of Q2.5)
    wire signed [8:0] err_ext =
        {ideal_sum_q25[7], ideal_sum_q25} - {sum_q25[7], sum_q25};

    wire [8:0] abs_err_ext = err_ext[8] ? (~err_ext + 9'd1) : err_ext;

    assign abs_error_q25 = abs_err_ext[7:0];

endmodule
