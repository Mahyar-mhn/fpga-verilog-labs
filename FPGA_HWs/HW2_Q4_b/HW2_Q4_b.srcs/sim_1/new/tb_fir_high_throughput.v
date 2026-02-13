// Testbench for Part (b): fir_high_throughput (Verilog-2001 compatible)
`timescale 1ns/1ps

module tb_fir_high_throughput;

    parameter integer W  = 16;
    parameter integer CW = 16;

    reg  clk;
    reg  rst;
    reg  signed [W-1:0] x_in;
    wire signed [W+CW+2-1:0] y_out;

    // DUT (example coefficients A=3, B=2, C=1)
    fir_high_throughput #(
        .W(W),
        .CW(CW),
        .A(16'sd3),
        .B(16'sd2),
        .C(16'sd1)
    ) dut (
        .clk(clk),
        .rst(rst),
        .x_in(x_in),
        .y_out(y_out)
    );

    // 100 MHz clock (10 ns period)
    initial begin
        clk = 1'b0;
        forever #5 clk = ~clk;
    end

    integer i;
    reg signed [W-1:0] seq [0:11];

    initial begin
        // Input samples
        seq[0]=16'sd1;
        seq[1]=16'sd2;
        seq[2]=16'sd3;
        seq[3]=16'sd4;
        seq[4]=16'sd0;
        seq[5]=-16'sd1;
        seq[6]=16'sd2;
        seq[7]=16'sd1;
        seq[8]=16'sd5;
        seq[9]=16'sd0;
        seq[10]=16'sd1;
        seq[11]=-16'sd2;

        // init + reset
        rst  = 1'b1;
        x_in = 0;

        // hold reset
        #20;
        rst = 1'b0;

        // Apply 1 sample per cycle (change at negedge)
        for (i = 0; i < 12; i = i + 1) begin
            @(negedge clk);
            x_in = seq[i];
        end

        // Let pipeline flush (pipeline depth ~3 plus delay line fill)
        repeat(8) @(negedge clk);

        $finish;
    end

    // Print every rising edge
    always @(posedge clk) begin
        $display("t=%0t  rst=%b  x_in=%0d  y_out=%0d", $time, rst, x_in, y_out);
    end

    // Dump waves for GTKWave
    initial begin
        $dumpfile("tb_fir_high_throughput.vcd");
        $dumpvars(0, tb_fir_high_throughput);
    end

endmodule
