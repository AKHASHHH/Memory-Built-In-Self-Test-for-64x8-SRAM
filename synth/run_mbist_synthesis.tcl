# Design Compiler setup for the MBIST SRAM project.
# Requires an authorized SAED32 LVT .db supplied outside this repository.
set script_dir [file dirname [file normalize [info script]]]
set project_dir [file dirname $script_dir]
set output_dir [file join $project_dir build synth]
file mkdir $output_dir

if {![info exists env(SAED32_LIBRARY)]} {
    error "Set SAED32_LIBRARY to the authorized SAED32 LVT .db file."
}
set library_file [file normalize $env(SAED32_LIBRARY)]
if {![file exists $library_file]} {
    error "SAED32_LIBRARY does not name an existing file."
}

set_app_var search_path [list [file dirname $library_file] [file join $project_dir rtl]]
set_app_var target_library [list $library_file]
set_app_var link_library [concat [list "*"] $target_library]
define_design_lib WORK -path [file join $output_dir work]

set rtl_files [list \
    [file join $project_dir rtl mbist_engine.sv] \
    [file join $project_dir rtl mbist_comparator.sv] \
    [file join $project_dir rtl mbist_controller.sv] \
    [file join $project_dir rtl mbist_counter.sv] \
    [file join $project_dir rtl mbist_pattern_generator.sv] \
    [file join $project_dir rtl mbist_mux.sv] \
    [file join $project_dir rtl sram_64x8.sv] \
    [file join $project_dir rtl mbist_top.sv]]

analyze -format sverilog $rtl_files
elaborate mbist_top
current_design mbist_top
link
read_sdc [file join $script_dir mbist_top.sdc]
check_design
compile

write -format verilog -hierarchy -output [file join $output_dir mbist_top_mapped.v]
write_sdc [file join $output_dir mbist_top_mapped.sdc]
redirect -file [file join $output_dir timing.rpt] {report_timing}
redirect -file [file join $output_dir area.rpt] {report_area}
redirect -file [file join $output_dir power.rpt] {report_power}

write_sdf [file join $output_dir mbist_top_mapped.sdf]
