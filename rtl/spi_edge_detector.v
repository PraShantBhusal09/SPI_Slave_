`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 12/18/2026 04:42:48 PM
// Design Name: 
// Module Name: spi_edge_detector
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

module spi_edge_detector(
    input wire clk,
    input wire rst,
    input wire sclk_sync,
    input wire cs_sync,

    output reg sclk_rise,
    output reg sclk_fall
);

reg sclk_prev;

always @(posedge clk) begin
    if (!rst) begin
        sclk_prev <= 1'b0;
        sclk_rise <= 1'b0;
        sclk_fall <= 1'b0;
    end
    else begin
        sclk_prev <= sclk_sync;

        if (!cs_sync) begin
            sclk_rise <= sclk_sync & ~sclk_prev;
            sclk_fall <= ~sclk_sync & sclk_prev;
        end
        else begin
            sclk_rise <= 1'b0;
            sclk_fall <= 1'b0;
        end
    end
end

endmodule
