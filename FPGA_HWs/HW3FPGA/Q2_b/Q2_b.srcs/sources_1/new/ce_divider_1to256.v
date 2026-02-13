`timescale 1ns / 1ps

// Clock-enable generator: produces a 1-cycle CE pulse every N clocks,
// where N = divisor = (div8 + 1) -> 1..256 times slower.
// No gated clock, same clk for all modules.

module ce_divider_1to256 (
    input  wire       clk,
    input  wire       rst_n,   // active-low reset
    input  wire [7:0] div8,    // 0..255  => divide by (div8+1)
    output reg        CE       // 1-clock-wide enable pulse
);

    reg [7:0] cnt;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            cnt <= 8'd0;
            CE  <= 1'b0;
        end else begin
            // default
            CE <= 1'b0;

            // When divisor is 1 (div8=0): pulse every cycle
            if (cnt == div8) begin
                cnt <= 8'd0;
                CE  <= 1'b1;   // one-cycle strobe
            end else begin
                cnt <= cnt + 8'd1;
            end
        end
    end

endmodule

