open_hw_manager
connect_hw_server
open_hw_target
set dev [lindex [get_hw_devices xc7z010*] 0]
current_hw_device $dev
set_property PROGRAM.FILE ./build/blinky.bit $dev
program_hw_devices $dev
puts "Programmed $dev"
close_hw_target
disconnect_hw_server