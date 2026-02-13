`timescale 1ns / 1ps

//==============================================================================
// Multi-Mode CORDIC Module (Rotation Mode)
// Supports Circular (m=1) and Linear (m=0) modes
// Fixed-point: Q2.14 format (16 bits: 2 integer + 14 fractional)
// Sequential architecture with resource sharing
//==============================================================================

module cordic_multimode #(
    parameter WIDTH = 16,      // Total bit width
    parameter FRAC_BITS = 14,  // Fractional bits
    parameter ITERATIONS = 14  // Number of iterations
)(
    input  wire                 clk,
    input  wire                 rst_n,
    input  wire                 start,
    input  wire                 mode,      // 1=circular, 0=linear
    input  wire signed [WIDTH-1:0] x_in,
    input  wire signed [WIDTH-1:0] y_in,
    input  wire signed [WIDTH-1:0] z_in,
    output reg  signed [WIDTH-1:0] x_out,
    output reg  signed [WIDTH-1:0] y_out,
    output reg  signed [WIDTH-1:0] z_out,
    output reg                  done
);

    //==========================================================================
    // State Machine
    //==========================================================================
    localparam IDLE    = 2'b00;
    localparam COMPUTE = 2'b01;
    localparam FINISH  = 2'b10;
    
    reg [1:0] state;
    reg [4:0] iter_count;
    
    //==========================================================================
    // CORDIC Variables
    //==========================================================================
    reg signed [WIDTH-1:0] x_reg, y_reg, z_reg;
    reg signed [WIDTH-1:0] x_shifted, y_shifted;
    wire signed [WIDTH-1:0] atan_value;
    wire signed [WIDTH-1:0] w_value;
    
    //==========================================================================
    // Arctangent ROM for Circular Mode (arctan(2^-k) in Q2.14 format)
    // Values are: arctan(2^-k) * 2^14 for k=0 to 13
    //==========================================================================
    function signed [WIDTH-1:0] get_atan;
        input [4:0] k;
        begin
            case(k)
                5'd0:  get_atan = 16'sd12868;  // arctan(1) = 0.7854
                5'd1:  get_atan = 16'sd7596;   // arctan(0.5) = 0.4636
                5'd2:  get_atan = 16'sd4014;   // arctan(0.25) = 0.2450
                5'd3:  get_atan = 16'sd2037;   // arctan(0.125) = 0.1244
                5'd4:  get_atan = 16'sd1022;   // arctan(0.0625) = 0.0624
                5'd5:  get_atan = 16'sd512;    // arctan(0.03125) = 0.0312
                5'd6:  get_atan = 16'sd256;    // arctan(0.015625) = 0.0156
                5'd7:  get_atan = 16'sd128;    // arctan(0.0078125) = 0.0078
                5'd8:  get_atan = 16'sd64;     // arctan(0.00390625) = 0.0039
                5'd9:  get_atan = 16'sd32;     // arctan(0.001953125) = 0.0020
                5'd10: get_atan = 16'sd16;     // arctan(0.0009765625) = 0.0010
                5'd11: get_atan = 16'sd8;      // arctan(0.00048828125) = 0.0005
                5'd12: get_atan = 16'sd4;      // arctan(0.000244140625) = 0.0002
                5'd13: get_atan = 16'sd2;      // arctan(0.0001220703125) = 0.0001
                default: get_atan = 16'sd0;
            endcase
        end
    endfunction
    
    //==========================================================================
    // W values for Linear and Circular modes (2^-k in Q2.14 format)
    //==========================================================================
    function signed [WIDTH-1:0] get_w;
        input mode_sel;
        input [4:0] k;
        begin
            if (mode_sel) begin  // Circular mode: arctan(2^-k)
                get_w = get_atan(k);
            end else begin       // Linear mode: 2^-k
                get_w = (16'sd16384 >>> k);  // 1.0 in Q2.14 = 16384, then shift
            end
        end
    endfunction
    
    assign atan_value = get_atan(iter_count);
    assign w_value = get_w(mode, iter_count);
    
    //==========================================================================
    // Direction signal (d_n = sign of z)
    //==========================================================================
    wire d_n;
    assign d_n = (z_reg[WIDTH-1] == 1'b0) ? 1'b1 : 1'b0;  // d_n = +1 if z>=0, -1 if z<0
    
    //==========================================================================
    // Main CORDIC State Machine
    //==========================================================================
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state <= IDLE;
            iter_count <= 5'd0;
            x_reg <= 16'd0;
            y_reg <= 16'd0;
            z_reg <= 16'd0;
            x_out <= 16'd0;
            y_out <= 16'd0;
            z_out <= 16'd0;
            done <= 1'b0;
        end else begin
            case (state)
                IDLE: begin
                    done <= 1'b0;
                    if (start) begin
                        x_reg <= x_in;
                        y_reg <= y_in;
                        z_reg <= z_in;
                        iter_count <= 5'd0;
                        state <= COMPUTE;
                    end
                end
                
                COMPUTE: begin
                    // Perform CORDIC iteration
                    // Compute shifted values
                    x_shifted = x_reg >>> iter_count;
                    y_shifted = y_reg >>> iter_count;
                    
                    // Update based on direction
                    if (d_n) begin  // z >= 0, rotate counterclockwise
                        if (mode) begin  // Circular
                            x_reg <= x_reg - y_shifted;
                            y_reg <= y_reg + x_shifted;
                        end else begin   // Linear
                            x_reg <= x_reg;
                            y_reg <= y_reg + x_shifted;
                        end
                        z_reg <= z_reg - w_value;
                    end else begin      // z < 0, rotate clockwise
                        if (mode) begin  // Circular
                            x_reg <= x_reg + y_shifted;
                            y_reg <= y_reg - x_shifted;
                        end else begin   // Linear
                            x_reg <= x_reg;
                            y_reg <= y_reg - x_shifted;
                        end
                        z_reg <= z_reg + w_value;
                    end
                    
                    // Increment iteration counter
                    if (iter_count == ITERATIONS - 1) begin
                        state <= FINISH;
                    end else begin
                        iter_count <= iter_count + 1;
                    end
                end
                
                FINISH: begin
                    x_out <= x_reg;
                    y_out <= y_reg;
                    z_out <= z_reg;
                    done <= 1'b1;
                    state <= IDLE;
                end
                
                default: state <= IDLE;
            endcase
        end
    end

endmodule