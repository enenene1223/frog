open_vcd cpu_midcheck.vcd
log_vcd /tb_cpu/*
log_vcd /tb_cpu/dut/*
log_vcd /tb_cpu/dut/dp/*
run -all
close_vcd
puts MIDCHECK_VCD_COMPLETE
quit
