// Testbench for Part (a) FIR (based on your code style)
// - Verilog-2001 compatible
// - Prints x, x1, x2, products, and y each cycle
// - Dumps VCD for waveform viewing

`timescale 1ns/1ps

module tb_fir_part_a;

    reg clk;
    reg rst;

    reg  signed [15:0] x;
    reg  signed [15:0] a, b, c;
    wire signed [31:0] y;

    // DUT
    fir_part_a dut (
        .clk(clk),
        .rst(rst),
        .x(x),
        .a(a),
        .b(b),
        .c(c),
        .y(y)
    );

    // Clock: 100 MHz (10 ns period)
    initial begin
        clk = 1'b0;
        forever #5 clk = ~clk;
    end

    // Stimulus
    integer i;
    reg signed [15:0] seq [0:9];

    initial begin
        // Example coefficients (change if needed)
        a = 16'sd3;
        b = 16'sd2;
        c = 16'sd1;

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
        seq[9]=-16'sd2;

        // Reset + init
        rst = 1'b1;
        x   = 16'sd0;

        // Hold reset
        #20;
        rst = 1'b0;

        // Apply one sample per cycle (change at negedge)
        for (i = 0; i < 10; i = i + 1) begin
            @(negedge clk);
            x = seq[i];
        end

        // flush a few cycles
        repeat(5) @(negedge clk);

        $finish;
    end

    // Print internal signals (hierarchical access to DUT regs/wires)
    // Note: x1/x2 update on posedge, y is combinational from current x,x1,x2
    always @(posedge clk) begin
        $display("t=%0t rst=%b  x=%0d  x1=%0d  x2=%0d | prod_a=%0d prod_b=%0d prod_c=%0d | y=%0d",
                 $time, rst, x, dut.x1, dut.x2, dut.prod_a, dut.prod_b, dut.prod_c, y);
    end

    // Wave dump
    initial begin
        $dumpfile("tb_fir_part_a.vcd");
        $dumpvars(0, tb_fir_part_a);
    end

endmodule
