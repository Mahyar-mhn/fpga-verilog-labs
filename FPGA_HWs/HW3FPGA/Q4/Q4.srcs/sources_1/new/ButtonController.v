`timescale 1ns / 1ps

// Smart Button Controller with Synchronization and Debouncing
// Addresses:
// 1. Asynchronous button input via double-flop synchronizer
// 2. Mechanical bounce via debounce counter
// 3. Multiple transitions via edge detection (one pulse per press)

module ButtonController #(
    parameter CLK_FREQ = 50_000_000,           // 50 MHz clock
    parameter DEBOUNCE_TIME_MS = 20,           // 20ms debounce time
    parameter ACTIVE_CYCLES = 10               // Active state duration
)(
    input wire clk,
    input wire rst_n,
    input wire button_raw,                     // Asynchronous button input
    output reg appliance_on,                   // Appliance control signal
    output reg error_flag,                     // Error indicator
    output reg [1:0] state_out                 // For debugging/monitoring
);

    // ========================================================================
    // State Encoding
    // ========================================================================
    localparam [1:0] RESET  = 2'b00;
    localparam [1:0] IDLE   = 2'b01;
    localparam [1:0] ACTIVE = 2'b10;
    localparam [1:0] ERROR  = 2'b11;
    
    reg [1:0] current_state, next_state;
    
    // ========================================================================
    // Asynchronous Input Synchronization
    // ========================================================================
    // Two-stage synchronizer to eliminate metastability
    // This addresses issue (a): asynchronous button input
    reg button_sync1;  // First flip-flop - may be metastable
    reg button_sync2;  // Second flip-flop - stable synchronized signal
    
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            button_sync1 <= 1'b0;
            button_sync2 <= 1'b0;
        end else begin
            button_sync1 <= button_raw;     // Capture async signal
            button_sync2 <= button_sync1;   // Re-register for stability
        end
    end
    
    // ========================================================================
    // Debouncing Logic
    // ========================================================================
    // This addresses issue (b): mechanical bounce causing multiple transitions
    // Button must be stable for DEBOUNCE_TIME before being recognized
    
    localparam DEBOUNCE_COUNT = (CLK_FREQ / 1000) * DEBOUNCE_TIME_MS;
    localparam COUNTER_WIDTH = $clog2(DEBOUNCE_COUNT + 1);
    
    reg [COUNTER_WIDTH-1:0] debounce_counter;
    reg button_debounced;     // Stable debounced button state
    reg button_prev;          // Previous debounced state for edge detection
    
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            debounce_counter <= 0;
            button_debounced <= 1'b0;
        end else begin
            // If synchronized button matches current debounced state
            if (button_sync2 == button_debounced) begin
                debounce_counter <= 0;
            end
            // If button state is different, start/continue counting
            else begin
                if (debounce_counter < DEBOUNCE_COUNT) begin
                    debounce_counter <= debounce_counter + 1;
                end else begin
                    // Button has been stable for debounce time
                    button_debounced <= button_sync2;
                    debounce_counter <= 0;
                end
            end
        end
    end
    
    // ========================================================================
    // Edge Detection
    // ========================================================================
    // This addresses issue (c): Generate single pulse on button press
    // Ensures only ONE state transition per physical button press
    
    reg button_pressed;  // Single-cycle pulse on rising edge
    
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            button_prev <= 1'b0;
            button_pressed <= 1'b0;
        end else begin
            button_prev <= button_debounced;
            // Detect rising edge (button press)
            button_pressed <= button_debounced && !button_prev;
        end
    end
    
    // ========================================================================
    // Active State Timer
    // ========================================================================
    // Counts 10 cycles in ACTIVE state
    
    reg [3:0] active_counter;  // Sufficient for counting to 10
    wire active_timer_done = (active_counter == ACTIVE_CYCLES - 1);
    
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            active_counter <= 0;
        end else begin
            if (current_state == ACTIVE) begin
                if (active_counter < ACTIVE_CYCLES - 1) begin
                    active_counter <= active_counter + 1;
                end
            end else begin
                active_counter <= 0;
            end
        end
    end
    
    // ========================================================================
    // State Machine - Sequential Logic
    // ========================================================================
    // All transitions are synchronous to clock
    
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            current_state <= RESET;
        end else begin
            current_state <= next_state;
        end
    end
    
    // ========================================================================
    // State Machine - Combinational Logic
    // ========================================================================
    // Determines next state based on current state and inputs
    
    always @(*) begin
        // Default: stay in current state (prevents latches)
        next_state = current_state;
        
        case (current_state)
            RESET: begin
                // Automatically transition to IDLE on next clock
                next_state = IDLE;
            end
            
            IDLE: begin
                // Wait for button press event
                if (button_pressed) begin
                    next_state = ACTIVE;
                end
            end
            
            ACTIVE: begin
                // Check for button press during active period (error condition)
                if (button_pressed) begin
                    next_state = ERROR;
                end
                // Check if active period has completed
                else if (active_timer_done) begin
                    next_state = IDLE;
                end
                // Otherwise stay in ACTIVE
            end
            
            ERROR: begin
                // Remain in ERROR until reset
                // Only reset can exit this state
                next_state = ERROR;
            end
            
            default: begin
                next_state = RESET;
            end
        endcase
    end
    
    // ========================================================================
    // Output Logic
    // ========================================================================
    // All outputs are registered to avoid glitches
    
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            appliance_on <= 1'b0;
            error_flag <= 1'b0;
            state_out <= RESET;
        end else begin
            state_out <= current_state;
            
            case (current_state)
                RESET: begin
                    appliance_on <= 1'b0;
                    error_flag <= 1'b0;
                end
                
                IDLE: begin
                    appliance_on <= 1'b0;
                    error_flag <= 1'b0;
                end
                
                ACTIVE: begin
                    appliance_on <= 1'b1;
                    error_flag <= 1'b0;
                end
                
                ERROR: begin
                    appliance_on <= 1'b0;
                    error_flag <= 1'b1;
                end
                
                default: begin
                    appliance_on <= 1'b0;
                    error_flag <= 1'b0;
                end
            endcase
        end
    end

endmodule