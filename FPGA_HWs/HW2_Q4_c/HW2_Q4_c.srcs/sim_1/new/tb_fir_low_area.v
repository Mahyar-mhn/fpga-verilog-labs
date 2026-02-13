// Testbench for Part (c): fir_low_area (Verilog-2001 compatible)
// NOTE: This design produces ONE output every 3 cycles.
// Drive x_valid=1 only when you want to load a NEW input sample.
// Here we load a new sample every 3 cycles (at phase==0).

`timescale 1ns/1ps

module tb_fir_low_area;

    parameter integer W  = 16;
    parameter integer CW = 16;

    reg  clk;
    reg  rst;

    reg  x_valid;
    reg  signed [W-1:0] x_in;

    wire y_valid;
    wire signed [W+CW+2-1:0] y_out;

    // DUT (example coefficients A=3, B=2, C=1)
    fir_low_area #(
        .W(W),
        .CW(CW),
        .A(16'sd3),
        .B(16'sd2),
        .C(16'sd1)
    ) dut (
        .clk(clk),
        .rst(rst),
        .x_valid(x_valid),
        .x_in(x_in),
        .y_valid(y_valid),
        .y_out(y_out)
    );

    // 100 MHz clock (10 ns period)
    initial begin
        clk = 1'b0;
        forever #5 clk = ~clk;
    end

    integer i;
    reg signed [W-1:0] seq [0:7];

    initial begin
        // Input samples (loaded only when x_valid=1)
        seq[0]=16'sd1;
        seq[1]=16'sd2;
        seq[2]=16'sd3;
        seq[3]=16'sd4;
        seq[4]=16'sd0;
        seq[5]=-16'sd1;
        seq[6]=16'sd2;
        seq[7]=16'sd1;

        // init
        rst     = 1'b1;
        x_in    = 0;
        x_valid = 1'b0;

        // reset
        #20;
        rst = 1'b0;

        // Apply new sample every 3 cycles:
        // phase sequence is 0,1,2,0,1,2,... so we pulse x_valid at phase==0.
        for (i = 0; i < 8; i = i + 1) begin
            // align updates on negedge so DUT sees stable values on posedge
            @(negedge clk);
            x_in    = seq[i];
            x_valid = 1'b1;     // load new sample at next posedge (phase 0)
            @(negedge clk);
            x_valid = 1'b0;     // keep low for phase 1
            @(negedge clk);
            x_valid = 1'b0;     // keep low for phase 2 (output happens on posedge)
        end

        // flush a bit
        repeat(6) @(negedge clk);

        $finish;
    end

    // Print on every posedge; highlight when y_valid pulses
    always @(posedge clk) begin
        if (y_valid)
            $display("t=%0t  y_valid=1  y_out=%0d", $time, y_out);
        else
            $display("t=%0t  y_valid=0  x_valid=%b  x_in=%0d  y_out=%0d",
                     $time, x_valid, x_in, y_out);
    end

    // VCD dump for GTKWave
    initial begin
        $dumpfile("tb_fir_low_area.vcd");
        $dumpvars(0, tb_fir_low_area);
    end

endmodule
