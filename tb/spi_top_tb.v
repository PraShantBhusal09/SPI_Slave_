`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 12/22/2026 10:11:48 AM
// Design Name: 
// Module Name: spi_top_tb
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


module spi_top_tb;

    reg clk;
    reg rst;

    reg sclk;
    reg cs;
    reg mosi;

    reg [1:0] spi_mode;
    reg [7:0] tx_data;

    wire miso;
    wire [7:0] rx_data;
    wire rx_valid;

    reg [7:0] master_rx;
    reg [7:0] received_data;
    reg rx_valid_seen;

    integer i;
    integer mode;

    // 50 MHz FPGA clock
    always #10 clk = ~clk;

    // DUT
    spi_top uut (
        .clk(clk),
        .rst(rst),
        .sclk(sclk),
        .cs(cs),
        .mosi(mosi),
        .miso(miso),
        .spi_mode(spi_mode),
        .tx_data(tx_data),
        .rx_data(rx_data),
        .rx_valid(rx_valid)
    );

    // Monitor rx_valid
    always @(posedge clk) begin
        if (rx_valid)
            rx_valid_seen = 1'b1;
    end

    // SPI master transfer
    task spi_transfer;
        input [7:0] master_tx;
        input [7:0] slave_tx;
        input [1:0] current_mode;

        reg cpol;
        reg cpha;

        begin
            cpol = current_mode[1];
            cpha = current_mode[0];

            master_rx = 8'h00;

            for (i = 7; i >= 0; i = i - 1) begin

                if (cpha == 0) begin

                    // Set MOSI before sampling edge
                    mosi = master_tx[i];

                    #500;

                    // Leading edge
                    sclk = ~cpol;
                    #1;

                    // Sample MISO
                    master_rx[i] = miso;

                    #499;

                    // Trailing edge
                    sclk = cpol;

                end
                else begin

                    #500;

                    // Leading edge
                    sclk = ~cpol;

                    // Change MOSI after leading edge
                    #1;
                    mosi = master_tx[i];

                    #499;

                    // Trailing edge
                    sclk = cpol;
                    #1;

                    // Sample MISO
                    master_rx[i] = miso;

                end
            end

            // Allow synchronized signals and FSM to settle
            repeat (10) @(posedge clk);

            received_data = rx_data;


            $display("SPI MODE       : %0d", current_mode);
            $display("MASTER TX      : %h", master_tx);
            $display("SLAVE TX       : %h", slave_tx);
            $display("SLAVE RX       : %h", received_data);
            $display("MASTER RX      : %h", master_rx);
            $display("RX VALID       : %b", rx_valid_seen);

            if (received_data === master_tx && rx_valid_seen)
                $display("RX TEST        : PASSED");
            else
                $display("RX TEST        : FAILED");

            if (master_rx === slave_tx)
                $display("TX TEST        : PASSED");
            else
                $display("TX TEST        : FAILED");


        end
    endtask


    // Main test sequence
    initial begin

        clk = 0;
        rst = 0;

        sclk = 0;
        cs = 1;
        mosi = 0;

        spi_mode = 2'b00;
        tx_data = 8'h00;

        master_rx = 0;
        received_data = 0;
        rx_valid_seen = 0;

        // Reset
        repeat (5) @(posedge clk);
        rst = 1;

        repeat (10) @(posedge clk);


        $display("       SPI TOP MODULE TEST");


        // Test all four SPI modes
        for (mode = 0; mode < 4; mode = mode + 1) begin

            // Set mode, idle clock, and TX data before selecting slave
            case (mode)
                0: begin
                    spi_mode = 2'b00;
                    tx_data = 8'h3C;
                end
                1: begin
                    spi_mode = 2'b01;
                    tx_data = 8'hC9;
                end
                2: begin
                    spi_mode = 2'b10;
                    tx_data = 8'h5A;
                end
                3: begin
                    spi_mode = 2'b11;
                    tx_data = 8'h69;
                end
            endcase

            sclk = spi_mode[1];

            repeat (10) @(posedge clk);

            // Select slave
            cs = 0;

            repeat (10) @(posedge clk);

            rx_valid_seen = 0;

            case (mode)
                0: spi_transfer(8'hA6, 8'h3C, 2'b00);
                1: spi_transfer(8'h35, 8'hC9, 2'b01);
                2: spi_transfer(8'h96, 8'h5A, 2'b10);
                3: spi_transfer(8'hF0, 8'h69, 2'b11);
            endcase

            // Deselect slave
            cs = 1;

            repeat (10) @(posedge clk);

            // Check MISO high impedance
            if (miso === 1'bz)
                $display("MISO DISABLE    : PASSED");
            else
                $display("MISO DISABLE    : FAILED");

            repeat (10) @(posedge clk);

        end


        $display("       TESTING COMPLETED");


        $finish;

    end

endmodule