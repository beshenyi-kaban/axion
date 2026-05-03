# axion

A UVM-style verification IP (VIP) for the AMBA AXI4 protocol. `axion` provides
a configurable master/slave/monitor agent, a scoreboard with ID-based
out-of-order tracking, functional coverage, and a library of assertions
suitable for protocol-compliance and stress testing.

The VIP targets IEEE 1800-2017 SystemVerilog and UVM 1.2. It has been used in
production tape-outs for SoC integration teams and supports AXI4, AXI4-Lite
and a subset of AXI3 (through legacy mode).

## Features

* Full-duplex master / slave / passive agent (selected via `uvm_active_passive_enum`)
* Configurable data width (32–1024 bits), address width up to 64 bits, ID width
  up to 16 bits
* Burst types: FIXED, INCR, WRAP — with 4 KB boundary protection
* Out-of-order response support, configurable per-ID outstanding depth
* Write-strobe / narrow-transfer handling
* Functional coverage (burst length, size, type, ID, response, address
  alignment) and protocol assertions (`axion_assertions.sv`)
* Reactive slave with backpressure and configurable response latency
* Scoreboard with reference memory model (sparse, address-keyed)
* Reset-aware sequencer and driver
* Convenience sequences: `axion_seq_single_write`, `axion_seq_burst_read`,
  `axion_seq_random_traffic`, `axion_seq_unaligned`

## Layout

```
src/
  axion_pkg.sv          -- top-level package
  axion_if.sv           -- interface + clocking blocks
  axion_config.sv       -- agent configuration object
  axion_transaction.sv  -- AXI transaction class
  axion_driver.sv       -- master driver
  axion_responder.sv    -- reactive slave
  axion_monitor.sv      -- passive monitor
  axion_sequencer.sv
  axion_agent.sv
  axion_scoreboard.sv
  axion_coverage.sv
  axion_env.sv
  axion_assertions.sv
  sequences/
    axion_base_seq.sv
    axion_random_seq.sv
    axion_burst_seq.sv
  util/
    axion_mem.sv        -- sparse reference memory
    axion_id_table.sv   -- per-ID outstanding tracker
examples/
  smoke_test.sv
sim/
  Makefile
  filelist.f
docs/
  protocol_notes.md
```

## Quick start

```sh
cd sim
make TEST=smoke_test SIMULATOR=vcs
```

A Questa/Xcelium flow is available via `SIMULATOR=questa` / `xcelium`.

## License

Apache-2.0.
