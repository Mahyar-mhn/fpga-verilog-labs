`timescale 1ns / 1ps

// -----------------------------
// STACK (given style, synchronous data_out)
// -----------------------------
module Stack #(
    parameter DATA_WIDTH = 8,
    parameter DEPTH      = 16,
    parameter ADDR_WIDTH = $clog2(DEPTH)
)(
    input  wire                  clk,
    input  wire                  rst_n,
    input  wire                  push,
    input  wire                  pop,
    input  wire [DATA_WIDTH-1:0] data_in,
    output reg  [DATA_WIDTH-1:0] data_out,
    output wire                  empty,
    output wire                  full,
    output wire [ADDR_WIDTH:0]   count
);

    reg [DATA_WIDTH-1:0] mem [0:DEPTH-1];
    reg [ADDR_WIDTH:0]   sp; // 0..DEPTH

    assign empty = (sp == 0);
    assign full  = (sp == DEPTH);
    assign count = sp;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            sp       <= 0;
            data_out <= 0;
        end else begin
            // Push only
            if (push && !full && !pop) begin
                mem[sp] <= data_in;
                sp      <= sp + 1'b1;
            end
            // Pop only
            else if (pop && !empty && !push) begin
                sp       <= sp - 1'b1;
                data_out <= mem[sp - 1'b1];  // popped item
            end
            // Simultaneous push+pop (replace top)
            else if (push && pop && !empty) begin
                mem[sp - 1'b1] <= data_in;
                data_out       <= mem[sp - 1'b1];
            end
            // Keep showing current top (optional)
            else if (!empty) begin
                data_out <= mem[sp - 1'b1];
            end
        end
    end

endmodule
