# SPI Slave Implementation in Verilog

This project is an implementation of an SPI slave using Verilog HDL. I designed the slave to support all four SPI modes (Mode 0, Mode 1, Mode 2 and Mode 3).

The design is divided into four main modules: input synchronization, edge detection, SPI control and top-level integration. I also developed separate testbenches to verify the modules and the complete SPI slave operation.

## Overview

SPI (Serial Peripheral Interface) is a synchronous communication protocol used for data exchange between a master and slave device.

In this project, the FPGA acts as the SPI slave. It receives serial data from the master through MOSI and sends data back through MISO. The master controls the communication using SCLK and the active-low chip select signal (CS).

Since the SPI signals are external to the FPGA clock domain, I used input synchronization before processing them. The synchronized clock is then passed to the edge detector, which identifies its rising and falling edges. These edges are used by the FSM to control data sampling and shifting.

## Features

- Supports all four SPI modes using CPOL and CPHA.
- 8-bit data transfer (MSB first).
- Separate modules for synchronization and edge detection.
- FSM-based data transmission and reception.
- Active-low chip select.
- MISO output enable control.
- Supports consecutive byte transfers while CS remains low.
- Individual and top-level testbenches.

## Design Architecture

The design is divided into four modules. Each module performs a separate task, making the overall design easier to understand and test.

```text
             SPI Master
           SCLK, MOSI, CS
                 |
                 v
          +-------------+
          |  spi_sync   |
          +-------------+
                 |
                 v
        +-------------------+
        | spi_edge_detector |
        +-------------------+
                 |
                 v
          +-------------+
          |   spi_fsm   |
          +-------------+
             |       |
          RX data   MISO
          RX valid
                 |
                 v
              spi_top
```

The `spi_top` module connects all the modules and provides the external SPI interface.

## RTL Modules

### 1. spi_sync.v

This module synchronizes the incoming SCLK, MOSI and CS signals with the internal FPGA clock.

I used a two-stage flip-flop synchronizer for each input signal. The synchronized outputs are `sclk_sync`, `mosi_sync` and `cs_sync`.

### 2. spi_edge_detector.v

This module detects the rising and falling edges of the synchronized SCLK signal.

It generates two output pulses:

- `sclk_rise` – indicates a rising edge.
- `sclk_fall` – indicates a falling edge.

These signals are passed to the FSM, which uses them to determine when data should be sampled and shifted.

### 3. spi_fsm.v

This is the main control module of the SPI slave. It handles both data transmission and reception.

The FSM uses the synchronized signals, detected clock edges and CPOL/CPHA settings to control the operation. It also manages the transmit and receive shift registers, bit counter and `rx_valid` signal.

After receiving 8 bits, the received byte is available at `rx_data`, and `rx_valid` indicates that a complete byte has been received.

The FSM has four states:

- IDLE
- LOAD
- SHIFT
- DONE

The operation of these states is explained in the FSM section below.

### 4. spi_top.v

This is the top-level module of the project. It connects the synchronizer, edge detector and FSM.

The two-bit `spi_mode` input is used to select the SPI mode.

| SPI Mode | CPOL | CPHA |
|---|---:|---:|
| Mode 0 | 0 | 0 |
| Mode 1 | 0 | 1 |
| Mode 2 | 1 | 0 |
| Mode 3 | 1 | 1 |

The module also handles the MISO output enable. When the slave is not selected, MISO is placed in the high-impedance state (`Z`).

## SPI Frame Structure

The data transfer in this design is based on an 8-bit frame. Data is transferred MSB first, starting from bit 7 and ending at bit 0.

During communication, the master pulls CS low to select the slave. SCLK provides the clock transitions required for data transfer.

| Signal | Description |
|---|---|
| CS | Selects the slave when low |
| SCLK | Provides clock pulses for data transfer |
| MOSI | Carries data from master to slave |
| MISO | Carries data from slave to master |

### 8-bit Data Transfer

```text
                  SPI Data Frame

Bit Position       7    6    5    4    3    2    1    0

MOSI (Master)     D7   D6   D5   D4   D3   D2   D1   D0

MISO (Slave)      Q7   Q6   Q5   Q4   Q3   Q2   Q1   Q0

CS              _______________________________________
                Low during the selected transfer
```

Here, `D[7:0]` represents the data sent by the master, while `Q[7:0]` represents the data sent by the slave.

MOSI and MISO work simultaneously. While the master sends one bit to the slave, the slave can also send one bit back to the master.

The clock edges used for sampling and shifting depend on the selected SPI mode.

### SPI Clock Modes

The SPI mode is selected using two signals: CPOL and CPHA.

In this implementation, `spi_mode[1]` is connected to CPOL and `spi_mode[0]` is connected to CPHA.

| Mode | CPOL | CPHA | Clock Idle Level | Sampling Edge |
|---|---:|---:|---|---|
| 0 | 0 | 0 | Low | Rising |
| 1 | 0 | 1 | Low | Falling |
| 2 | 1 | 0 | High | Falling |
| 3 | 1 | 1 | High | Rising |

The leading edge is the first transition from the idle clock level, while the trailing edge is the second transition.

CPOL determines the idle clock level, and CPHA determines which edge is used for sampling data.

### Consecutive Data Transfers

The design supports consecutive 8-bit transfers while CS remains low.

After receiving the eighth bit, the FSM updates `rx_data` and generates a one-cycle `rx_valid` pulse. The FSM can then prepare for the next byte without requiring the master to release CS after every byte.

When CS goes high, the current transfer is ended and the MISO output is disabled.

## FSM Operation

The SPI control module uses a four-state finite state machine. Each state handles a particular part of the data transfer.

| State | Operation |
|---|---|
| IDLE | Waits for the master to select the slave by pulling CS low. |
| LOAD | Loads `tx_data` into the transmit shift register and initializes the receive register and bit counter. |
| SHIFT | Handles MOSI sampling and MISO data shifting according to the selected SPI mode. |
| DONE | Indicates completion of an 8-bit reception and updates `rx_data` and `rx_valid`. |

### FSM State Diagram

```text
               CS = 0
                  |
                  v
             +---------+
             |  IDLE   |
             +---------+
                  |
                  v
             +---------+
             |  LOAD   |
             +---------+
                  |
                  v
             +---------+
       +---->|  SHIFT  |
       |     +---------+
       |          |
       |     8 bits received
       |          |
       |          v
       |     +---------+
       +-----|  DONE   |
             +---------+
                  |
             Next byte
             while CS = 0
                  |
                  +------> SHIFT

       CS = 1 returns the FSM to IDLE
```

**IDLE:** The FSM remains in this state until the master selects the slave. The MISO output is disabled while waiting.

**LOAD:** Once the slave is selected, the transmit data is loaded into the shift register. The receive register and bit counter are also initialized.

**SHIFT:** This state performs the actual data transfer. MOSI is sampled on the selected sampling edge, while the transmit register is shifted on the selected shifting edge. The bit counter keeps track of the received bits.

**DONE:** After eight bits have been received, the FSM updates `rx_data` and asserts `rx_valid`. If CS is still low, the FSM can continue with the next byte. Otherwise, it returns to IDLE.

For CPHA = 1, the `first_shift` control is used to handle the initial transmit bit correctly.

The `rx_valid` signal is cleared during normal operation and asserted for one internal clock cycle when a complete byte is received.

## Top-Level Interface

The following signals are available at the top-level module.

| Signal | Direction | Width | Description |
|---|---|---:|---|
| clk | Input | 1 | Internal FPGA clock |
| rst | Input | 1 | Active-low reset |
| sclk | Input | 1 | SPI clock from master |
| cs | Input | 1 | Active-low chip select |
| mosi | Input | 1 | Master-to-slave data |
| miso | Output | 1 | Slave-to-master data |
| spi_mode | Input | 2 | SPI mode selection |
| tx_data | Input | 8 | Data to be transmitted |
| rx_data | Output | 8 | Received data |
| rx_valid | Output | 1 | Indicates a completed byte |

## Project Structure

```text
SPI_Slave/
│
├── rtl/
│   ├── spi_sync.v
│   ├── spi_edge_detector.v
│   ├── spi_fsm.v
│   └── spi_top.v
│
├── tb/
│   ├── spi_sync_tb.v
│   ├── spi_edge_detector_tb.v
│   ├── spi_fsm_tb.v
│   └── spi_top_tb.v
│
├── waveform_result/
│   └── simulation_result.png
│
└── README.md
```

## Simulation and Verification

I used Xilinx Vivado and its built-in XSim simulator to test the design.

Separate testbenches were developed for the individual modules, followed by a top-level testbench to check the complete SPI slave.

The main tests covered:

- Input synchronization.
- Rising and falling edge detection.
- FSM operation.
- Data transmission and reception in all four SPI modes.
- MISO output disable when the slave is not selected.

### Top-Level Simulation Results

The following table shows the results obtained from the top-level testbench.

| SPI Mode | Master TX | Slave TX | Slave RX | Master RX | RX Valid | RX Test | TX Test | MISO Disable |
|---|---|---|---|---|---|---|---|---|
| Mode 0 | A6 | 3C | A6 | 3C | 1 | PASS | PASS | PASS |
| Mode 1 | 35 | C9 | 35 | C9 | 1 | PASS | PASS | PASS |
| Mode 2 | 96 | 5A | 96 | 5A | 1 | PASS | PASS | PASS |
| Mode 3 | F0 | 69 | F0 | 69 | 1 | PASS | PASS | PASS |

Both the slave (`SLAVE RX`) and master (`MASTER RX`) received the expected bytes in all four SPI modes, and the MISO disable check passed in every mode.

**Note:** In an earlier simulation run, `MASTER RX` printed `00`, `3C`, `92` and `5A` because `spi_top_tb.v` updated `tx_data`, `spi_mode` and the idle `sclk` level after `cs` was already pulled low, and did not check `MASTER RX`. Moving those assignments before `cs = 0` and adding the `TX TEST` check fixed the issue without changing the RTL modules.

### Simulation Waveform

The following is the waveform obtained from the top-level simulation in Vivado.

It shows the clock, reset, SPI signals, selected SPI mode, transmit and receive data, and the `rx_valid` signal.

![SPI Top-Level Simulation](waveform_result/simulation_result.png)

### Simulation Console Output

The following is the output obtained after running the top-level testbench.

```text
SPI TOP MODULE TEST

SPI MODE       : 0
MASTER TX      : a6
SLAVE TX       : 3c
SLAVE RX       : a6
MASTER RX      : 3c
RX VALID       : 1
RX TEST        : PASSED
TX TEST        : PASSED
MISO DISABLE   : PASSED

SPI MODE       : 1
MASTER TX      : 35
SLAVE TX       : c9
SLAVE RX       : 35
MASTER RX      : c9
RX VALID       : 1
RX TEST        : PASSED
TX TEST        : PASSED
MISO DISABLE   : PASSED

SPI MODE       : 2
MASTER TX      : 96
SLAVE TX       : 5a
SLAVE RX       : 96
MASTER RX      : 5a
RX VALID       : 1
RX TEST        : PASSED
TX TEST        : PASSED
MISO DISABLE   : PASSED

SPI MODE       : 3
MASTER TX      : f0
SLAVE TX       : 69
SLAVE RX       : f0
MASTER RX      : 69
RX VALID       : 1
RX TEST        : PASSED
TX TEST        : PASSED
MISO DISABLE   : PASSED

TESTING COMPLETED
```

The simulation completed at 36,250 ns.

## Running the Simulation in Vivado

To run the simulation:

1. Open the project in Xilinx Vivado.
2. Add the Verilog files from the `rtl` folder as design sources.
3. Add the required testbench from the `tb` folder.
4. Set the testbench as the simulation top module.
5. Select **Run Simulation → Run Behavioral Simulation**.
6. Run the simulation and check the waveform and Tcl console.

The individual testbenches can be run separately. To test the complete design, use `spi_top_tb.v`.

## Tools Used

- Verilog HDL
- Xilinx Vivado
- XSim Simulator

## Future Improvements

- Add extra test cases 
- Test the design with an external SPI master.
- Implement and verify the design on an FPGA board.
- Add support for configurable data widths.