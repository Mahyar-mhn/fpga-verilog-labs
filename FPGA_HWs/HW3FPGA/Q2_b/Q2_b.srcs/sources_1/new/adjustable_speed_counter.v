`timescale 1ns / 1ps

// Adjustable-speed counter using CE from part (A).
// Same system clock, no gated clock: counter updates only when CE=1.

module adjustable_speed_counter #(
    parameter WIDTH = 8
)(
    input  wire             clk,
    input  wire             rst_n,   // active-low reset
    input  wire [7:0]       div8,    // 0..255 => update every (div8+1) clocks
    output reg  [WIDTH-1:0] count
);

    wire CE;

    // CE generator (from part A)
    ce_divider_1to256 u_ce (
        .clk  (clk),
        .rst_n(rst_n),
        .div8 (div8),
        .CE   (CE)
    );

    // Counter runs only on CE pulses
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n)
            count <= {WIDTH{1'b0}};
        else if (CE)
            count <= count + {{(WIDTH-1){1'b0}}, 1'b1};
    end

endmodule

