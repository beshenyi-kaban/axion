//-----------------------------------------------------------------------------
// axion_pkg.sv
//
// Top-level package for the axion AXI4 verification IP. Imports UVM and
// publishes the configuration object, transaction, agent, environment and
// scoreboard. Sequence library is in axion::sequences (see sequences/).
//
// All parameterizable widths are surfaced as package-level localparams; the
// agent reads them from the config object at run time so that a single
// compiled image can host multiple agents of different geometry.
//-----------------------------------------------------------------------------

package axion_pkg;

  import uvm_pkg::*;
  `include "uvm_macros.svh"

  // -------------------------------------------------------------------------
  // Protocol constants
  // -------------------------------------------------------------------------

  // AXI burst type encodings (see ARM IHI 0022E, A3-48)
  typedef enum bit [1:0] {
    AXI_BURST_FIXED = 2'b00,
    AXI_BURST_INCR  = 2'b01,
    AXI_BURST_WRAP  = 2'b10
  } axi_burst_e;

  // AXI response codes
  typedef enum bit [1:0] {
    AXI_OKAY   = 2'b00,
    AXI_EXOKAY = 2'b01,
    AXI_SLVERR = 2'b10,
    AXI_DECERR = 2'b11
  } axi_resp_e;

  typedef enum bit { AXI_READ = 1'b0, AXI_WRITE = 1'b1 } axi_dir_e;

  // Maximum supported widths. Individual agents may use less; these bound the
  // static array sizes inside the transaction class.
  localparam int AXION_MAX_DATA_BITS = 1024;
  localparam int AXION_MAX_ADDR_BITS = 64;
  localparam int AXION_MAX_ID_BITS   = 16;
  localparam int AXION_MAX_BEATS     = 256;  // AxLEN is 8 bits => up to 256

  // 4 KB boundary, in bytes.  Bursts may not cross this (A3.4.1).
  localparam int AXION_BOUNDARY = 12'h1000;

  // -------------------------------------------------------------------------
  // Source files
  // -------------------------------------------------------------------------
  `include "axion_config.sv"
  `include "axion_transaction.sv"
  `include "util/axion_mem.sv"
  `include "util/axion_id_table.sv"
  `include "axion_sequencer.sv"
  `include "axion_driver.sv"
  `include "axion_responder.sv"
  `include "axion_monitor.sv"
  `include "axion_coverage.sv"
  `include "axion_scoreboard.sv"
  `include "axion_agent.sv"
  `include "axion_env.sv"

  `include "sequences/axion_base_seq.sv"
  `include "sequences/axion_random_seq.sv"
  `include "sequences/axion_burst_seq.sv"

endpackage : axion_pkg
