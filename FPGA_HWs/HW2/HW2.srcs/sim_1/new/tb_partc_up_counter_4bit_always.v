`timescale 1ns / 1ps

`timescale 1ns/1ps

module tb_partc_up_counter_4bit_always;

    reg clk;
    reg rst;
    wire [3:0] q;

    up_counter_4bit_always dut (
        .clk(clk),
        .rst(rst),
        .q(q)
    );

    // Clock: 10ns period
    initial clk = 1'b0;
    always #5 clk = ~clk;

    initial begin
        // Wave dump (works in most simulators)
        $dumpfile("partc_up_counter_4bit_always.vcd");
        $dumpvars(0, tb_partc_up_counter_4bit_always);

        // init
        rst = 1'b1;

        // keep reset high for a couple cycles, then release
        #20 rst = 1'b0;

        // run enough cycles to see wrap-around
        #200;

        // mid-run reset test
        rst = 1'b1;
        #20 rst = 1'b0;

        #120;
        $finish;
    end

    // Print each rising edge
    always @(posedge clk) begin
        $display("t=%0t  rst=%b  q=%b (%0d)", $time, rst, q, q);
    end

endmodule
