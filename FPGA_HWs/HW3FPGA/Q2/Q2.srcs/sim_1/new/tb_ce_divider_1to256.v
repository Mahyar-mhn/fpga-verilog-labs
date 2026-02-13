`timescale 1ns/1ps

module tb_ce_divider_1to256;

    reg        clk;
    reg        rst_n;
    reg [7:0]  div8;
    wire       CE;

    // DUT
    ce_divider_1to256 dut (
        .clk  (clk),
        .rst_n(rst_n),
        .div8 (div8),
        .CE   (CE)
    );

    // Clock: 10 ns period
    always #5 clk = ~clk;

    // Count CE pulses (for checking spacing)
    integer ce_count;
    integer cycle_count;

    initial begin
        // init
        clk         = 1'b0;
        rst_n       = 1'b0;
        div8        = 8'd0;
        ce_count    = 0;
        cycle_count = 0;

        // reset
        #20;
        rst_n = 1'b1;

        // -------------------------
        // Test 1: div8 = 0  (CE every cycle)
        // -------------------------
        $display("\nTEST 1: div8 = 0 (CE every clock)");
        div8 = 8'd0;
        repeat (10) begin
            @(posedge clk);
            cycle_count = cycle_count + 1;
            if (CE) ce_count = ce_count + 1;
            $display("cycle=%0d  CE=%b", cycle_count, CE);
        end

        // -------------------------
        // Test 2: div8 = 3 (CE every 4 clocks)
        // -------------------------
        $display("\nTEST 2: div8 = 3 (CE every 4 clocks)");
        div8        = 8'd3;
        ce_count    = 0;
        cycle_count = 0;

        repeat (20) begin
            @(posedge clk);
            cycle_count = cycle_count + 1;
            if (CE) begin
                ce_count = ce_count + 1;
                $display("cycle=%0d  CE=1  (pulse #%0d)", cycle_count, ce_count);
            end
        end

        // -------------------------
        // Test 3: div8 = 7 (CE every 8 clocks)
        // -------------------------
        $display("\nTEST 3: div8 = 7 (CE every 8 clocks)");
        div8        = 8'd7;
        ce_count    = 0;
        cycle_count = 0;

        repeat (40) begin
            @(posedge clk);
            cycle_count = cycle_count + 1;
            if (CE) begin
                ce_count = ce_count + 1;
                $display("cycle=%0d  CE=1  (pulse #%0d)", cycle_count, ce_count);
            end
        end

        // -------------------------
        // Test 4: div8 = 255 (CE every 256 clocks)
        // -------------------------
        $display("\nTEST 4: div8 = 255 (CE every 256 clocks)");
        div8        = 8'd255;
        ce_count    = 0;
        cycle_count = 0;

        repeat (520) begin
            @(posedge clk);
            cycle_count = cycle_count + 1;
            if (CE) begin
                ce_count = ce_count + 1;
                $display("cycle=%0d  CE=1  (pulse #%0d)", cycle_count, ce_count);
            end
        end

        #20;
        $finish;
    end

endmodule
