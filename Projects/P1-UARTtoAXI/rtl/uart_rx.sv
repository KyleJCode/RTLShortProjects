// uart_rx.sv: 
/*
Author: Kyle Jeter
Project Device: xc7z010clg400-1 
Product Family: Zynq-7000
Board Name: Arty Z7-10

Description:
8N1 UART receiver built for a UART transmitter @ variable baud rate, default 115200. 
- Variable oversampling with oversample max at the system clock (125MHz, ~1085X oversampling).
- Receiving data sent LSB first 
- FSM built for capturing a byte and then outputting said byte in-order.
- Synchronous reset

Data flow up to rx:
Python (builds packet + CRC) -> J14 COM port -> PS UART0 -> ARM byte copy -> PS UART1 -> uart_rx
*/

module uart_rx#(
    parameter int f_clk = 125_000_000,
    parameter int baud_rate = 115_200,
    parameter int os_rate = 1085 // oversample rate
)(
    input logic rx_bit, clk, rst,
    output logic [7:0] out_byte,
    output logic valid
);
// Cycles per tick; relative to params. The cool trick here is that (baud_rate*os_rate)/2 gives us accurate rounding to the nearest int (essentially to_int(sum+0.5), truncation)
localparam int CPT = (f_clk + (baud_rate*os_rate)/2) / (baud_rate*os_rate); 
  
typedef enum logic [2:0] {
    IDLE = 3'b000,
    START = 3'b001,
    DATA = 3'b010,
    STOP = 3'b011,
    WAIT_HIGH = 3'b100
} state_t;

// Tick Gen Counter
logic [$clog2(CPT+1)-1:0] cyc_cnt; // cycle counter
logic tick;
 
// Sample Counter
logic [$clog2(os_rate)-1:0] tick_cnt;

// Data bit counter
logic [2:0] dbit_cnt;  

state_t state;
state_t n_state;
logic valid_r;
logic [7:0] out_byte_r;
logic [7:0] shift_reg;
(* ASYNC_REG = "TRUE" *) logic rx_bit_r1; 
(* ASYNC_REG = "TRUE" *) logic rx_s_bit;  // synchronized rx bit

// Tick Generator 
always_ff @(posedge clk) begin
    tick <= 1'b0;
    if(rst) begin
        cyc_cnt <= '0;
    end
    else begin
        cyc_cnt <= cyc_cnt + 1;
        if(cyc_cnt == CPT-1) begin
            tick <= 1'b1;
            cyc_cnt <= '0;
        end
    end
end

// RX FSM 
always_ff @(posedge clk) begin
    if(rst) begin
        state <= IDLE;
        tick_cnt <= '0;
        valid_r <= '0;
        out_byte_r <= '0;
        shift_reg <= '0;
        dbit_cnt <= '0;
        rx_bit_r1 <= 1'b1; // line idles high
        rx_s_bit <= 1'b1;
    end
    else begin
        rx_bit_r1 <= rx_bit;
        rx_s_bit <= rx_bit_r1;
        valid_r <= 1'b0;
        if(tick) begin
            state <= n_state;

            if(tick_cnt == os_rate-1 || n_state != state)
                tick_cnt <= 0;
            else
                tick_cnt <= tick_cnt + 1;

            if(state == IDLE) begin
                dbit_cnt <= '0;
                shift_reg <= '0;
            end 
            else if(state == DATA) begin
                if(tick_cnt == os_rate-1) begin 
                    shift_reg <= {rx_s_bit, shift_reg[7:1]}; // Insert at MSB since we receive the LSB
                    dbit_cnt <= dbit_cnt + 1;
                end
            end
            if(state == STOP && rx_s_bit == 1 && tick_cnt == os_rate-1) begin
                valid_r <= 1'b1;
                out_byte_r <= shift_reg;
            end
        end
            
    end
end


always_comb begin
    case (state)
        IDLE: begin
            if(!rx_s_bit)
                n_state = START;
            else
                n_state = IDLE;
        end
        START: begin
            case({(tick_cnt == (os_rate/2)-2), rx_s_bit}) // -2 because we only count up to N-1 and the additional -1 since IDLE captures the first !rx_s_bit
                2'b10: begin
                    n_state = DATA;
                end
                2'b11: begin // start bit is back to 1, enter idle
                    n_state = IDLE;
                end
                default: 
                    n_state = START;
            endcase 
        end
        DATA: begin
            if(tick_cnt == os_rate-1 && dbit_cnt == 3'b111)
                n_state = STOP; 
            else
                n_state = DATA;
        end
        STOP: begin
            if(tick_cnt == os_rate-1) begin
                if(rx_s_bit) 
                    n_state = IDLE;
                else    
                    n_state = WAIT_HIGH;
            end
            else
                n_state = STOP;
           
        end
        WAIT_HIGH: begin // Wait till the line comes back to '1' before going to idle, prevents lost bytes on poor stop bit or low line (garbage)
            if(rx_s_bit) n_state = IDLE;
            else n_state = WAIT_HIGH;
        end
        default: 
            n_state = IDLE;
    endcase
end

assign valid = valid_r;
assign out_byte = out_byte_r;

endmodule