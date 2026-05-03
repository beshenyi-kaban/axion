//-----------------------------------------------------------------------------
// axion_agent.sv
//
// Axion AXI agent.  Hosts a sequencer + driver (master), responder (slave),
// and a monitor.  The role is selected by `cfg.is_master` at build time;
// only one of {driver, responder} is actually instantiated.
//-----------------------------------------------------------------------------

class axion_agent extends uvm_agent;
  `uvm_component_utils(axion_agent)

  axion_config      cfg;
  axion_sequencer   sqr;
  axion_driver      drv;
  axion_responder   rsp;
  axion_monitor     mon;
  axion_coverage    cov;

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  virtual function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    if (!uvm_config_db#(axion_config)::get(this, "", "cfg", cfg)) begin
      `uvm_fatal("AXION/AGT/NOCFG", "axion_config missing")
    end
    // Push cfg to children
    uvm_config_db#(axion_config)::set(this, "*", "cfg", cfg);

    mon = axion_monitor::type_id::create("mon", this);
    if (cfg.has_coverage)
      cov = axion_coverage::type_id::create("cov", this);

    if (cfg.is_active == UVM_ACTIVE) begin
      if (cfg.is_master) begin
        sqr = axion_sequencer::type_id::create("sqr", this);
        drv = axion_driver  ::type_id::create("drv", this);
      end else begin
        rsp = axion_responder::type_id::create("rsp", this);
      end
    end
  endfunction

  virtual function void connect_phase(uvm_phase phase);
    super.connect_phase(phase);
    if (cfg.is_active == UVM_ACTIVE && cfg.is_master) begin
      drv.seq_item_port.connect(sqr.seq_item_export);
    end
    if (cfg.has_coverage) begin
      mon.ap.connect(cov.analysis_export);
    end
  endfunction

endclass : axion_agent
