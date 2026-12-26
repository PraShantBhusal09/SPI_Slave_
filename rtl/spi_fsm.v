`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 12/19/2026 01:53:03 PM
// Design Name: 
// Module Name: spi_fsm
// Project Name: 
// Target Devices: 
// Tool Versions: 
// Description: 
// 
// Dependencies: 
// 
// Revision:
// Revision 0.01 - File Created
// Additional Comments:
// 
//////////////////////////////////////////////////////////////////////////////////

module spi_fsm(
    input wire clk,
    input wire rst,

    input wire cs_sync,
    input wire mosi_sync,

    input wire sclk_rise,
    input wire sclk_fall,

    input wire cpol,
    input wire cpha,

    input wire [7:0] tx_data,

    output reg [7:0] rx_data,
    output reg rx_valid,

    output wire miso,
    output reg miso_oe
);

localparam IDLE  = 2'b00,
           LOAD  = 2'b01,
           SHIFT = 2'b10,
           DONE  = 2'b11;

reg [1:0] state;

reg [7:0] rx_shift;
reg [7:0] tx_shift;

reg [2:0] bit_cnt;
reg first_shift;

wire leading_edge;
wire trailing_edge;

wire sample_edge;
wire shift_edge;

assign leading_edge  = (cpol == 1'b0) ? sclk_rise : sclk_fall;
assign trailing_edge = (cpol == 1'b0) ? sclk_fall : sclk_rise;

assign sample_edge = (cpha == 1'b0) ? leading_edge : trailing_edge;
assign shift_edge  = (cpha == 1'b0) ? trailing_edge : leading_edge;

assign miso = tx_shift[7];

always @(posedge clk) begin

    if (!rst) begin
        state       <= IDLE;
        rx_shift    <= 8'b0;
        tx_shift    <= 8'b0;
        rx_data     <= 8'b0;
        rx_valid    <= 1'b0;
        bit_cnt     <= 3'b0;
        first_shift <= 1'b0;
        miso_oe     <= 1'b0;
    end

    else begin

        rx_valid <= 1'b0;

        case (state)

            IDLE: begin
                miso_oe <= 1'b0;

                if (!cs_sync)
                    state <= LOAD;
            end

            LOAD: begin
                if (cs_sync) begin
                    state <= IDLE;
                    miso_oe <= 1'b0;
                end
                else begin
                    rx_shift <= 8'b0;
                    tx_shift <= tx_data;
                    bit_cnt <= 3'b0;
                    first_shift <= 1'b1;
                    miso_oe <= 1'b1;
                    state <= SHIFT;
                end
            end

            SHIFT: begin

                if (cs_sync) begin
                    state <= IDLE;
                    rx_shift <= 8'b0;
                    tx_shift <= 8'b0;
                    bit_cnt <= 3'b0;
                    first_shift <= 1'b0;
                    miso_oe <= 1'b0;
                end

                else begin

                    // Receive MOSI
                    if (sample_edge) begin

                        rx_shift <= {rx_shift[6:0], mosi_sync};

                        if (bit_cnt == 3'd7) begin
                            rx_data <= {rx_shift[6:0], mosi_sync};
                            rx_valid <= 1'b1;
                            state <= DONE;
                        end
                        else begin
                            bit_cnt <= bit_cnt + 1'b1;
                        end

                    end

                    // Transmit MISO
                    if (shift_edge) begin

                        if (cpha && first_shift)
                            first_shift <= 1'b0;
                        else
                            tx_shift <= {tx_shift[6:0], 1'b0};

                    end

                end
            end

            DONE: begin

                if (cs_sync) begin
                    state <= IDLE;
                    rx_shift <= 8'b0;
                    tx_shift <= 8'b0;
                    bit_cnt <= 3'b0;
                    first_shift <= 1'b0;
                    miso_oe <= 1'b0;
                end

                else begin

                    if (shift_edge) begin
                        tx_shift <= tx_data;
                        rx_shift <= 8'b0;
                        bit_cnt <= 3'b0;
                        first_shift <= 1'b0;
                        state <= SHIFT;
                    end

                end
            end

            default: begin
                state <= IDLE;
            end

        endcase
    end
end

endmodule


