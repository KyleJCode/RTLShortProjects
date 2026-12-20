# build.tcl - non-project batch flow for blinky on the Arty Z7-10
# Run:  vivado -mode batch -source build.tcl
# Then program: vivado -mode batch -source program.tcl   (or use Hardware Manager)
set part   xc7z010clg400-1
set top    blinky
set outdir ./build
file mkdir $outdir

read_verilog -sv [list ../rtl/blinky.sv]
read_xdc arty_z7_10_basic.xdc

synth_design -top $top -part $part
write_checkpoint -force $outdir/post_synth.dcp
report_utilization -file $outdir/util_synth.rpt

opt_design
place_design
route_design
write_checkpoint -force $outdir/post_route.dcp
report_timing_summary -file $outdir/timing.rpt
report_utilization    -file $outdir/util_route.rpt
report_drc            -file $outdir/drc.rpt

write_bitstream -force $outdir/$top.bit
puts "Bitstream: $outdir/$top.bit"