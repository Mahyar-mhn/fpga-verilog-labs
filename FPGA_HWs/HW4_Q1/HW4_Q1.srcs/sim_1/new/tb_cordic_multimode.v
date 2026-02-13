`timescale 1ns / 1ps

//==============================================================================
// Testbench for CORDIC
//==============================================================================
module tb_cordic_multimode;
    parameter WIDTH = 16;
    parameter FRAC_BITS = 14;
    parameter ITERATIONS = 14;
    
    reg clk, rst_n, start, mode;
    reg signed [WIDTH-1:0] x_in, y_in, z_in;
    wire signed [WIDTH-1:0] x_out, y_out, z_out;
    wire done;
    
    // Instantiate CORDIC
    cordic_multimode #(
        .WIDTH(WIDTH),
        .FRAC_BITS(FRAC_BITS),
        .ITERATIONS(ITERATIONS)
    ) dut (
        .clk(clk),
        .rst_n(rst_n),
        .start(start),
        .mode(mode),
        .x_in(x_in),
        .y_in(y_in),
        .z_in(z_in),
        .x_out(x_out),
        .y_out(y_out),
        .z_out(z_out),
        .done(done)
    );
    
    // Clock generation
    initial begin
        clk = 0;
        forever #5 clk = ~clk;
    end
    
    // Fixed-point conversion functions
    function signed [WIDTH-1:0] to_fixed;
        input real value;
        begin
            to_fixed = $rtoi(value * (2.0 ** FRAC_BITS));
        end
    endfunction
    
    function real to_real;
        input signed [WIDTH-1:0] fixed_val;
        begin
            to_real = $itor(fixed_val) / (2.0 ** FRAC_BITS);
        end
    endfunction
    
    // Test stimulus
    initial begin
        $display("=================================================================");
        $display("CORDIC Multi-Mode Testbench");
        $display("Format: Q2.14 (16-bit: 2 integer, 14 fractional)");
        $display("=================================================================\n");
        
        // Initialize
        rst_n = 0;
        start = 0;
        mode = 0;
        x_in = 0;
        y_in = 0;
        z_in = 0;
        
        #20 rst_n = 1;
        #10;
        
        //======================================================================
        // Test 1: Circular Mode - Calculate sin(30°) and cos(30°)
        //======================================================================
        $display("Test 1: Circular Mode - sin(30°) and cos(30°)");
        $display("-----------------------------------------------------------------");
        mode = 1;  // Circular
        x_in = to_fixed(0.6072);     // K factor for circular
        y_in = to_fixed(0.0);
        z_in = to_fixed(0.5236);     // 30° = ?/6 ? 0.5236 radians
        start = 1;
        #10 start = 0;
        
        wait(done);
        #10;
        $display("Input:  x0 = %f, y0 = %f, z0 = %f (30° in radians)", 
                 to_real(x_in), to_real(y_in), to_real(z_in));
        $display("Output: x  = %f (cos), y = %f (sin), z = %f", 
                 to_real(x_out), to_real(y_out), to_real(z_out));
        $display("Expected: cos(30°) ? 0.8660, sin(30°) ? 0.5000");
        $display("Error: cos = %f, sin = %f\n", 
                 to_real(x_out) - 0.8660, to_real(y_out) - 0.5000);
        
        #50;
        
        //======================================================================
        // Test 2: Circular Mode - Calculate sin(45°) and cos(45°)
        //======================================================================
        $display("Test 2: Circular Mode - sin(45°) and cos(45°)");
        $display("-----------------------------------------------------------------");
        mode = 1;  // Circular
        x_in = to_fixed(0.6072);
        y_in = to_fixed(0.0);
        z_in = to_fixed(0.7854);     // 45° = ?/4 ? 0.7854 radians
        start = 1;
        #10 start = 0;
        
        wait(done);
        #10;
        $display("Input:  x0 = %f, y0 = %f, z0 = %f (45° in radians)", 
                 to_real(x_in), to_real(y_in), to_real(z_in));
        $display("Output: x  = %f (cos), y = %f (sin), z = %f", 
                 to_real(x_out), to_real(y_out), to_real(z_out));
        $display("Expected: cos(45°) ? 0.7071, sin(45°) ? 0.7071");
        $display("Error: cos = %f, sin = %f\n", 
                 to_real(x_out) - 0.7071, to_real(y_out) - 0.7071);
        
        #50;
        
        //======================================================================
        // Test 3: Linear Mode - Multiplication (3 × 0.5)
        //======================================================================
        $display("Test 3: Linear Mode - Multiplication (3 × 0.5)");
        $display("-----------------------------------------------------------------");
        mode = 0;  // Linear
        x_in = to_fixed(0.5);        // Multiplicand
        y_in = to_fixed(0.0);
        z_in = to_fixed(1.5);        // Multiplier (scaled)
        start = 1;
        #10 start = 0;
        
        wait(done);
        #10;
        $display("Input:  x0 = %f, y0 = %f, z0 = %f", 
                 to_real(x_in), to_real(y_in), to_real(z_in));
        $display("Output: x  = %f, y = %f (result), z = %f", 
                 to_real(x_out), to_real(y_out), to_real(z_out));
        $display("Expected: y ? 0.75 (0.5 × 1.5)");
        $display("Error: %f\n", to_real(y_out) - 0.75);
        
        #50;
        
        //======================================================================
        // Test 4: Circular Mode - sin(60°) and cos(60°)
        //======================================================================
        $display("Test 4: Circular Mode - sin(60°) and cos(60°)");
        $display("-----------------------------------------------------------------");
        mode = 1;
        x_in = to_fixed(0.6072);
        y_in = to_fixed(0.0);
        z_in = to_fixed(1.0472);     // 60° = ?/3 ? 1.0472 radians
        start = 1;
        #10 start = 0;
        
        wait(done);
        #10;
        $display("Input:  x0 = %f, y0 = %f, z0 = %f (60° in radians)", 
                 to_real(x_in), to_real(y_in), to_real(z_in));
        $display("Output: x  = %f (cos), y = %f (sin), z = %f", 
                 to_real(x_out), to_real(y_out), to_real(z_out));
        $display("Expected: cos(60°) ? 0.5000, sin(60°) ? 0.8660");
        $display("Error: cos = %f, sin = %f\n", 
                 to_real(x_out) - 0.5000, to_real(y_out) - 0.8660);
        
        #50;
        
        $display("=================================================================");
        $display("Test Complete!");
        $display("=================================================================");
        #100 $finish;
    end
    
    // Optional: Waveform dump
    initial begin
        $dumpfile("cordic_multimode.vcd");
        $dumpvars(0, tb_cordic_multimode);
    end
    
endmodule