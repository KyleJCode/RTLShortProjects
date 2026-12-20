// blinky_tb.sv - quick sanity sim with a tiny CLK_HZ
`timescale 1ns/1ps
module blinky_tb;
    logic clk = 0;  always #4 clk = ~clk;  // 125 MHz
    logic [1:0] sw = '0;
    logic [3:0] btn = '0;
    logic [3:0] led;
    logic       led4_g;
    logic [3:0] frozen;

    blinky #(.CLK_HZ(80)) dut (.*);   // LSB toggles every 40 cycles

    initial begin
        repeat (400) @(posedge clk);
        $display("led after 400 cycles = %0d (expect 9 or 10)", led);
        btn[0] = 1;  repeat (10) @(posedge clk);   // let the synchronizer settle
        frozen = led;
        repeat (200) @(posedge clk);
        if (led !== frozen) $error("count moved while btn[0] held: %0d -> %0d", frozen, led);
        else                $display("hold OK, led stays %0d", led);
        $finish;
    end
endmodule