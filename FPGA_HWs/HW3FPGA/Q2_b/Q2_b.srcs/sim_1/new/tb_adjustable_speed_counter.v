`timescale 1ns/1ps
module tb_adjustable_speed_counter;

    reg        clk, rst_n;
    reg [7:0]  div8;
    wire [7:0] count;

    adjustable_speed_counter #(.WIDTH(8)) dut (
        .clk(clk), .rst_n(rst_n), .div8(div8), .count(count)
    );

    always #5 clk = ~clk;

    initial begin
        clk = 0; rst_n = 0; div8 = 0;
        #20 rst_n = 1;

        // fast (every cycle)
        div8 = 8'd0;
        repeat (10) @(posedge clk);

        // slower (every 4 cycles)
        div8 = 8'd3;
        repeat (40) @(posedge clk);

        // slower (every 8 cycles)
        div8 = 8'd7;
        repeat (64) @(posedge clk);

        $finish;
    end

    initial begin
        $monitor("t=%0t div8=%0d count=%0d", $time, div8, count);
    end

endmodule
