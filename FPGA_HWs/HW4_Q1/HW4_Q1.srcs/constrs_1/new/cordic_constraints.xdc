# CORDIC Timing Constraints
# Clock constraint - 10ns period (100 MHz)
create_clock -period 10.000 -name clk -waveform {0.000 5.000} [get_ports clk]

# Input delay constraints (assume inputs arrive 2ns after clock edge)
set_input_delay -clock clk -min 0.000 [get_ports {rst_n start mode x_in[*] y_in[*] z_in[*]}]
set_input_delay -clock clk -max 2.000 [get_ports {rst_n start mode x_in[*] y_in[*] z_in[*]}]

# Output delay constraints (assume outputs must be stable 2ns before next clock)
set_output_delay -clock clk -min 0.000 [get_ports {x_out[*] y_out[*] z_out[*] done}]
set_output_delay -clock clk -max 2.000 [get_ports {x_out[*] y_out[*] z_out[*] done}]
