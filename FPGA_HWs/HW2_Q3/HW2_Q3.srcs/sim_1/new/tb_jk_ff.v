`timescale 1ns/1ps

module tb_jk_ff;

    reg clk;
    reg rst;
    reg j;
    reg k;
    wire q;

    // Instantiate JK FF
    jk_ff uut (
        .clk(clk),
        .rst(rst),
        .j(j),
        .k(k),
        .q(q)
    );

    // Clock: 10 ns period
    initial clk = 0;
    always #5 clk = ~clk;

    initial begin
        // Initialize
        rst = 1;
        j   = 0;
        k   = 0;

        // Reset
        #10 rst = 0;

        // Hold
        #10 j = 0; k = 0;

        // Set
        #10 j = 1; k = 0;

        // Reset
        #10 j = 0; k = 1;

        // Toggle
        #10 j = 1; k = 1;

        // Toggle again
        #10 j = 1; k = 1;

        #20 $finish;
    end

endmodule
