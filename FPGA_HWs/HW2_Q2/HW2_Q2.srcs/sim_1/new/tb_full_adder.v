`timescale 1ns/1ps
// Mahyar Mohammadian
// 40131874
// tb


module tb_full_adder;

    reg a, b, ci;
    wire s, co;

    // DUT
    full_adder dut (
        .a(a),
        .b(b),
        .ci(ci),
        .s(s),
        .co(co)
    );

    integer i;

    initial begin
        $display("a b ci | s co");

        // Test all 8 combinations
        for (i = 0; i < 8; i = i + 1) begin
            {a, b, ci} = i[2:0];
            #5;
            $display("%b %b  %b | %b  %b", a, b, ci, s, co);
        end

        $finish;
    end

endmodule
