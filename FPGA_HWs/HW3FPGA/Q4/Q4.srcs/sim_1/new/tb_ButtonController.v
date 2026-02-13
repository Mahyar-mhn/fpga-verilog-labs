`timescale 1ns/1ps

module tb_ButtonController;

  // ----------------------------
  // Clock / reset
  // ----------------------------
  reg clk;
  reg rst_n;
  reg button_raw;

  wire appliance_on;
  wire error_flag;
  wire [1:0] state_out;

  // ----------------------------
  // DUT with sim-friendly params
  // Make debounce short so sim runs fast:
  // DEBOUNCE_COUNT = (CLK_FREQ/1000) * DEBOUNCE_TIME_MS
  // Here: (1000/1000)*1 = 1  -> very short debounce
  // ----------------------------
  ButtonController #(
    .CLK_FREQ(1000),
    .DEBOUNCE_TIME_MS(1),
    .ACTIVE_CYCLES(10)
  ) dut (
    .clk(clk),
    .rst_n(rst_n),
    .button_raw(button_raw),
    .appliance_on(appliance_on),
    .error_flag(error_flag),
    .state_out(state_out)
  );

  // ----------------------------
  // 50 MHz-like clock (20ns period)
  // ----------------------------
  initial clk = 1'b0;
  always #10 clk = ~clk;

  // ----------------------------
  // Helpers
  // ----------------------------
  task press_button_ideal;
    begin
      // Hold high long enough to pass:
      // - 2-flop sync (a couple clocks)
      // - debounce logic (a couple more clocks for DEBOUNCE_COUNT=1)
      button_raw = 1'b1;
      repeat (8) @(posedge clk);
      button_raw = 1'b0;
      repeat (8) @(posedge clk);
    end
  endtask

  task expect_state(input [1:0] exp, input [255:0] msg);
    begin
      if (state_out !== exp) begin
        $display("[%0t] FAIL: %s | state_out=%b expected=%b",
                 $time, msg, state_out, exp);
        $finish;
      end else begin
        $display("[%0t] OK  : %s | state_out=%b",
                 $time, msg, state_out);
      end
    end
  endtask

  // State encoding (match DUT localparams)
  localparam [1:0] RESET  = 2'b00;
  localparam [1:0] IDLE   = 2'b01;
  localparam [1:0] ACTIVE = 2'b10;
  localparam [1:0] ERROR  = 2'b11;

  // ----------------------------
  // Test sequence: ideal scenario
  // ----------------------------
  integer i;

  initial begin
    // init
    rst_n = 1'b0;
    button_raw = 1'b0;

    // hold reset a few cycles
    repeat (3) @(posedge clk);
    rst_n = 1'b1;

    // After reset deassert:
    // - current_state becomes RESET first
    // - next clock it transitions to IDLE
    @(posedge clk);
    expect_state(RESET, "After reset release, FSM is in RESET");

    @(posedge clk);
    expect_state(IDLE, "Automatically transitions to IDLE");

    // Ensure outputs deasserted in IDLE
    if (appliance_on !== 1'b0 || error_flag !== 1'b0) begin
      $display("[%0t] FAIL: IDLE outputs wrong. appliance_on=%b error_flag=%b",
               $time, appliance_on, error_flag);
      $finish;
    end

    // Press button once (ideal press)
    $display("[%0t] INFO: Pressing button (ideal)", $time);
    press_button_ideal();

    // Wait until we reach ACTIVE (may take a few clocks due to sync+debounce)
    // We'll allow up to 30 cycles to be safe.
    for (i = 0; i < 30; i = i + 1) begin
      @(posedge clk);
      if (state_out == ACTIVE) disable wait_for_active;
    end
    $display("[%0t] FAIL: Never reached ACTIVE after press", $time);
    $finish;

    // Named block so we can disable it cleanly
    begin : wait_for_active
      // (empty - control handled above)
    end

    expect_state(ACTIVE, "Entered ACTIVE after valid button event");

    // In ACTIVE: appliance_on must be 1, error_flag must be 0
    if (appliance_on !== 1'b1 || error_flag !== 1'b0) begin
      $display("[%0t] FAIL: ACTIVE outputs wrong. appliance_on=%b error_flag=%b",
               $time, appliance_on, error_flag);
      $finish;
    end

    // Stay ACTIVE for exactly 10 cycles, then go IDLE.
    // We entered ACTIVE at some clock edge; from that point,
    // after 10 clocks in ACTIVE, state should return to IDLE.
    repeat (9) @(posedge clk);
    expect_state(ACTIVE, "Still ACTIVE during the 10-cycle active window");

    @(posedge clk);
    expect_state(IDLE, "Returned to IDLE after 10 ACTIVE cycles");

    // Make sure no error
    if (error_flag !== 1'b0) begin
      $display("[%0t] FAIL: error_flag asserted unexpectedly", $time);
      $finish;
    end

    $display("[%0t] PASS: Ideal scenario test completed", $time);
    $finish;
  end

  // Optional live monitor
  initial begin
    $display(" time   rst_n btn_raw | state app err");
    $monitor("%5t   %b     %b   |  %b    %b   %b",
             $time, rst_n, button_raw, state_out, appliance_on, error_flag);
  end

endmodule
