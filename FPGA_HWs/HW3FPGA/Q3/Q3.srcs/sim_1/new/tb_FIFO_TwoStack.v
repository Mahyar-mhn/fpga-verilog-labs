`timescale 1ns/1ps

module tb_FIFO_TwoStack;

    parameter DATA_WIDTH = 8;
    parameter DEPTH      = 8;
    parameter CLK_PERIOD = 10;

    reg clk, rst_n;
    reg wr_en, rd_en;
    reg [DATA_WIDTH-1:0] data_in;

    wire [DATA_WIDTH-1:0] data_out;
    wire empty, full;
    wire [$clog2(DEPTH):0] count;

    FIFO_TwoStack #(
        .DATA_WIDTH(DATA_WIDTH),
        .DEPTH(DEPTH)
    ) dut (
        .clk(clk), .rst_n(rst_n),
        .wr_en(wr_en), .rd_en(rd_en),
        .data_in(data_in),
        .data_out(data_out),
        .empty(empty), .full(full),
        .count(count)
    );

    // Clock
    initial begin
        clk = 0;
        forever #(CLK_PERIOD/2) clk = ~clk;
    end

    // Reset
    task do_reset;
    begin
        rst_n = 0;
        wr_en = 0;
        rd_en = 0;
        data_in = 0;
        #(2*CLK_PERIOD);
        rst_n = 1;
        #(CLK_PERIOD);
    end
    endtask

    // Write one value
    task fifo_write(input [DATA_WIDTH-1:0] v);
    begin
        @(negedge clk);
        if (full) $display("[%0t] WRITE blocked: FULL", $time);
        wr_en = 1;
        data_in = v;
        @(posedge clk);
        @(negedge clk);
        wr_en = 0;
        data_in = 0;
    end
    endtask

    // Read one value (wait worst-case for transfer+read to complete)
    task fifo_read(output [DATA_WIDTH-1:0] v);
        integer k;
        integer WAIT_CYCLES;
    begin
        WAIT_CYCLES = 2*DEPTH + 4;

        @(negedge clk);
        if (empty) begin
            $display("[%0t] READ blocked: EMPTY", $time);
            v = 'hx;
            rd_en = 0;
        end else begin
            rd_en = 1;
        end

        @(posedge clk);
        @(negedge clk);
        rd_en = 0;

        // wait enough cycles for worst-case transfer + pop + output latch
        for (k = 0; k < WAIT_CYCLES; k = k + 1)
            @(posedge clk);

        v = data_out;
    end
    endtask

    integer i;
    reg [DATA_WIDTH-1:0] r;

    initial begin
        do_reset();

        // Test 1
        $display("\nTEST 1: Write 1..5, then read 5 (expect 1..5)");
        for (i = 1; i <= 5; i = i + 1)
            fifo_write(i[DATA_WIDTH-1:0]);

        for (i = 1; i <= 5; i = i + 1) begin
            fifo_read(r);
            $display("Read: %0d (expected %0d)", r, i);
        end

        $display("\nDONE");
        #(5*CLK_PERIOD);
        $finish;
    end

endmodule
