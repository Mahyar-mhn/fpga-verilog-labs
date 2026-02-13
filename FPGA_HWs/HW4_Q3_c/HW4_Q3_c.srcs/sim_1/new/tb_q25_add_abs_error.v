`timescale 1ns/1ps

module tb_q25_add_abs_error;

  // DUT I/O
  reg  signed [7:0] a_q25;
  reg  signed [7:0] b_q25;
  wire signed [7:0] sum_q25;
  wire       [7:0] abs_error_q25;

  // Instantiate DUT
  q25_add_abs_error dut (
    .a_q25(a_q25),
    .b_q25(b_q25),
    .sum_q25(sum_q25),
    .abs_error_q25(abs_error_q25)
  );

  // Simple clock for neat "cycle-by-cycle" printing
  reg clk = 0;
  always #5 clk = ~clk;

  integer cycle;

  // -----------------------------
  // Helper functions (Q2.5)
  // -----------------------------
  function real q25_to_real(input signed [7:0] v);
    begin
      q25_to_real = v / 32.0; // 2^5 = 32
    end
  endfunction

  // Round-to-nearest for testbench conversion (ties go away from 0 here)
  function signed [7:0] real_to_q25_round(input real r);
    integer tmp;
    begin
      if (r >= 0)
        tmp = $rtoi(r * 32.0 + 0.5);
      else
        tmp = $rtoi(r * 32.0 - 0.5);
      real_to_q25_round = tmp[7:0]; // wrap to 8-bit signed
    end
  endfunction

  // Produce the "ideal rounded sum" in Q2.5 using higher precision like your DUT
  // This mirrors the DUT math so you can verify abs_error precisely.
  function signed [7:0] ideal_sum_q25_tb(input signed [7:0] a, input signed [7:0] b);
    reg signed [15:0] a_q10_10;
    reg signed [15:0] b_q10_10;
    reg signed [16:0] sum_q10_10;
    reg signed [16:0] rounded;
    reg signed [16:0] shifted;
    begin
      a_q10_10  = {{8{a[7]}}, a} <<< 5;
      b_q10_10  = {{8{b[7]}}, b} <<< 5;
      sum_q10_10 = a_q10_10 + b_q10_10;

      // symmetric rounding (+16 for +, -16 for -)
      if (sum_q10_10[16])
        rounded = sum_q10_10 - 17'sd16;
      else
        rounded = sum_q10_10 + 17'sd16;

      shifted = rounded >>> 5;
      ideal_sum_q25_tb = shifted[7:0]; // wrap
    end
  endfunction

  // Absolute value for signed 9-bit in testbench
  function [8:0] abs9(input signed [8:0] x);
    begin
      abs9 = x[8] ? (~x + 9'd1) : x;
    end
  endfunction

  // Pretty printer for one test case
  task run_case_real(input real a_r, input real b_r, input [127:0] name);
    reg signed [7:0] a_fix, b_fix;
    reg signed [7:0] ideal_fix;
    reg signed [7:0] sum_hw_fix;
    reg signed [8:0] err_ext;
    reg [8:0] abs_err_ext;
    real a_f, b_f, sum_f, ideal_f, abs_err_real;
    begin
      a_fix = real_to_q25_round(a_r);
      b_fix = real_to_q25_round(b_r);

      a_q25 = a_fix;
      b_q25 = b_fix;

      // let signals settle
      #1;

      ideal_fix = ideal_sum_q25_tb(a_fix, b_fix);
      sum_hw_fix = sum_q25;

      err_ext = {ideal_fix[7], ideal_fix} - {sum_hw_fix[7], sum_hw_fix};
      abs_err_ext = abs9(err_ext);

      a_f = q25_to_real(a_fix);
      b_f = q25_to_real(b_fix);
      sum_f = q25_to_real(sum_hw_fix);
      ideal_f = q25_to_real(ideal_fix);
      abs_err_real = abs_err_ext / 32.0;

      $display("--------------------------------------------------------------------------------");
      $display("CASE: %s", name);
      $display("a: real_in=%f  -> Q2.5=0x%0h (%0d)  -> real_q=%f", a_r, a_fix, a_fix, a_f);
      $display("b: real_in=%f  -> Q2.5=0x%0h (%0d)  -> real_q=%f", b_r, b_fix, b_fix, b_f);
      $display("HW  sum_q25       = 0x%0h (%0d)  -> %f", sum_hw_fix, sum_hw_fix, sum_f);
      $display("IDEAL rounded_q25  = 0x%0h (%0d)  -> %f", ideal_fix, ideal_fix, ideal_f);
      $display("abs_error_q25 (LSB)= %0d (0x%0h)  -> %f", abs_error_q25, abs_error_q25, abs_err_real);

      // Simple checks
      if (abs_error_q25 !== abs_err_ext[7:0]) begin
        $display("FAIL: abs_error mismatch! expected %0d got %0d", abs_err_ext[7:0], abs_error_q25);
      end else begin
        $display("PASS: abs_error matches testbench model.");
      end
    end
  endtask

  initial begin
    $display("=================================================================");
    $display("Q2.5 Adder + Absolute Error Testbench");
    $display("LSB = 1/32 = 0.03125");
    $display("=================================================================");

    a_q25 = 0;
    b_q25 = 0;
    cycle = 0;

    // Wait a bit
    #20;

    // -----------------------------
    // Core test cases
    // -----------------------------
    run_case_real( 1.50,  0.75, "Normal positive add (1.50 + 0.75)");
    run_case_real( 1.25, -0.50, "Mixed signs (1.25 + -0.50)");
    run_case_real(-1.25, -0.75, "Both negative (-1.25 + -0.75)");

    // Rounding edge cases near half-LSB (0.5 LSB = 0.015625)
    run_case_real( 0.03125,  0.01560, "Rounding just below half-LSB");
    run_case_real( 0.03125,  0.01570, "Rounding just above half-LSB");

    // Tiny value that underflows to 0 in Q2.5
    run_case_real( 0.000525, 0.0, "Tiny value (0.000525) quantizes to 0");

    // Overflow / wrap examples (8-bit signed Q2.5 range is roughly [-4, 3.96875])
    run_case_real( 3.90,  1.00, "Overflow wrap example (3.90 + 1.00)");
    run_case_real(-3.90, -1.00, "Negative overflow wrap (-3.90 + -1.00)");

    $display("=================================================================");
    $display("Testbench complete.");
    $display("=================================================================");
    $finish;
  end

endmodule
