// uart_tx.sv: 
/*
Author: Kyle Jeter
Project Device: xc7z010clg400-1 
Product Family: Zynq-7000
Board Name: Arty Z7-10

Description:
8N1 UART transmitter built for a UART receiver @ variable baud rate, default 115200. 
- Sent LSB first
- FSM built for adding a stop + start bit and sending bit-by-bit.
- Synchronous reset

Data flow up to tx:
packet_parser (reply bytes + CRC) -> uart_tx -> PS UART1 -> ARM byte copy -> PS UART0 -> J14 -> Python
*/

module uart_tx#(
    parameter int f_clk = 125_000_000,
    parameter int baud_rate = 115_200
)(
    input logic clk, rst,
    input logic [7:0] in_byte,
    input logic in_valid,
    output logic busy,
    output logic tx_bit // idles high
);

// Cycles per tick; relative to params. The cool trick here is that (baud_rate)/2 gives us accurate rounding to the nearest int (essentially to_int(baud_rate+0.5), truncation)
localparam int CPT = (f_clk + (baud_rate)/2) / (baud_rate); 
localparam int MAX_CNT = 10;  

typedef enum logic { 
    IDLE = 1'b0,
    TRANSMIT = 1'b1
} state_t;
 
// Cycle counter
logic [$clog2(CPT)-1:0] cyc_cnt;

// bits-out counter for tracking how many bits have been output (10 total always)
logic [3:0] tbit_cnt;  

state_t state;
state_t n_state;
logic [9:0] shift_reg;
logic tx_bit_r; 

// TX FSM 
always_ff @(posedge clk) begin 
    if(rst) begin
        state <= IDLE;
        tbit_cnt <= '0;
        cyc_cnt <= '0;
        tx_bit_r <= 1'b1;
        shift_reg <= '0;
    end
    else begin // careful with busy case in idle
        state <= n_state; 
        if(state == IDLE) begin
            if(n_state == TRANSMIT)
                shift_reg <= {1'b1, in_byte, 1'b0};
            cyc_cnt <= '0;
            tx_bit_r <= 1'b1;
            tbit_cnt <= '0;
        end
        else begin // state == TRANSMIT
            if(tbit_cnt == 0) begin
                tx_bit_r <= shift_reg[0];
                shift_reg <= {1'b1, shift_reg[9:1]};
                tbit_cnt <= tbit_cnt + 1;
            end
            else begin
                if(cyc_cnt == CPT-1) begin
                    tx_bit_r <= shift_reg[0];
                    shift_reg <= {1'b1, shift_reg[9:1]};
                    tbit_cnt <= tbit_cnt + 1;
                    cyc_cnt <= '0;
                    
                end
                else
                    cyc_cnt <= cyc_cnt + 1;
                
            end

        end
    end
end

always_comb begin
    case(state)
    IDLE: begin 
        if(in_valid && !busy)
            n_state = TRANSMIT; 
        else
            n_state = IDLE;
    end
    TRANSMIT: begin 
        if(tbit_cnt == MAX_CNT && cyc_cnt == CPT-1)
            n_state = IDLE;
        else
            n_state = TRANSMIT;
    end 
    default:
        n_state = IDLE;
    endcase
end

assign busy = (state != IDLE);
assign tx_bit = tx_bit_r;
 
endmodule