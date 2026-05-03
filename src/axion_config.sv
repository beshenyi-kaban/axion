//-----------------------------------------------------------------------------
// axion_config.sv
//
// Per-agent configuration. One instance per axion_agent; placed in the UVM
// config DB by the test/env, retrieved by the agent during build_phase.
//-----------------------------------------------------------------------------

class axion_config extends uvm_object;
  `uvm_object_utils(axion_config)

  // Geometry --------------------------------------------------------------
  int unsigned addr_width = 32;
  int unsigned data_width = 64;
  int unsigned id_width   = 4;
  int unsigned user_width = 1;

  // Behavioural -----------------------------------------------------------
  // Number of outstanding write/read transactions allowed in flight per ID.
  // The driver uses semaphores keyed by ID to enforce this.
  int unsigned max_outstanding = 16;

  // Whether the agent is active (master / slave) or passive (monitor only).
  uvm_active_passive_enum is_active = UVM_ACTIVE;

  // Whether this agent acts as master or slave when active.
  bit is_master = 1'b1;

  // Reactive slave timing: maximum random delay (in cycles) before AWREADY,
  // WREADY, ARREADY are asserted, and before BVALID/RVALID respond.
  int unsigned max_resp_delay = 4;

  // Coverage / scoreboard enables
  bit has_coverage   = 1'b1;
  bit has_scoreboard = 1'b1;

  // Address range tracked by the reference memory. Out-of-range accesses
  // produce a SLVERR response and are not compared.
  bit [63:0] mem_base = 64'h0;
  bit [63:0] mem_size = 64'h1_0000_0000;  // 4 GB by default

  // Legacy AXI3 mode: caps AWLEN/ARLEN at 16 beats. AXI4 allows 256 for INCR.
  bit axi3_legacy = 1'b0;

  // Virtual interface handle. Assigned by the test before build_phase.
  virtual axion_if vif;

  function new(string name = "axion_config");
    super.new(name);
  endfunction

  // Convenience: bytes per beat at the configured data width.
  function int unsigned bytes_per_beat();
    return data_width / 8;
  endfunction

  // Maximum legal AxLEN value (encoded; actual beats = AxLEN + 1).
  function bit [7:0] max_axlen();
    // AXI3 allows up to 16 beats; AXI4 INCR up to 256 beats. WRAP/FIXED
    // are always capped at 16 regardless of version.
    return axi3_legacy ? 8'd15 : 8'd255;
  endfunction

endclass : axion_config
