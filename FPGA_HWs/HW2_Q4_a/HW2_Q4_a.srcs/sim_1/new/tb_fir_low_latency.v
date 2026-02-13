// Testbench for Part (a): fir_low_latency (Verilog-2001 compatible)
`timescale 1ns/1ps

module tb_fir_low_latency;

    // match DUT parameters
    parameter integer W  = 16;
    parameter integer CW = 16;

    reg  clk;
    reg  rst;
    reg  signed [W-1:0] x_in;
    wire signed [W+CW+2-1:0] y_out;

    // DUT instance (A=3, B=2, C=1)
    fir_low_latency #(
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

    // clock: 100 MHz (period 10 ns)
    initial begin
        clk = 1'b0;
        forever #5 clk = ~clk;
    end

    // stimulus
    integer i;
    reg signed [W-1:0] seq [0:7];

    initial begin
        // sample sequence
        seq[0]=16'sd1;
        seq[1]=16'sd2;
        seq[2]=16'sd3;
        seq[3]=16'sd4;
        seq[4]=16'sd0;
        seq[5]=-16'sd1;
        seq[6]=16'sd2;
        seq[7]=16'sd1;

        // init
        rst  = 1'b1;
        x_in = 0;

        // hold reset for a bit
        #20;
        rst = 1'b0;

        // apply inputs one per cycle (change on negedge for clean setup)
        for (i = 0; i < 8; i = i + 1) begin
            @(negedge clk);
            x_in = seq[i];
        end

        // let pipeline flush a few cycles
        repeat(6) @(negedge clk);

        $finish;
    end

    // console output each cycle
    // Note: y_out is registered in DUT, so it reflects sums from previous cycle
    always @(posedge clk) begin
        $display("t=%0t  rst=%b  x_in=%0d  y_out=%0d", $time, rst, x_in, y_out);
    end

    // optional: VCD dump for GTKWave
    initial begin
        $dumpfile("tb_fir_low_latency.vcd");
        $dumpvars(0, tb_fir_low_latency);
    end

endmodule
