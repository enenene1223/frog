set root [file normalize [file join [file dirname [info script]] ..]]
cd $root
set output [file join $root build synthesis]
file mkdir $output
read_verilog [glob [file join $root rtl *.v]]
set image [file join $root software frog.mem]
synth_design -top soc_top -part xc7a35tcpg236-1 -generic [list "ROM_FILE=\"$image\""]
create_clock -name system_clock -period 10.000 [get_ports clk]
report_utilization -file [file join $output utilization.rpt]
report_timing_summary -file [file join $output timing_synth.rpt]
write_checkpoint -force [file join $output soc_synth.dcp]
puts "SYNTHESIS_COMPLETE"
