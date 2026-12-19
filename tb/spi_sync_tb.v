`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 12/18/2026 04:39:41 PM
// Design Name: 
// Module Name: spi_sync_tb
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

module spi_sync_tb;

reg clk;
reg rst;
reg sclk_in;
reg mosi_in;
reg cs;

wire sclk_sync;
wire mosi_sync;
wire cs_sync;

spi_sync uut (
    .clk(clk),
    .rst(rst),
    .sclk_in(sclk_in),
    .mosi_in(mosi_in),
    .cs(cs),
    .sclk_sync(sclk_sync),
    .mosi_sync(mosi_sync),
    .cs_sync(cs_sync)
);

// 50 MHz clock
always #10 clk = ~clk;

initial begin

    clk = 0;
    rst = 0;

    sclk_in = 0;
    mosi_in = 0;
    cs = 1;

   
    $display("SPI SYNCHRONIZER TEST");

    // TEST 1: RESET
    $display("\nTEST 1: RESET");

    repeat(2) @(posedge clk);
    #1;

    if (sclk_sync == 0 && mosi_sync == 0 && cs_sync == 1)
        $display("RESET PASSED");
    else
        $display("RESET FAILED");

    rst = 1;

    // TEST 2: SCLK SYNCHRONIZATION
    $display("\nTEST 2: SCLK SYNCHRONIZATION");

    @(negedge clk);
    sclk_in = 1;

    repeat(2) @(posedge clk);
    #1;

    if (sclk_sync == 1)
        $display("SCLK SYNCHRONIZATION PASSED");
    else
        $display("SCLK SYNCHRONIZATION FAILED");

    // TEST 3: MOSI SYNCHRONIZATION
    $display("\nTEST 3: MOSI SYNCHRONIZATION");

    @(negedge clk);
    mosi_in = 1;

    repeat(2) @(posedge clk);
    #1;

    if (mosi_sync == 1)
        $display("MOSI SYNCHRONIZATION PASSED");
    else
        $display("MOSI SYNCHRONIZATION FAILED");

    // TEST 4: CS SYNCHRONIZATION
    $display("\nTEST 4: CS SYNCHRONIZATION");

    @(negedge clk);
    cs = 0;

    repeat(2) @(posedge clk);
    #1;

    if (cs_sync == 0)
        $display("CS SYNCHRONIZATION PASSED");
    else
        $display("CS SYNCHRONIZATION FAILED");

    // TEST 5: ALL INPUTS LOW
    $display("\nTEST 5: INPUT TRANSITION");

    @(negedge clk);
    sclk_in = 0;
    mosi_in = 0;
    cs = 1;

    repeat(2) @(posedge clk);
    #1;

    if (sclk_sync == 0 && mosi_sync == 0 && cs_sync == 1)
        $display("INPUT TRANSITION PASSED");
    else
        $display("INPUT TRANSITION FAILED");

  
    $display("SPI SYNCHRONIZER TEST COMPLETED");
    

    $finish;

end

endmodule

