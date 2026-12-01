# Run from Vivado Tcl Console: source scripts/create_project.tcl
# Optional batch check: vivado -mode batch -source scripts/create_project.tcl -tclargs simulate
set root [file normalize [file join [file dirname [info script]] ..]]
set project_dir [file join $root build midcheck_gui]
set project_file [file join $project_dir frog_midcheck.xpr]
if {[llength [get_projects -quiet]] > 0} {
    error "Close the current project before creating/opening frog_midcheck."
}
if {[file exists $project_file]} {
    open_project $project_file
} else {
    # Provisional Artix-7 target, matching the existing project setting.
    create_project frog_midcheck $project_dir -part xc7a35tcpg236-1
}
foreach source [glob [file join $root rtl *.v]] {
    if {[llength [get_files -quiet $source]] == 0} { add_files -norecurse $source }
}
set game_image [file join $root software frog.mem]
if {[llength [get_files -quiet $game_image]] == 0} { add_files -norecurse $game_image }
foreach source [concat [glob [file join $root sim *.v]] [glob [file join $root software *.mem]]] {
    if {[llength [get_files -quiet $source]] == 0} {
        add_files -fileset sim_1 -norecurse $source
    }
}
set_property top soc_top [get_filesets sources_1]
set_property generic [list "ROM_FILE=\"$game_image\""] [get_filesets sources_1]
set_property top tb_soc [get_filesets sim_1]
set_property xsim.simulate.runtime all [get_filesets sim_1]
update_compile_order -fileset sources_1
update_compile_order -fileset sim_1
# Stage ROMs explicitly so GUI and command-line tests use identical images.
set simulation_dir [file join $project_dir frog_midcheck.sim sim_1 behav xsim]
file mkdir $simulation_dir
file copy -force $game_image [file join $simulation_dir frog.mem]
foreach image [glob [file join $root software *.mem]] {
    file copy -force $image [file join $simulation_dir [file tail $image]]
}
puts "Project ready: $project_file"
puts "Simulation top is tb_soc. Run Behavioral Simulation to demonstrate the game."
if {[info exists argv] && [llength $argv] > 0 && [lindex $argv 0] in {simulate waves}} {
    launch_simulation
    if {[lindex $argv 0] eq "waves"} {
        source [file join $root scripts waves_soc.tcl]
        save_wave_config [file join $project_dir midcheck.wcfg]
    }
    close_sim
    close_project
}
