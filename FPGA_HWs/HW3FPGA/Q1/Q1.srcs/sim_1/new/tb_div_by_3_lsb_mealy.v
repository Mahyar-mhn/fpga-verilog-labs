`timescale 1ns/1ps

module tb_div_by_3_lsb_mealy;

    reg  clk;
    reg  rst_n;
    reg  bit_in;
    reg  en;
    wire REM;

    // DUT
    div_by_3_lsb_mealy dut (
        .clk   (clk),
        .rst_n (rst_n),
        .bit_in(bit_in),
        .en    (en),
        .REM   (REM)
    );

    // Clock: 10 ns period
    always #5 clk = ~clk;

    // Task: send a binary number LSB-first (and reset before each number)
    task send_number;
        input integer value;
        input integer width;
        integer i;
        begin
            // IMPORTANT: reset FSM so each number starts fresh
            @(negedge clk);
            rst_n  = 1'b0;
            en     = 1'b0;
            bit_in = 1'b0;

            @(negedge clk);
            rst_n  = 1'b1;

            $display("\nSending value = %0d (width = %0d bits)", value, width);

            for (i = 0; i < width; i = i + 1) begin
                @(negedge clk);
                en     = 1'b1;
                bit_in = value[i]; // LSB first

                @(posedge clk);
                $display("  bit %0d = %b, REM = %b", i, bit_in, REM);
            end

            // stop feeding bits
            @(negedge clk);
            en     = 1'b0;
            bit_in = 1'b0;

            // final result
            @(posedge clk);
            if (REM == 1'b0)
                $display("  ==> RESULT: divisible by 3");
            else
                $display("  ==> RESULT: NOT divisible by 3");
        end
    endtask

    initial begin
        // init
        clk    = 0;
        en     = 0;
        bit_in = 0;
        rst_n  = 0;

        // global reset once at start
        #20;
        rst_n = 1;

        // Tests
        send_number(3,  4);  // divisible
        send_number(5,  4);  // not
        send_number(6,  4);  // divisible
        send_number(7,  4);  // not
        send_number(12, 4);  // divisible
        send_number(13, 4);  // not

        #50;
        $finish;
    end

endmodule
