# Source after launching tb_soc. Add the signals before replaying the test.
foreach signal {clk reset sw_raw center_raw ready codes win fault pc instr cpu_state leds segments digits} {
    add_wave /tb_soc/$signal
}
foreach signal {address write_data read_data valid write_access ready} {
    add_wave /tb_soc/dut/$signal
}
restart
run -all
