Low Power UART Design Using VHDL

1. Project Overview

This project presents the design and simulation of a Low-Power Universal Asynchronous Receiver Transmitter (UART) using VHDL.
The project compares a conventional UART system with a proposed Low-Power UART system. The main aim is to reduce unnecessary internal switching activity using a Clock Enable Mechanism while maintaining reliable serial data transmission and reception.
The design is implemented and verified using VHDL simulation in Xilinx Vivado.

2. Objectives

- To design a conventional UART transmitter and receiver using VHDL.
- To develop a Low-Power UART using clock enable control.
- To reduce unnecessary switching activity during idle conditions.
- To maintain reliable data transmission and reception.
- To compare Normal UART and Low-Power UART through simulation results.

3. Block Diagram

The UART system consists of the following major blocks:
- Transmitter (TX)
- Receiver (RX)
- Baud Rate Generator
- TX Controller
- RX Controller
- TX Shift Register
- RX Shift Register
- Clock Enable Control

4. Working Principle

UART is a serial communication protocol that transfers data one bit at a time.
The transmitter converts parallel data into serial data, while the receiver converts received serial data back into parallel data.
The UART communication frame consists of:
- 1 Start Bit
- 8 Data Bits
- 1 Stop Bit
Data is transmitted from the Least Significant Bit (LSB) first.

5. Proposed Low-Power Technique
6. 
The main feature of this project is the Clock Enable Mechanism.
In a conventional UART, internal counters and control circuits may continue to operate with the system clock even when communication is not taking place.
In the proposed Low-Power UART, clock enable signals control the operation of selected internal registers and counters.
- During transmission, the required TX blocks are enabled.
- During reception, the required RX blocks are enabled.
- During idle conditions, unnecessary internal operations are disabled.
- The two-flip-flop receiver synchronizer remains active to detect incoming data safely.
This reduces unnecessary internal switching activity without stopping the main system clock.

6. Simulation and Verification

The project is implemented and simulated using Xilinx Vivado.
Both Normal UART and Low-Power UART are tested using a common comparison testbench.
Six test data bytes are used:

- 55,A3,FF,00,3C,C7

The simulation verifies:
- Correct data transmission.
- Correct data reception.
- Data matching between transmitter and receiver.
- Frame error detection.
- Clock enable operation in the Low-Power UART.

 7. Simulation Results

The simulation results demonstrate successful communication in both designs.

| Parameter | Normal UART | Low-Power UART |
|---|---:|---:|
| Bytes Transmitted | 6 | 6 |
| Bytes Received Correctly | 6 | 6 |
| Data Mismatch | 0 | 0 |
| Frame Errors | 0 | 0 |

The Low-Power UART also demonstrates reduced unnecessary internal activity through clock enable control.

 8. Tools and Technologies

- Hardware Description Language: VHDL
- Simulation Tool: Xilinx Vivado 2025.1
- Design Type: RTL Design
- Verification: VHDL Testbenches
- Implementation: Simulation-based

 9. Applications

- Low-power embedded systems
- Serial communication interfaces
- Microcontroller-based systems
- Battery-operated electronic devices
- Digital communication systems

 10. Conclusion

The proposed Low-Power UART successfully performs serial data transmission and reception using VHDL.
The clock enable mechanism reduces unnecessary switching activity in selected internal registers and counters during idle conditions.
Simulation results confirm that both Normal UART and Low-Power UART successfully transmit and receive all six test bytes without data mismatch or frame errors.
Thus, the proposed design demonstrates improved switching activity management while maintaining reliable UART communication.

11. Future Scope

- FPGA-based hardware implementation.
- Further reduction in dynamic power consumption.
- Power estimation and comparison using synthesis tools.
- Optimization of clock enable control.
- Extension to configurable baud rates and UART frame formats.


Project Domain: VLSI Design  
Project Title: Low Power UART Design Using VHDL  
Language: VHDL  
Simulation Tool: Xilinx Vivado 2025.1

