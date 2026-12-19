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


module spi_fsm_tb;

reg clk;
reg rst;

reg cs_sync;
reg mosi_sync;

reg sclk_rise;
reg sclk_fall;

reg cpol;
reg cpha;

reg [7:0] tx_data;

wire [7:0] rx_data;
wire rx_valid;

wire miso;
wire miso_oe;

integer errors;


// DUT
spi_fsm uut (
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
    .miso(miso),
    .miso_oe(miso_oe)
);


// 50 MHz clock
always #10 clk = ~clk;


// Rising edge
task rising_edge;
begin
    @(negedge clk);
    sclk_rise = 1'b1;

    @(negedge clk);
    sclk_rise = 1'b0;
end
endtask


// Falling edge
task falling_edge;
begin
    @(negedge clk);
    sclk_fall = 1'b1;

    @(negedge clk);
    sclk_fall = 1'b0;
end
endtask


// Leading edge
task leading_edge;
begin
    if (cpol == 1'b0)
        rising_edge;
    else
        falling_edge;
end
endtask


// Trailing edge
task trailing_edge;
begin
    if (cpol == 1'b0)
        falling_edge;
    else
        rising_edge;
end
endtask


// Check received byte
task check_rx;
    input [7:0] expected;
begin
    // Wait for the FSM to process the edge
    @(posedge clk);
    #1;

    if (rx_valid && rx_data == expected)
        $display("RX PASSED: Received = %h", rx_data);
    else begin
        $display("RX FAILED: Expected = %h, Received = %h, rx_valid = %b",
                 expected, rx_data, rx_valid);
        errors = errors + 1;
    end
end
endtask


// Send one byte
task send_byte;
    input [7:0] data;
    input [7:0] expected;

    integer i;

begin
    for (i = 7; i >= 0; i = i - 1) begin

        mosi_sync = data[i];

        leading_edge;

        // CPHA 0 samples on leading edge
        if (i == 0 && cpha == 1'b0)
            check_rx(expected);

        trailing_edge;

        // CPHA 1 samples on trailing edge
        if (i == 0 && cpha == 1'b1)
            check_rx(expected);

    end
end
endtask


// Test one SPI mode
task test_mode;
    input [1:0] mode;
    input [7:0] data1;
    input [7:0] expected1;
    input [7:0] data2;
    input [7:0] expected2;

begin
    cpol = mode[1];
    cpha = mode[0];

    tx_data = 8'hA5;

    cs_sync = 1'b1;
    repeat (3) @(negedge clk);

    cs_sync = 1'b0;
    repeat (3) @(negedge clk);

    $display("--------------------------------");
    $display("Testing SPI Mode %0d", mode);

    // First byte
    send_byte(data1, expected1);

    // Next transmit byte
    tx_data = 8'h3C;

    // Second byte without releasing CS
    send_byte(data2, expected2);

    cs_sync = 1'b1;
    repeat (3) @(negedge clk);

    if (!miso_oe)
        $display("MISO OUTPUT DISABLE PASSED");
    else begin
        $display("MISO OUTPUT DISABLE FAILED");
        errors = errors + 1;
    end

end
endtask


initial begin

    clk = 0;
    rst = 0;

    cs_sync = 1;
    mosi_sync = 0;

    sclk_rise = 0;
    sclk_fall = 0;

    cpol = 0;
    cpha = 0;

    tx_data = 0;

    errors = 0;


    // Reset test
    repeat (3) @(negedge clk);
    rst = 1;

    repeat (2) @(negedge clk);

    if (rx_data == 0 && !miso_oe)
        $display("RESET TEST PASSED");
    else begin
        $display("RESET TEST FAILED");
        errors = errors + 1;
    end


    // SPI Mode 0
    test_mode(2'b00, 8'h53, 8'h53, 8'hA6, 8'hA6);

    // SPI Mode 1
    test_mode(2'b01, 8'h35, 8'h35, 8'hC9, 8'hC9);

    // SPI Mode 2
    test_mode(2'b10, 8'h96, 8'h96, 8'h5A, 8'h5A);

    // SPI Mode 3
    test_mode(2'b11, 8'h69, 8'h69, 8'hB4, 8'hB4);


    // CS interruption test
    $display("--------------------------------");
    $display("Testing CS during transfer");

    cpol = 0;
    cpha = 0;

    cs_sync = 0;
    repeat (3) @(negedge clk);

    mosi_sync = 1;
    leading_edge;

    mosi_sync = 0;
    trailing_edge;

    mosi_sync = 1;
    leading_edge;

    // End transfer before 8 bits
    cs_sync = 1;
    repeat (3) @(negedge clk);

    if (!miso_oe)
        $display("CS DISABLE TEST PASSED");
    else begin
        $display("CS DISABLE TEST FAILED");
        errors = errors + 1;
    end


    // Final result
    $display("--------------------------------");

    if (errors == 0)
        $display("ALL TESTS PASSED");
    else
        $display("TESTS FAILED: %0d errors", errors);

    $finish;

end

endmodule

