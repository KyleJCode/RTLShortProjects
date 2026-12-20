// blinky.sv - Arty Z7-10 Level 1/2 starter (PL only, no PS needed)
// - led[3:0] shows a binary counter (~1 Hz LSB at 125 MHz)
// - sw[0] selects fast/slow; btn[0] (synchronized) freezes the count
// - RGB LED4 breathes green via PWM (kept <= 50% duty per Digilent's advice)
`default_nettype none

// Claude RTL
module blinky #(
    parameter int CLK_HZ = 125_000_000
) (
    input  wire logic       clk,      // 125 MHz, pin H16
    input  wire logic [1:0] sw,
    input  wire logic [3:0] btn,
    output logic      [3:0] led,
    output logic            led4_g
);
    // ---- 2-flop synchronizers for async inputs (buttons/switches) ----
    logic [5:0] in_meta, in_sync;
    always_ff @(posedge clk) begin
        in_meta <= {sw, btn};
        in_sync <= in_meta;
    end
    wire logic       hold = in_sync[0];   // btn[0]
    wire logic       fast = in_sync[4];   // sw[0]
    // in_sync[3:1] (btn[3:1]) and in_sync[5] (sw[1]) are spare for your own features

    // ---- 1 Hz / 4 Hz tick ----
    localparam int SLOW_DIV = CLK_HZ / 2;   // toggle rate -> 1 Hz LSB
    localparam int FAST_DIV = CLK_HZ / 8;   // 4 Hz LSB
    localparam int DIV_W = $clog2(SLOW_DIV);
    logic [DIV_W-1:0] div_cnt = '0;
    logic             tick;

    always_ff @(posedge clk) begin
        tick <= 1'b0;
        if (div_cnt >= (fast ? DIV_W'(FAST_DIV - 1) : DIV_W'(SLOW_DIV - 1))) begin
            div_cnt <= '0;
            tick    <= 1'b1;
        end else begin
            div_cnt <= div_cnt + 1'b1;
        end
    end

    logic [3:0] count = '0;
    always_ff @(posedge clk)
        if (tick && !hold) count <= count + 1'b1;

    assign led = count;

    // ---- PWM "breathing" on the green RGB LED ----
    logic [7:0]  pwm_cnt = '0;   // 125 MHz / 256 = ~488 kHz PWM
    logic [7:0]  duty    = '0;   // 0..127 (<= 50%)
    logic        dir_up  = 1'b1;
    logic [18:0] ramp    = '0;   // duty step every ~4 ms

    always_ff @(posedge clk) begin
        pwm_cnt <= pwm_cnt + 1'b1;
        ramp    <= ramp + 1'b1;
        if (&ramp) begin
            if (dir_up) begin
                if (duty == 8'd127) dir_up <= 1'b0; else duty <= duty + 1'b1;
            end else begin
                if (duty == 8'd0)   dir_up <= 1'b1; else duty <= duty - 1'b1;
            end
        end
        led4_g <= (pwm_cnt < duty);
    end
endmodule

`default_nettype wire