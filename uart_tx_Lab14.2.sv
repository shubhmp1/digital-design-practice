module uart_tx #(
    parameter int CLK_FREQ = 100_000_000,
    parameter int BAUD_RATE = 115200,
    parameter int DW = 8
)(
    input logic clk_i,
    input logic rst_n_i,
    input logic tx_start,
    input logic [DW-1:0] tx_data,
    output logic tx_busy,
    output logic tx
);
    timeunit 1ns; timeprecision 1ps;

    typedef enum logic [3:0] {
    IDLE = 4'b0001 ,
    START = 4'b0010 ,
    DATA = 4'b0100 ,
    STOP = 4'b1000
    } state_t ;

    state_t current_state, next_state;

    localparam int BAUD_COUNT = CLK_FREQ / BAUD_RATE;

    logic [$clog2(BAUD_COUNT)-1:0] baud_counter;
    logic baud_tick;
    logic [$clog2(DW)-1:0] bit_count;
    logic [DW-1:0] tx_shift_reg;

    always_ff @(posedge clk_i or negedge rst_n_i) begin
    if (!rst_n_i)
        baud_counter <= 0;
    else if (current_state == IDLE || baud_tick)
        baud_counter <= 0;
    else
        baud_counter <= baud_counter + 1;
    end

    assign baud_tick = (baud_counter == BAUD_COUNT-1);

    always_ff @(posedge clk_i or negedge rst_n_i) begin
        if (!rst_n_i)
            current_state <= IDLE;
        else
            current_state <= next_state;
    end

    always_ff @(posedge clk_i or negedge rst_n_i) begin
    if (!rst_n_i)
        bit_count <= 0;
    else if (current_state == IDLE)
        bit_count <= 0;
    else if (baud_tick && current_state == DATA)
        bit_count <= bit_count + 1;
    end

    always_ff @(posedge clk_i or negedge rst_n_i) begin
    if (!rst_n_i)
        tx_shift_reg <= '1;
    else if (current_state == IDLE && tx_start)
        tx_shift_reg <= tx_data;
    else if (baud_tick && current_state == DATA)
        tx_shift_reg <= {1'b1, tx_shift_reg[DW-1:1]};
    end

    always_comb begin
    next_state = current_state;
        case(current_state)
        IDLE:if(tx_start) next_state = START;
        START:if(baud_tick)next_state = DATA;
        DATA:if(baud_tick && bit_count == DW-1)next_state = STOP;
        STOP:if(baud_tick)next_state = IDLE;
        default: next_state = IDLE;
        endcase
    end

    always_comb begin
        case(current_state)
        IDLE: tx = 1'b1;
        START: tx = 1'b0;
        DATA: tx = tx_shift_reg[0];
        STOP: tx = 1'b1;
        default: tx = 1'b1;
        endcase
    end

    assign tx_busy = current_state != IDLE;
endmodule