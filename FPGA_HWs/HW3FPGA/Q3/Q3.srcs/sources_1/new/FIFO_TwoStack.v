`timescale 1ns / 1ps

module FIFO_TwoStack #(
    parameter DATA_WIDTH = 8,
    parameter DEPTH      = 16,
    parameter ADDR_WIDTH = $clog2(DEPTH)
)(
    input  wire                  clk,
    input  wire                  rst_n,
    input  wire                  wr_en,
    input  wire                  rd_en,
    input  wire [DATA_WIDTH-1:0] data_in,
    output reg  [DATA_WIDTH-1:0] data_out,
    output wire                  empty,
    output wire                  full,
    output wire [ADDR_WIDTH:0]   count
);

    // Stack control
    reg push_a, pop_a;
    reg push_b, pop_b;

    wire [DATA_WIDTH-1:0] data_out_a, data_out_b;
    wire empty_a, full_a, empty_b, full_b;
    wire [ADDR_WIDTH:0] count_a, count_b;

    // Two stacks: A=input, B=output
    Stack #(.DATA_WIDTH(DATA_WIDTH), .DEPTH(DEPTH)) StackA (
        .clk(clk), .rst_n(rst_n),
        .push(push_a), .pop(pop_a),
        .data_in(data_in),
        .data_out(data_out_a),
        .empty(empty_a), .full(full_a),
        .count(count_a)
    );

    Stack #(.DATA_WIDTH(DATA_WIDTH), .DEPTH(DEPTH)) StackB (
        .clk(clk), .rst_n(rst_n),
        .push(push_b), .pop(pop_b),
        .data_in(data_out_a),          // NOTE: we will push one cycle AFTER pop_a
        .data_out(data_out_b),
        .empty(empty_b), .full(full_b),
        .count(count_b)
    );

    // FIFO status
    assign count = count_a + count_b;
    assign empty = (count == 0);
    assign full  = (count == DEPTH);

    // We need to remember a read request while we transfer
    reg rd_pending;

    // Number of items left to move from A->B during transfer
    reg [ADDR_WIDTH:0] remaining;

    // FSM states
    localparam S_IDLE      = 3'd0;
    localparam S_XFER_POP  = 3'd1; // assert pop_a (data_out_a valid next cycle)
    localparam S_XFER_PUSH = 3'd2; // assert push_b using data_out_a
    localparam S_READ_POP  = 3'd3; // assert pop_b (data_out_b valid next cycle)
    localparam S_READ_OUT  = 3'd4; // latch data_out_b into data_out

    reg [2:0] state, next_state;

    // Sequential
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state      <= S_IDLE;
            rd_pending <= 1'b0;
            remaining  <= { (ADDR_WIDTH+1){1'b0} };
            data_out   <= { DATA_WIDTH{1'b0} };
        end else begin
            state <= next_state;

            // Start transfer bookkeeping when a read arrives and B is empty but A has data
            if (state == S_IDLE) begin
                if (rd_en && empty_b && !empty_a) begin
                    rd_pending <= 1'b1;
                    remaining  <= count_a;   // move all from A to B
                end else if (rd_en && !empty_b) begin
                    rd_pending <= 1'b0;      // direct read path
                end
            end

            // Each PUSH to B moves one element
            if (state == S_XFER_PUSH && push_b) begin
                if (remaining != 0)
                    remaining <= remaining - 1'b1;
            end

            // Latch output one cycle after pop_b
            if (state == S_READ_OUT) begin
                data_out <= data_out_b;
                rd_pending <= 1'b0;
            end
        end
    end

    // Combinational
    always @(*) begin
        // defaults
        push_a = 1'b0; pop_a = 1'b0;
        push_b = 1'b0; pop_b = 1'b0;
        next_state = state;

        case (state)

            S_IDLE: begin
                // Write always goes to A
                if (wr_en && !full) begin
                    push_a = 1'b1;
                end

                // Read behavior
                if (rd_en && !empty) begin
                    if (!empty_b) begin
                        // Pop B, then next cycle latch output
                        next_state = S_READ_POP;
                    end else begin
                        // Need transfer first
                        next_state = S_XFER_POP;
                    end
                end
            end

            // Pop A (data_out_a becomes valid next cycle)
            S_XFER_POP: begin
                if (!empty_a) begin
                    pop_a = 1'b1;
                    next_state = S_XFER_PUSH;
                end else begin
                    // nothing to move; proceed to read if pending
                    next_state = rd_pending ? S_READ_POP : S_IDLE;
                end
            end

            // Push B using data_out_a from the *previous* pop
            S_XFER_PUSH: begin
                if (!full_b) begin
                    push_b = 1'b1;

                    // If last element moved, go do the pending read
                    if (remaining <= 1)
                        next_state = rd_pending ? S_READ_POP : S_IDLE;
                    else
                        next_state = S_XFER_POP;
                end
            end

            // Pop B (data_out_b becomes valid next cycle)
            S_READ_POP: begin
                if (!empty_b) begin
                    pop_b = 1'b1;
                end
                next_state = S_READ_OUT;
            end

            // Latch output
            S_READ_OUT: begin
                next_state = S_IDLE;
            end

            default: next_state = S_IDLE;
        endcase
    end

endmodule
