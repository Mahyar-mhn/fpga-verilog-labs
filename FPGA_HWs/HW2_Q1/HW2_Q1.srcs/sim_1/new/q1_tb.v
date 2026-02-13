`timescale 1ns/1ps
// Mahyar Mohammadian
// 40131874
// tb file for question 1

module q1_tb;

    reg a;
    reg b;
    reg c;
    reg clk;

    wire q1;
    wire q2;

    // Instantiate the DUT (Device Under Test)
    q1 uut (
        .a(a),
        .b(b),
        .c(c),
        .clk(clk),
        .q1(q1),
        .q2(q2)
    );

    // Clock generation: 10 ns period
    always #5 clk = ~clk;

    initial begin
        // Initialize signals
        clk = 0;
        a   = 0;
        b   = 0;
        c   = 0;

        // Monitor values
        $monitor("Time=%0t | a=%b b=%b c=%b | q1=%b q2=%b",
                  $time, a, b, c, q1, q2);

        // Apply test vectors
        #10 a=0; b=0; c=0;
        #10 a=1; b=0; c=1;
        #10 a=1; b=1; c=0;
        #10 a=0; b=1; c=1;
        #10 a=1; b=1; c=1;
        #10 a=0; b=0; c=1;

        #20 $finish;
    end

endmodule
