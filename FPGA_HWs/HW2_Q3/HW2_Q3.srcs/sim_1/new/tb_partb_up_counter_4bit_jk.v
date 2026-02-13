`timescale 1ns/1ps

module tb_partb_up_counter_4bit_jk;

    reg clk;
    reg rst;
    wire [3:0] q;

    up_counter_4bit_jk dut (
        .clk(clk),
        .rst(rst),
        .q(q)
    );

    // 10ns clock period
    initial clk = 1'b0;
    always #5 clk = ~clk;

    initial begin
        // Optional waveform dump (works in many simulators)
        $dumpfile("partb_up_counter_4bit_jk.vcd");
        $dumpvars(0, tb_partb_up_counter_4bit_jk);

        // init
        rst = 1'b1;

        // hold reset for 2 clock edges
        #12;          // not aligned on purpose
        rst = 1'b0;    // release reset

        // run long enough to see wrap-around (0 -> 15 -> 0)
        #200;

        // mid-run reset test
        rst = 1'b1;
        #20;
        rst = 1'b0;

        #100;
        $finish;
    end

    // Print at every rising edge
    always @(posedge clk) begin
        $display("t=%0t  rst=%b  q=%b (%0d)", $time, rst, q, q);
    end

endmodule
