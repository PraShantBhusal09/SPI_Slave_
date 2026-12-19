`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 12/18/2026 04:44:08 PM
// Design Name: 
// Module Name: spi_edge_detector_tb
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

module spi_edge_detector_tb;

reg clk;
reg rst;
reg sclk_sync;
reg cs_sync;

wire sclk_rise;
wire sclk_fall;

spi_edge_detector uut (
    .clk(clk),
    .rst(rst),
    .sclk_sync(sclk_sync),
    .cs_sync(cs_sync),
    .sclk_rise(sclk_rise),
    .sclk_fall(sclk_fall)
);

// 50 MHz clock
always #10 clk = ~clk;

initial begin

    clk = 0;
    rst = 0;
    sclk_sync = 0;
    cs_sync = 1;

   
    $display("SPI EDGE DETECTOR TEST");
   

    // TEST 1: RESET
    $display("\nTEST 1: RESET");

    repeat(2) @(posedge clk);
    #1;

    if (sclk_rise == 0 && sclk_fall == 0)
        $display("RESET PASSED");
    else
        $display("RESET FAILED");

    rst = 1;

    // TEST 2: RISING EDGE
    $display("\nTEST 2: RISING EDGE");

    @(negedge clk);
    cs_sync = 0;
    sclk_sync = 1;

    @(posedge clk);
    #1;

    if (sclk_rise == 1 && sclk_fall == 0)
        $display("RISING EDGE PASSED");
    else
        $display("RISING EDGE FAILED");

    // Check pulse duration
    @(posedge clk);
    #1;

    if (sclk_rise == 0)
        $display("RISING PULSE WIDTH PASSED");
    else
        $display("RISING PULSE WIDTH FAILED");

    // TEST 3: FALLING EDGE
    $display("\nTEST 3: FALLING EDGE");

    @(negedge clk);
    sclk_sync = 0;

    @(posedge clk);
    #1;

    if (sclk_fall == 1 && sclk_rise == 0)
        $display("FALLING EDGE PASSED");
    else
        $display("FALLING EDGE FAILED");

    // Check pulse duration
    @(posedge clk);
    #1;

    if (sclk_fall == 0)
        $display("FALLING PULSE WIDTH PASSED");
    else
        $display("FALLING PULSE WIDTH FAILED");

    // TEST 4: NO CLOCK CHANGE
    $display("\nTEST 4: NO CLOCK CHANGE");

    repeat(3) @(posedge clk);
    #1;

    if (sclk_rise == 0 && sclk_fall == 0)
        $display("NO EDGE DETECTION PASSED");
    else
        $display("NO EDGE DETECTION FAILED");

    // TEST 5: CS HIGH
    $display("\nTEST 5: CS DISABLED");

    @(negedge clk);
    cs_sync = 1;
    sclk_sync = 1;

    repeat(2) @(posedge clk);
    #1;

    if (sclk_rise == 0 && sclk_fall == 0)
        $display("CS DISABLED PASSED");
    else
        $display("CS DISABLED FAILED");

    // TEST 6: CLOCK CHANGE WITH CS HIGH
    $display("\nTEST 6: CLOCK CHANGE WHILE CS HIGH");

    @(negedge clk);
    sclk_sync = 0;

    repeat(2) @(posedge clk);
    #1;

    if (sclk_rise == 0 && sclk_fall == 0)
        $display("CS HIGH EDGE BLOCKING PASSED");
    else
        $display("CS HIGH EDGE BLOCKING FAILED");

    
    $display("SPI EDGE DETECTOR TEST COMPLETED");
   

    $finish;

end

endmodule

