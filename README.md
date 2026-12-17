
# Five-Port Network-on-Chip (NoC) Router
### RTL Design and Functional Verification using SystemVerilog

A modular, parameterized five-port Network-on-Chip (NoC) router implemented using SystemVerilog. The design integrates input buffering, XY dimension-order routing, round-robin arbitration, crossbar switching, and ready/valid flow control.

---

## Table of Contents

- [Project Overview](#project-overview)
- [Key Features](#key-features)
- [Router Architecture](#router-architecture)
- [Packet Format](#packet-format)
- [Routing Algorithm](#routing-algorithm)
- [Arbitration Mechanism](#arbitration-mechanism)
- [Flow Control](#flow-control)
- [RTL Module Description](#rtl-module-description)
- [Project Directory Structure](#project-directory-structure)
- [Verification Methodology](#verification-methodology)
- [Simulation Instructions](#simulation-instructions)
- [Design Specifications](#design-specifications)
- [Current Limitations](#current-limitations)
- [Future Enhancements](#future-enhancements)
- [Tools and Technologies](#tools-and-technologies)

---

## Project Overview

A Network-on-Chip (NoC) is an on-chip communication architecture that enables efficient data exchange between processing elements, memory units, and other IP blocks in a System-on-Chip (SoC).

This project implements a **five-port NoC router** that receives packets from different input directions, determines their destination, arbitrates between competing requests, and forwards packets through the appropriate output port.

The router consists of five input FIFOs, routing logic, per-output arbitration logic, and a five-port crossbar.

### Router Ports

| Port | Description |
|---|---|
| LOCAL | Connected to the local processing element |
| NORTH | Connected to the northern neighboring router |
| SOUTH | Connected to the southern neighboring router |
| EAST | Connected to the eastern neighboring router |
| WEST | Connected to the western neighboring router |

The architecture uses deterministic XY dimension-order routing and round-robin arbitration to manage packet transfers.

---

## Key Features

- Five-port router architecture.
- Parameterized data width and FIFO depth.
- Independent input FIFO buffering.
- Deterministic XY dimension-order routing.
- Per-output round-robin arbitration.
- Five-requester arbitration in the integrated router.
- Arbitration locking during downstream stalls.
- Five-port crossbar switching.
- Ready/valid handshake-based flow control.
- Modular and reusable SystemVerilog RTL.
- Directed testbenches for individual RTL components and router integration.

---

## Router Architecture

The router follows a buffered input architecture in which each input port has an independent FIFO.

The major functional stages are:

1. **Input Interface:** Receives packet data and valid signals from the five input ports.
2. **Input Buffering:** Stores incoming packets in their respective FIFOs.
3. **Route Computation:** Examines destination coordinates from the head packet of each non-empty FIFO.
4. **Request Generation:** Generates output requests based on the routing decision.
5. **Arbitration:** Selects one requesting input for each output port.
6. **Crossbar Switching:** Establishes the selected input-to-output data path.
7. **Output Interface:** Transfers packets using ready/valid handshaking.

### Conceptual Block Diagram

```text
                  +---------------------------+
                  |       Input Ports         |
                  | LOCAL NORTH SOUTH EAST WEST|
                  +-------------+-------------+
                                |
                                v
                  +---------------------------+
                  |      Input FIFO Bank      |
                  |       5 Independent       |
                  |           FIFOs           |
                  +-------------+-------------+
                                |
                                v
                  +---------------------------+
                  |       Routing Units       |
                  |    XY Dimension-Order     |
                  |         Routing           |
                  +-------------+-------------+
                                |
                                v
                  +---------------------------+
                  |      Request Matrix       |
                  +-------------+-------------+
                                |
                                v
                  +---------------------------+
                  |   Round-Robin Arbiters    |
                  |    One Per Output Port    |
                  +-------------+-------------+
                                |
                                v
                  +---------------------------+
                  |         Crossbar          |
                  |        5 x 5              |
                  +-------------+-------------+
                                |
                                v
                  +---------------------------+
                  |       Output Ports        |
                  | LOCAL NORTH SOUTH EAST WEST|
                  +---------------------------+
```

*Note: This is a conceptual representation of the router datapath and control architecture.*

---

## Packet Format

The router uses a 32-bit packet format.

| Bit Positions | Field | Width |
|---|---|---|
| [31:30] | Destination X Coordinate | 2 bits |
| [29:28] | Destination Y Coordinate | 2 bits |
| [27:24] | Source ID | 4 bits |
| [23:0] | Payload | 24 bits |

### Packet Field Description

- **Destination X:** Specifies the horizontal destination coordinate.
- **Destination Y:** Specifies the vertical destination coordinate.
- **Source ID:** Identifies the packet source.
- **Payload:** Contains the actual information being transmitted.

The routing unit examines the destination coordinates to determine the appropriate output direction.

---

## Routing Algorithm

The router implements **XY Dimension-Order Routing (DOR)**.

In XY routing, packets first travel along the X dimension and then along the Y dimension.

The routing decision is based on comparing the destination coordinates with the current router coordinates.

### Routing Conditions

| Condition | Output Direction |
|---|---|
| dest_x > current_x | EAST |
| dest_x < current_x | WEST |
| dest_x == current_x and dest_y > current_y | NORTH |
| dest_x == current_x and dest_y < current_y | SOUTH |
| dest_x == current_x and dest_y == current_y | LOCAL |

### Route Encoding

| Direction | Encoding |
|---|---|
| LOCAL | 3'b000 |
| NORTH | 3'b001 |
| SOUTH | 3'b010 |
| EAST | 3'b011 |
| WEST | 3'b100 |

The routing unit is implemented using combinational logic.

---

## Arbitration Mechanism

Multiple input ports may request the same output port simultaneously.

To resolve these conflicts, the integrated router uses **round-robin arbitration**.

### Working Principle

1. Each output port has an independent arbiter.
2. Each arbiter receives requests from five input ports.
3. The arbiter selects one requesting input.
4. The selected input is granted access to the corresponding output.
5. The arbitration priority rotates after an accepted transfer.

### Stall Locking

The integrated arbiter also incorporates a locking mechanism.

When an output is not ready to accept a packet, the arbiter retains its selected grant while the transfer is stalled.

This prevents the selected input from changing during downstream backpressure.

---

## Flow Control

The router uses a **Ready/Valid handshake protocol** for communication between input and output interfaces.

### Input Handshake

An input packet is accepted when:

```text
in_valid && in_ready
```

- `in_valid`: Indicates that the input packet is available.
- `in_ready`: Indicates that the input FIFO can accept a packet.

### Output Handshake

An output packet is transferred when:

```text
out_valid && out_ready
```

- `out_valid`: Indicates that valid packet data is available.
- `out_ready`: Indicates that the downstream receiver can accept the packet.

The FIFO prevents writes when full and reads when empty.

---

## RTL Module Description

| RTL File | Module | Functionality |
|---|---|---|
| noc_router.sv | noc_router | Top-level integration of the five-port router |
| noc_router.sv | noc_arbiter5 | Five-requester round-robin arbiter with stall locking |
| input_fifo.sv | input_fifo | Parameterized FIFO for input buffering |
| routing_unit.sv | routing_unit | XY dimension-order routing logic |
| crossbar.sv | crossbar | Five-port combinational switching network |
| router_arbiter.sv | router_arbiter | Separate four-requester round-robin arbiter |
| noc_mesh.sv | - | Mesh source placeholder; not implemented |

### Input FIFO

The input FIFO provides temporary storage for packets arriving at each input port.

Features include:

- Independent read and write pointers.
- FIFO occupancy counter.
- Full and empty status flags.
- Pointer wrapping.
- Simultaneous read and write handling.
- Protection against writes when full and reads when empty.

### Routing Unit

The routing unit determines the output direction by comparing destination coordinates with the current router coordinates.

It implements deterministic XY routing using combinational logic.

### Round-Robin Arbiter

The integrated router contains a five-requester arbiter for each output port.

It selects one requesting input and rotates arbitration priority after accepted transfers.

### Crossbar

The crossbar provides the data path between input FIFOs and output ports.

It uses selection signals generated by the arbitration logic to establish the appropriate input-to-output connection.

---

## Project Directory Structure

```text
NoC_Verification_Project/
│
├── rtl/
│   ├── noc_router.sv
│   ├── input_fifo.sv
│   ├── routing_unit.sv
│   ├── router_arbiter.sv
│   ├── crossbar.sv
│   └── noc_mesh.sv
│
├── tb/
│   ├── tb_router.sv
│   ├── tb_input_fifo.sv
│   ├── tb_routing_unit.sv
│   ├── tb_crossbar.sv
│   ├── tb_arbiter.sv
│   ├── tb_mesh.sv
│   ├── packet_generator.sv
│   ├── monitor.sv
│   └── scoreboard.sv
│
├── assertions/
│   ├── fifo_assertions.sv
│   └── router_assertions.sv
│
├── scripts/
│   ├── run_routing_test.do
│   ├── run_sim.do
│   └── run_regression.py
│
├── docs/
│   ├── architecture.md
│   ├── design_notes.md
│   └── verification_plan.md
│
├── screenshots/
│
└── README.md
```

---

## Verification Methodology

The project includes directed SystemVerilog testbenches for individual RTL modules and a limited router integration test.

### Verification Components

| Testbench | Design Under Test | Verification Scenarios |
|---|---|---|
| tb_input_fifo.sv | Input FIFO | Reset, write, read, FIFO ordering, full, empty, simultaneous read/write |
| tb_routing_unit.sv | Routing Unit | LOCAL, NORTH, SOUTH, EAST and WEST routing |
| tb_crossbar.sv | Crossbar | Input selection, switching and invalid selector |
| tb_arbiter.sv | Standalone Arbiter | Single request, multiple requests and priority rotation |
| tb_router.sv | Top-Level Router | LOCAL-to-EAST transfer, packet integrity and output stall |

### Verification Approach

**1. FIFO Verification**

- Verify reset functionality.
- Verify correct packet storage and retrieval.
- Verify FIFO ordering.
- Verify full and empty conditions.
- Verify simultaneous read and write operations.

**2. Routing Verification**

- Verify all five routing directions.
- Check destination coordinate comparisons.
- Verify LOCAL delivery when destination coordinates match.

**3. Arbitration Verification**

- Verify single-request arbitration.
- Verify multiple simultaneous requests.
- Verify round-robin priority rotation.
- Verify idle behavior.

**4. Crossbar Verification**

- Verify input-to-output data selection.
- Verify switching functionality.
- Verify invalid selector behavior.

**5. Router Integration Verification**

- Verify packet transfer from LOCAL input to EAST output.
- Verify packet data integrity.
- Verify output stall behavior.
- Verify transfer completion.

*Note: These are the scenarios present in the supplied testbenches. Successful simulation results should be reported only after executing the tests and reviewing their logs.*

---

## Simulation Instructions

The project uses ModelSim/QuestaSim for SystemVerilog simulation.

### Routing Unit Simulation

From the project root directory, execute:

```tcl
do scripts/run_routing_test.do
```

The script compiles:

- rtl/routing_unit.sv
- tb/tb_routing_unit.sv

It then launches the routing testbench and runs the simulation.

### Manual Simulation Commands

**Input FIFO**

```tcl
vlib work
vlog -sv rtl/input_fifo.sv tb/tb_input_fifo.sv
vsim -c work.tb_input_fifo -do "run -all; quit"
```

**Routing Unit**

```tcl
vlib work
vlog -sv rtl/routing_unit.sv tb/tb_routing_unit.sv
vsim -c work.tb_routing_unit -do "run -all; quit"
```

**Crossbar**

```tcl
vlib work
vlog -sv rtl/crossbar.sv tb/tb_crossbar.sv
vsim -c work.tb_crossbar -do "run -all; quit"
```

**Standalone Arbiter**

```tcl
vlib work
vlog -sv rtl/router_arbiter.sv tb/tb_arbiter.sv
vsim -c work.tb_router_arbiter -do "run -all; quit"
```

**Top-Level Router**

```tcl
vlib work
vlog -sv rtl/input_fifo.sv rtl/routing_unit.sv rtl/crossbar.sv rtl/noc_router.sv tb/tb_router.sv
vsim -c work.tb_noc_router -do "run -all; quit"
```

These are individual simulation examples. A complete automated regression flow is not yet implemented.

---

## Design Specifications

| Parameter | Default Value | Description |
|---|---|---|
| DATA_WIDTH | 32 | Data/packet width |
| FIFO_DEPTH | 4 | Entries per input FIFO |
| Number of Ports | 5 | LOCAL, NORTH, SOUTH, EAST, WEST |
| Routing Algorithm | XY | Dimension-order routing |
| Arbitration | Round Robin | Per-output arbitration |
| Flow Control | Ready/Valid | Handshake-based transfer |

### Top-Level Interface Signals

| Signal | Direction | Description |
|---|---|---|
| clk | Input | System clock |
| rst_n | Input | Active-low reset |
| in_data | Input | Packet data from input ports |
| in_valid | Input | Input valid signals |
| in_ready | Output | Input FIFO ready signals |
| out_data | Output | Packet data to output ports |
| out_valid | Output | Output valid signals |
| out_ready | Input | Downstream ready signals |
| current_x | Input | Current router X coordinate |
| current_y | Input | Current router Y coordinate |

The packed input and output buses contain five DATA_WIDTH-wide slices. The LOCAL port occupies the least-significant slice, followed by NORTH, SOUTH, EAST and WEST.

---

## Current Limitations

The following components are present as placeholders or have limited implementation in the current project snapshot:

- Multi-router mesh implementation is not completed.
- SystemVerilog assertion files are currently empty.
- Packet generator, monitor and scoreboard files are currently empty.
- Automated regression scripts are not implemented.
- Router integration verification currently covers limited directed scenarios.
- Synthesis and timing analysis have not been included.

These are identified areas for further development.

---

## Future Enhancements

- Implement and verify a complete multi-router mesh network.
- Extend router verification to all input-to-output combinations.
- Add simultaneous contention scenarios for integrated arbitration.
- Implement reusable packet generators and monitors.
- Develop a scoreboard for packet tracking and checking.
- Add SystemVerilog Assertions for protocol and datapath properties.
- Implement automated regression testing.
- Perform RTL synthesis and timing analysis.
- Evaluate area, timing and resource utilization.

---

## Tools and Technologies

| Technology | Purpose |
|---|---|
| SystemVerilog | RTL design and verification |
| ModelSim / QuestaSim | Functional simulation |
| Git | Version control |
| GitHub | Source code management and project documentation |

---

## Author

**Lovely Priya**

B.Tech – Electronics and Communication Engineering

GitHub: [@lovelypriya2005](https://github.com/lovelypriya2005)

---

*This documentation describes the implementation and verification files in the current project snapshot. Verification status and results should be updated as additional tests are implemented and executed.*
