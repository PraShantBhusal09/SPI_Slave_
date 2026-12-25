`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 12/21/2026 07:32:52 PM
// Design Name: 
// Module Name: spi_top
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


`timescale 1ns / 1ps

module spi_top (
    input wire clk,
    input wire rst,

    input wire sclk,
    input wire cs,
    input wire mosi,
    output wire miso,

    input wire [1:0] spi_mode,
    input wire [7:0] tx_data,

    output wire [7:0] rx_data,
    output wire rx_valid
);

   
    wire sclk_sync;
    wire mosi_sync;
    wire cs_sync;

    // Clock edge detection signals
    wire sclk_rise;
    wire sclk_fall;

    // MISO control signals
    wire miso_int;
    wire miso_oe;

    // SPI Mode Configuration
    wire cpol;
    wire cpha;

    assign cpol = spi_mode[1];
    assign cpha = spi_mode[0];

    // Module 1: Input Synchronization
    spi_sync sync_inst (
        .clk(clk),
        .rst(rst),
        .sclk_in(sclk),
        .cs(cs),
        .mosi_in(mosi),
        .sclk_sync(sclk_sync),
        .mosi_sync(mosi_sync),
        .cs_sync(cs_sync)
    );

    // Module 2: Clock Edge Detection
    spi_edge_detector edge_inst (
        .clk(clk),
        .rst(rst),
        .sclk_sync(sclk_sync),
        .cs_sync(cs_sync),
        .sclk_rise(sclk_rise),
        .sclk_fall(sclk_fall)
    );

    // Module 3: SPI Control FSM
    spi_fsm fsm_inst (
        .clk(clk),
        .rst(rst),
        .cs_sync(cs_sync),
        .mosi_sync(mosi_sync),
        .sclk_rise(sclk_rise),
        .sclk_fall(sclk_fall),
        .cpol(cpol),
        .cpha(cpha),
        .tx_data(tx_data),
        .rx_data(rx_data),
        .rx_valid(rx_valid),
        .miso(miso_int),
        .miso_oe(miso_oe)
    );

    // MISO is enabled only when CS is LOW
    assign miso = miso_oe ? miso_int : 1'bz;

endmodule

