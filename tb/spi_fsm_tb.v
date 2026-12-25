`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 12/19/2026 02:23:33 PM
// Design Name: 
// Module Name: spi_fsm_tb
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

localparam RST_ASSERT   = 1'b0;          // 1'b0 = active-low reset
localparam RST_RELEASE  = 1'b1;
localparam CHECK_MISO   = 1;             // set to 0 to disable MISO checks
localparam WATCHDOG_NS  = 1_000_000;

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
wire       rx_valid;

wire miso;
wire miso_oe;

integer errors;
integer k;
reg [7:0] rnd_rx;
reg [7:0] rnd_tx;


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



always #10 clk = ~clk;

initial begin
    #WATCHDOG_NS;
    $display("TIMEOUT: simulation hung");
    $finish;
end

reg       prev_valid;
integer   valid_count;
reg [7:0] got_data;

initial begin
    prev_valid  = 1'b0;
    valid_count = 0;
    got_data    = 8'h00;
end

always @(posedge clk) begin
    prev_valid <= rx_valid;
    if (rx_valid === 1'b1 && prev_valid !== 1'b1) begin
        valid_count <= valid_count + 1;
        got_data    <= rx_data;
    end
end



// SCLK edge pulses 
task rising_edge;
begin
    @(negedge clk);
    sclk_rise = 1'b1;
    @(negedge clk);
    sclk_rise = 1'b0;
end
endtask

task falling_edge;
begin
    @(negedge clk);
    sclk_fall = 1'b1;
    @(negedge clk);
    sclk_fall = 1'b0;
end
endtask

task leading_edge;
begin
    if (cpol == 1'b0) rising_edge;
    else              falling_edge;
end
endtask

task trailing_edge;
begin
    if (cpol == 1'b0) falling_edge;
    else              rising_edge;
end
endtask



// Send one full byte and check RX, rx_valid count and MISO
task send_byte;
    input [7:0] data;         
    input [7:0] expected_rx;  
    input [7:0] expected_tx;  
    input [7:0] next_tx;      
    integer i;
    reg [7:0] miso_cap;
begin
    valid_count = 0;
    miso_cap    = 8'h00;

    for (i = 7; i >= 0; i = i - 1) begin
        mosi_sync = data[i];

        // CPHA=0: master samples MISO at the leading edge
        if (cpha == 1'b0) miso_cap[i] = miso;

        // Update tx_data for the next byte during the last bit
        if (i == 0) tx_data = next_tx;

        leading_edge;

        // CPHA=1: master samples MISO at the trailing edge
        if (cpha == 1'b1) miso_cap[i] = miso;

        trailing_edge;
    end


    repeat (4) @(negedge clk);

    // RX data
    if (valid_count == 1 && got_data === expected_rx)
        $display("RX PASSED:   Received = %h", got_data);
    else begin
        $display("RX FAILED:   Expected = %h, Received = %h, rx_valid pulses = %0d",
                 expected_rx, got_data, valid_count);
        errors = errors + 1;
    end

    // MISO data
    if (CHECK_MISO) begin
        if (miso_cap === expected_tx)
            $display("MISO PASSED: Sent = %h", miso_cap);
        else begin
            $display("MISO FAILED: Expected = %h, Got = %h", expected_tx, miso_cap);
            errors = errors + 1;
        end
    end
end
endtask


task set_mode;
    input [1:0] mode;
begin
    cpol = mode[1];
    cpha = mode[0];
end
endtask

task cs_assert;   // CS low
begin
    cs_sync = 1'b0;
    repeat (3) @(negedge clk);
end
endtask

task cs_release;  // CS high
begin
    cs_sync = 1'b1;
    repeat (3) @(negedge clk);
end
endtask

task check_miso_oe;
    input expected;
    input [255:0] label;
begin
    if (miso_oe === expected)
        $display("%0s PASSED", label);
    else begin
        $display("%0s FAILED: miso_oe = %b, expected %b", label, miso_oe, expected);
        errors = errors + 1;
    end
end
endtask


// ---------------------------------------------------------------------------
// One SPI mode: two back-to-back bytes with CS held low
// ---------------------------------------------------------------------------
task test_mode;
    input [1:0] mode;
    input [7:0] data1;
    input [7:0] expected1;
    input [7:0] data2;
    input [7:0] expected2;
begin
    $display("--------------------------------");
    $display("Testing SPI Mode %0d", mode);

    set_mode(mode);
    tx_data = 8'hA5;

    cs_release;
    cs_assert;
    check_miso_oe(1'b1, "MISO OUTPUT ENABLE");

    // First byte: master reads A5 on MISO; 3C is queued for the next byte
    send_byte(data1, expected1, 8'hA5, 8'h3C);

    // Second byte, CS still low: master reads 3C on MISO
    send_byte(data2, expected2, 8'h3C, 8'h3C);

    cs_release;
    check_miso_oe(1'b0, "MISO OUTPUT DISABLE");
end
endtask



// CS goes high after 3 bits, then a full byte must still work
task test_cs_abort;
    input [1:0] mode;
    integer j;
begin
    $display("--------------------------------");
    $display("Testing CS abort, SPI Mode %0d", mode);

    set_mode(mode);
    tx_data = 8'hA5;

    cs_release;
    cs_assert;

    valid_count = 0;
    for (j = 0; j < 3; j = j + 1) begin
        mosi_sync = j[0];
        leading_edge;
        trailing_edge;
    end

    cs_release;
    repeat (2) @(negedge clk);

    check_miso_oe(1'b0, "CS DISABLE");

    if (valid_count == 0)
        $display("NO rx_valid ON PARTIAL BYTE PASSED");
    else begin
        $display("NO rx_valid ON PARTIAL BYTE FAILED: %0d pulses", valid_count);
        errors = errors + 1;
    end

    // Recovery: bit counter must have been cleared
    cs_assert;
    send_byte(8'hC3, 8'hC3, 8'hA5, 8'hA5);
    cs_release;
end
endtask



task test_reset_midtransfer;
    integer j;
begin
    $display("--------------------------------");
    $display("Testing reset during transfer");

    set_mode(2'b00);
    tx_data = 8'hA5;

    cs_release;
    cs_assert;

    for (j = 0; j < 3; j = j + 1) begin
        mosi_sync = 1'b1;
        leading_edge;
        trailing_edge;
    end

    rst = RST_ASSERT;
    repeat (2) @(negedge clk);

    if (rx_data === 8'h00 && miso_oe === 1'b0 && rx_valid === 1'b0)
        $display("MID-TRANSFER RESET PASSED");
    else begin
        $display("MID-TRANSFER RESET FAILED: rx_data=%h miso_oe=%b rx_valid=%b",
                 rx_data, miso_oe, rx_valid);
        errors = errors + 1;
    end

    rst = RST_RELEASE;
    repeat (2) @(negedge clk);

    // Recovery
    cs_release;
    cs_assert;
    send_byte(8'h5C, 8'h5C, 8'hA5, 8'hA5);
    cs_release;
end
endtask



// Main test sequence
initial begin
    clk       = 0;
    rst       = RST_ASSERT;
    cs_sync   = 1;
    mosi_sync = 0;
    sclk_rise = 0;
    sclk_fall = 0;
    cpol      = 0;
    cpha      = 0;
    tx_data   = 0;
    errors    = 0;

    // Reset test
    repeat (4) @(negedge clk);

    if (rx_data === 8'h00 && miso_oe === 1'b0 && rx_valid === 1'b0)
        $display("RESET TEST PASSED");
    else begin
        $display("RESET TEST FAILED: rx_data=%h miso_oe=%b rx_valid=%b",
                 rx_data, miso_oe, rx_valid);
        errors = errors + 1;
    end

    rst = RST_RELEASE;
    repeat (2) @(negedge clk);

    // All four modes, two bytes each
    test_mode(2'b00, 8'h53, 8'h53, 8'hA6, 8'hA6);
    test_mode(2'b01, 8'h35, 8'h35, 8'hC9, 8'hC9);
    test_mode(2'b10, 8'h96, 8'h96, 8'h5A, 8'h5A);
    test_mode(2'b11, 8'h69, 8'h69, 8'hB4, 8'hB4);

 
    $display("Testing corner patterns");
    set_mode(2'b00);
    tx_data = 8'h00;
    cs_release;
    cs_assert;
    send_byte(8'h00, 8'h00, 8'h00, 8'h00);
    cs_release;

    tx_data = 8'hFF;
    cs_assert;
    send_byte(8'hFF, 8'hFF, 8'hFF, 8'hFF);
    cs_release;

    // CS abort in every mode
    test_cs_abort(2'b00);
    test_cs_abort(2'b01);
    test_cs_abort(2'b10);
    test_cs_abort(2'b11);

    // Reset during a transfer
    test_reset_midtransfer;

    // Random bytes, CS toggled between bytes, all modes
    $display("Testing random data");
    for (k = 0; k < 40; k = k + 1) begin
        set_mode(k[1:0]);
        rnd_rx  = $random;
        rnd_tx  = $random;
        tx_data = rnd_tx;
        cs_release;
        cs_assert;
        send_byte(rnd_rx, rnd_rx, rnd_tx, rnd_tx);
    end
    cs_release;

    // Final result
    if (errors == 0)
        $display("ALL TESTS PASSED");
    else
        $display("TESTS FAILED: %0d errors", errors);

    $finish;
end

endmodule



