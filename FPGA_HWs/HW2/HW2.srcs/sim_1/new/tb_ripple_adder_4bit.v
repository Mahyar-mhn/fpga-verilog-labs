`timescale 1ns / 1ps
// Mahyar Mohammadian
// 40131874
// Question 2

module tb_ripple_adder_4bit;

    reg  [3:0] A, B;
    reg        cin;
    wire [3:0] SUM;
    wire       cout;

    // DUT
    ripple_adder_4bit dut (
        .A(A),
        .B(B),
        .cin(cin),
        .SUM(SUM),
        .cout(cout)
    );

    initial begin
        $display(" A   B  cin | cout SUM");

        // Test case 1
        A = 4'b0000; B = 4'b0000; cin = 0; #5;
        $display("%b %b  %b  |  %b    %b", A, B, cin, cout, SUM);

        // Test case 2
        A = 4'b0011; B = 4'b0101; cin = 0; #5;
        $display("%b %b  %b  |  %b    %b", A, B, cin, cout, SUM);

        // Test case 3 (with carry-in)
        A = 4'b0111; B = 4'b0001; cin = 1; #5;
        $display("%b %b  %b  |  %b    %b", A, B, cin, cout, SUM);

        // Test case 4 (overflow)
        A = 4'b1111; B = 4'b0001; cin = 0; #5;
        $display("%b %b  %b  |  %b    %b", A, B, cin, cout, SUM);

        // Test case 5 (random)
        A = 4'b1010; B = 4'b0101; cin = 1; #5;
        $display("%b %b  %b  |  %b    %b", A, B, cin, cout, SUM);

        $finish;
    end

endmodule

