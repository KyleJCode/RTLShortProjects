## arty_z7_10_basic.xdc - trimmed from Digilent Arty-Z7-10-Master.xdc (Rev.B)
## https://github.com/Digilent/digilent-xdc/blob/master/Arty-Z7-10-Master.xdc
## Matches blinky.sv. Uncomment extra lines as you add ports.

## 125 MHz clock (from the Ethernet PHY; runs from power-up in PL-only designs)
set_property -dict { PACKAGE_PIN H16  IOSTANDARD LVCMOS33 } [get_ports { clk }]; #IO_L13P_T2_MRCC_35 Sch=SYSCLK
create_clock -add -name sys_clk_pin -period 8.00 -waveform {0 4} [get_ports { clk }];

## Switches
set_property -dict { PACKAGE_PIN M20  IOSTANDARD LVCMOS33 } [get_ports { sw[0] }]; #Sch=SW0
set_property -dict { PACKAGE_PIN M19  IOSTANDARD LVCMOS33 } [get_ports { sw[1] }]; #Sch=SW1

## Buttons (active high)
set_property -dict { PACKAGE_PIN D19  IOSTANDARD LVCMOS33 } [get_ports { btn[0] }]; #Sch=BTN0
set_property -dict { PACKAGE_PIN D20  IOSTANDARD LVCMOS33 } [get_ports { btn[1] }]; #Sch=BTN1
set_property -dict { PACKAGE_PIN L20  IOSTANDARD LVCMOS33 } [get_ports { btn[2] }]; #Sch=BTN2
set_property -dict { PACKAGE_PIN L19  IOSTANDARD LVCMOS33 } [get_ports { btn[3] }]; #Sch=BTN3

## LEDs
set_property -dict { PACKAGE_PIN R14  IOSTANDARD LVCMOS33 } [get_ports { led[0] }]; #Sch=LED0
set_property -dict { PACKAGE_PIN P14  IOSTANDARD LVCMOS33 } [get_ports { led[1] }]; #Sch=LED1
set_property -dict { PACKAGE_PIN N16  IOSTANDARD LVCMOS33 } [get_ports { led[2] }]; #Sch=LED2
set_property -dict { PACKAGE_PIN M14  IOSTANDARD LVCMOS33 } [get_ports { led[3] }]; #Sch=LED3

## RGB LED4 (only green used by blinky.sv)
#set_property -dict { PACKAGE_PIN L15  IOSTANDARD LVCMOS33 } [get_ports { led4_b }]; #Sch=LED4_B
set_property -dict { PACKAGE_PIN G17  IOSTANDARD LVCMOS33 } [get_ports { led4_g }]; #Sch=LED4_G
#set_property -dict { PACKAGE_PIN N15  IOSTANDARD LVCMOS33 } [get_ports { led4_r }]; #Sch=LED4_R

## RGB LED5
#set_property -dict { PACKAGE_PIN G14  IOSTANDARD LVCMOS33 } [get_ports { led5_b }]; #Sch=LED5_B
#set_property -dict { PACKAGE_PIN L14  IOSTANDARD LVCMOS33 } [get_ports { led5_g }]; #Sch=LED5_G
#set_property -dict { PACKAGE_PIN M15  IOSTANDARD LVCMOS33 } [get_ports { led5_r }]; #Sch=LED5_R

## Buttons and switches are asynchronous and go through 2-flop synchronizers in RTL,
## so tell timing analysis not to time them, and that the LEDs have no output requirement.
set_false_path -from [get_ports { btn[*] sw[*] }]
set_false_path -to   [get_ports { led[*] led4_g }]