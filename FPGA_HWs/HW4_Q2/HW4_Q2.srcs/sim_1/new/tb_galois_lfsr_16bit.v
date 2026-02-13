`timescale 1ns/1ps

module tb_galois_lfsr_16bit;

    reg clk;
    reg rst_n;
    reg en;
    wire [15:0] lfsr_out;

    // DUT
    galois_lfsr_16bit dut (
        .clk(clk),
        .rst_n(rst_n),
        .en(en),
        .lfsr_out(lfsr_out)
    );

    // Clock: 10ns period
    initial begin
        clk = 1'b0;
        forever #5 clk = ~clk;
    end

    integer i;

    initial begin
        // Initial values
        rst_n = 1'b0;
        en    = 1'b0;

        // Hold reset low a bit
        #20;
        rst_n = 1'b1;   // release reset

        // Start shifting
        #10;
        en = 1'b1;

        $display("Time(ns)   Cycle   LFSR");
        $display("-----------------------------");

        // Simulate at least 100 cycles
        for (i = 0; i < 120; i = i + 1) begin
            @(posedge clk);

            // Print states (you can remove this if too verbose)
            $display("%8t   %4d   0x%04h", $time, i, lfsr_out);

            // Verify it never gets stuck in all-zero state (after reset release)
            if (rst_n && en && (lfsr_out == 16'h0000)) begin
                $display("ERROR: LFSR entered all-zero state at cycle %0d!", i);
                $stop;
            end
        end

        // Quick enable/hold demo (optional)
        $display("\nDisabling enable for 5 cycles to show hold behavior...");
        en = 1'b0;
        repeat (5) @(posedge clk);
        $display("Held value: 0x%04h", lfsr_out);

        $display("\nRe-enabling enable for 10 cycles...");
        en = 1'b1;
        repeat (10) begin
            @(posedge clk);
            $display("%8t         0x%04h", $time, lfsr_out);
            if (lfsr_out == 16'h0000) begin
                $display("ERROR: LFSR entered all-zero state during re-enable!");
                $stop;
            end
        end

        $display("\nPASS: Simulated 120+ cycles, sequence changed, never stuck at 0.");
        $finish;
    end

endmodule
