# Run after opening tb_cpu behavioral simulation.
foreach signal {clk reset pc instr state valid ready write_access address wdata rdata fault} {
    add_wave /tb_cpu/$signal
}
foreach signal {a b aluout mdr regwrite wa wd pcen irwrite operands_en mdrwrite zero} {
    add_wave /tb_cpu/dut/dp/$signal
}
restart
run -all
puts "CPU waveform ready. Zoom into an instruction; PC was incremented at fetch."
