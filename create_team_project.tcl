# Shaliah Fricas
# ENGIN 341 Final Project - builds the Vivado project for the original Zybo
#
# In Vivado 2024: Tools > Run Tcl Script..., pick this file.
# It must sit in the same folder as the design, sim and constraints folders.
# The project is created in a new "vivado_proj" folder next to this script.

set here [file dirname [file normalize [info script]]]

create_project engin341_cpu "$here/vivado_proj" -part xc7z010clg400-1 -force
set_property target_language VHDL [current_project]

# design sources (VHDL-93, the Vivado default for .vhd files)
add_files -fileset sources_1 [list \
    "$here/design/cpu_pkg.vhd" \
    "$here/design/alu.vhd" \
    "$here/design/regfile.vhd" \
    "$here/design/memories.vhd" \
    "$here/design/fetch_unit.vhd" \
    "$here/design/decode_unit.vhd" \
    "$here/design/control_unit.vhd" \
    "$here/design/cpu_top.vhd" \
    "$here/design/board_top.vhd"]
set_property top board_top [get_filesets sources_1]

# constraints
add_files -fileset constrs_1 "$here/constraints/zybo_cpu.xdc"

# simulation-only sources
add_files -fileset sim_1 [list \
    "$here/sim/tb_pkg.vhd" \
    "$here/sim/tb_program.vhd" \
    "$here/sim/tb_alu.vhd" \
    "$here/sim/tb_regfile.vhd" \
    "$here/sim/tb_memories.vhd" \
    "$here/sim/tb_fetch_decode.vhd" \
    "$here/sim/tb_control.vhd" \
    "$here/sim/tb_board.vhd" \
    "$here/review/tb_program_review.vhd" \
    "$here/review/tb_fetch_review.vhd" \
    "$here/review/tb_control_review.vhd" \
    "$here/review/tb_ori_datapath.vhd" \
    "$here/review/tb_ori_program.vhd" \
    "$here/review/tb_sra_program.vhd" \
    "$here/review/tb_xor_program.vhd" \
    "$here/review/tb_bubble_program.vhd"]
set_property top tb_program [get_filesets sim_1]
set_property top_lib xil_defaultlib [get_filesets sim_1]

# long enough for every testbench (Program 2 needs about 4 us, the board test about 40 us)
set_property -name {xsim.simulate.runtime} -value {100us} -objects [get_filesets sim_1]

update_compile_order -fileset sources_1
update_compile_order -fileset sim_1

puts "Project ready. Programs: 1, 2, 3 ORI, 4 SRA, 5 XOR, 6 bubble sort."
puts " Simulation top = tb_program (Program 1). Synthesis top = board_top (Program 2)."
