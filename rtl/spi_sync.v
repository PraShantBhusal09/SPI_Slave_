`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 12/14/2026 02:39:36 PM
// Design Name: 
// Module Name: spi_sync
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

module spi_sync(
    input wire clk, rst,
    input wire sclk_in,
    input wire cs,
    input wire mosi_in,

    output wire sclk_sync,
    output wire mosi_sync,
    output wire cs_sync
);

reg sclk_ff1, sclk_ff2;
reg cs_ff1, cs_ff2;
reg mosi_ff1, mosi_ff2;

always @(posedge clk) begin
    if (!rst) begin
        sclk_ff1 <= 1'b0;
        sclk_ff2 <= 1'b0;

        cs_ff1 <= 1'b1;
        cs_ff2 <= 1'b1;

        mosi_ff1 <= 1'b0;
        mosi_ff2 <= 1'b0;
    end
    else begin
        sclk_ff1 <= sclk_in;
        sclk_ff2 <= sclk_ff1;

        cs_ff1 <= cs;
        cs_ff2 <= cs_ff1;

        mosi_ff1 <= mosi_in;
        mosi_ff2 <= mosi_ff1;
    end
end

assign sclk_sync = sclk_ff2;
assign mosi_sync = mosi_ff2;
assign cs_sync = cs_ff2;

endmodule
