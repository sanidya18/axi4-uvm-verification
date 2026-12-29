# AXI4 Slave Verification with UVM

Coverage-driven UVM verification of a 1 KB AXI4 slave memory, with a separate SystemVerilog Assertions (SVA) checker for the handshake rules.

![UVM architecture](docs/uvm_architecture.png)

## Results

Full regression in Cadence Xcelium 25.03:

| Test | Transactions | Mismatches | Transaction coverage | WSTRB coverage |
|---|---|---|---|---|
| Basic | 512 | 0 | 41.90% | 33.33% |
| Stress | 600 | 0 | 99.05% | 33.33% |
| Corner case | 15 | 0 | 86.67% | 100% |
| Error injection | 9 | 0 | 52.86% | 33.33% |
| **Regression (all four)** | **1,136** | **0** | **99.05%** | **100%** |

The SVA checker ran 25,622 evaluations with no failures. Its W, B and R stability checks were not exercised, because the driver does not apply back-pressure on those channels.

## Design

`axi4_slave_mem` is a byte-addressable AXI4 slave with 256 words of 32 bits.

- FIXED, INCR and WRAP bursts, up to 16 beats
- 1, 2 and 4 byte transfers
- Byte write strobes (`WSTRB`)
- `SLVERR` for addresses past 1 KB and for misaligned transfers
- One transaction at a time

| State | Next state | Condition |
|---|---|---|
| `IDLE` | `WR_DATA` | `AWVALID` |
| `IDLE` | `RD_DATA` | `ARVALID` and no `AWVALID` |
| `WR_DATA` | `WR_RESP` | Last write beat accepted |
| `WR_RESP` | `IDLE` | `BREADY` |
| `RD_DATA` | `IDLE` | Last read beat accepted |

### Read-only registers

Writes to these addresses are ignored.

| Address | Register | Value |
|---|---|---|
| `0x3F0` | MEM_SIZE | `0x000003F0` |
| `0x3F4` | STATUS | `0x00000001` |
| `0x3F8` | VERSION | `0x00000100` |
| `0x3FC` | SLAVE_ID | `0xA5410001` |

## Testbench

| Component | What it does |
|---|---|
| Transaction | Random address, length, burst, size, data and strobes, with constraints for legal AXI4 bursts |
| Driver | Drives the five channels through a clocking block |
| Monitor | Rebuilds transactions from the bus and checks `WLAST` and `RLAST` timing |
| Scoreboard | Predicts data and responses with its own memory model |
| Coverage | Direction, burst, length, size, response, alignment, burst x length, and `WSTRB` patterns |
| Protocol checker | 12 assertions: VALID held until READY, payload stable while waiting, no X on VALID or READY |

![Protocol checker](docs/protocol_checker.png)

### Tests

| Test | What it covers |
|---|---|
| `axi4_basic_test` | Write and read back every word |
| `axi4_stress_test` | 300 random write and read pairs |
| `axi4_corner_test` | 16-beat burst, WRAP across a boundary, narrow and misaligned access, partial strobes, FIXED burst |
| `axi4_error_test` | Out-of-range addresses, and a burst that crosses the end of memory |
| `axi4_regression_test` | All four on one environment, so coverage adds up |

## Run it

Needs Cadence Xcelium and `make`.

```sh
cd sim
make                          # full regression
make TEST=axi4_corner_test    # one test
```

## Files

```
rtl/     AXI4 slave memory
tb/      interface, UVM environment, tests and protocol checker
sim/     Makefile
docs/    diagrams
```

## Author

Sanidya Benarjee Yajjala
