# Source after launching tb_cpu. Then call: view_cpu_instruction add
set ::midcheck_native_dir [file normalize [file join [file dirname [info script]] .. docs midcheck native]]
proc view_cpu_instruction {name} {
 set files [glob -nocomplain [file join $::midcheck_native_dir "??-$name.wcfg"]]
 if {[llength $files] != 1} {error "Choose: ori addi add and or xor andi sll srl slt bne beq j sw lw lbu"}
 open_wave_config [lindex $files 0]
}
puts "Ready. Example: view_cpu_instruction add"
