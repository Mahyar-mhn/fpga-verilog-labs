`timescale 1ns/1ps

module tb_fifo_two_stacks;

  localparam WIDTH = 8;
  localparam DEPTH = 8;

  reg                 clk;
  reg                 rst_n;
  reg                 wr_en;
  reg                 rd_en;
  reg  [WIDTH-1:0]    din;

  wire [WIDTH-1:0]    dout;
  wire                dout_valid;
  wire                full;
  wire                empty;

  // DUT
  fifo_two_stacks #(
    .WIDTH(WIDTH),
    .DEPTH(DEPTH)
  ) dut (
    .clk       (clk),
    .rst_n     (rst_n),
    .wr_en     (wr_en),
    .rd_en     (rd_en),
    .din       (din),
    .dout      (dout),
    .dout_valid(dout_valid),
    .full      (full),
    .empty     (empty)
  );

  // 10ns clock
  always #5 clk = ~clk;

  // --------------------------
  // Simple scoreboard (expected FIFO order)
  // --------------------------
  reg [WIDTH-1:0] exp_mem [0:1023];
  integer wptr, rptr;

  task sb_push(input [WIDTH-1:0] v);
    begin
      exp_mem[wptr] = v;
      wptr = wptr + 1;
    end
  endtask

  task sb_check_pop;
    reg [WIDTH-1:0] exp;
    begin
      if (rptr >= wptr) begin
        $display("ERROR: Got dout_valid when scoreboard empty!");
        $stop;
      end
      exp = exp_mem[rptr];
      rptr = rptr + 1;

      if (dout !== exp) begin
        $display("MISMATCH: expected %0d (0x%0h), got %0d (0x%0h) at t=%0t",
                 exp, exp, dout, dout, $time);
        $stop;
      end else begin
        $display("READ OK : %0d (0x%0h) at t=%0t", dout, dout, $time);
      end
    end
  endtask

  // --------------------------
  // Drive helpers
  // --------------------------
  task do_write(input [WIDTH-1:0] v);
begin
  @(negedge clk);

  if (full) begin
    wr_en = 1'b0;
    din   = v;
    $display("WRITE SKIP (FULL): %0d at t=%0t", v, $time);
  end else begin
    wr_en = 1'b1;
    din   = v;
  end

  @(posedge clk);

  if (wr_en && !full) begin
    $display("WRITE    : %0d (0x%0h) at t=%0t", v, v, $time);
    sb_push(v);
  end

  @(negedge clk);
  wr_en = 1'b0;
  din   = 0;
end
endtask

  task do_read;
    begin
      @(negedge clk);
      rd_en = 1'b1;
      @(posedge clk);
      rd_en = 1'b0;

      if (dout_valid) begin
        sb_check_pop();
      end else begin
        $display("READ N/A : no output (maybe empty or transferring) at t=%0t", $time);
      end

      @(negedge clk);
      rd_en = 1'b0;
    end
  endtask

  // Wait some cycles
  task wait_cycles(input integer n);
    integer i;
    begin
      for (i = 0; i < n; i = i + 1)
        @(posedge clk);
    end
  endtask

  // --------------------------
  // TEST
  // --------------------------
  initial begin
    clk  = 1'b0;
    rst_n= 1'b0;
    wr_en= 1'b0;
    rd_en= 1'b0;
    din  = 0;

    wptr = 0;
    rptr = 0;

    // Reset
    #20;
    rst_n = 1'b1;

    // -----------------------------------
    // Test 1: write a bunch, then read all
    // (forces transfer from StackA -> StackB on first read)
    // -----------------------------------
    $display("\n=== TEST 1: burst write then burst read ===");
    do_write(8'd10);
    do_write(8'd20);
    do_write(8'd30);
    do_write(8'd40);

    // First read likely triggers transfer -> may take cycles with no dout_valid
    repeat (10) do_read(); // read until all expected are drained (extra reads ok)

    // -----------------------------------
    // Test 2: interleaved operations
    // -----------------------------------
    $display("\n=== TEST 2: interleaved ===");
    do_write(8'd1);
    do_write(8'd2);
    do_read();      // may trigger transfer first, so might not output immediately
    do_write(8'd3);
    do_read();
    do_read();
    do_read();      // extra

    // -----------------------------------
    // Test 3: random-ish sequence (no randomness needed)
    // -----------------------------------
    $display("\n=== TEST 3: mixed sequence ===");
    do_write(8'd100);
    do_write(8'd101);
    do_write(8'd102);
    do_read();
    do_write(8'd200);
    do_read();
    do_read();
    do_read();
    do_read();      // extra

    // Drain anything left
    $display("\n=== Drain remaining ===");
    repeat (30) do_read();

    // Final check
    if (rptr != wptr) begin
      $display("ERROR: Not all expected data was read. remaining=%0d", (wptr-rptr));
      $stop;
    end else begin
      $display("\nPASS: All FIFO outputs matched expected order.");
    end

    #50;
    $finish;
  end

endmodule
