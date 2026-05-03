//-----------------------------------------------------------------------------
// axion_env.sv
//
// Standard environment hosting a master agent, an optional slave agent and
// a scoreboard.  Tests typically subclass this if they need additional VIP
// (e.g. a coherency checker).
//-----------------------------------------------------------------------------

class axion_env extends uvm_env;
  `uvm_component_utils(axion_env)

  axion_config     master_cfg;
  axion_config     slave_cfg;
  axion_agent      master;
  axion_agent      slave;
  axion_scoreboard scb;

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  virtual function void build_phase(uvm_phase phase);
    super.build_phase(phase);

    if (!uvm_config_db#(axion_config)::get(this, "", "master_cfg", master_cfg)) begin
      `uvm_fatal("AXION/ENV/NOCFG", "master_cfg missing")
    end
    void'(uvm_config_db#(axion_config)::get(this, "", "slave_cfg", slave_cfg));

    uvm_config_db#(axion_config)::set(this, "master", "cfg", master_cfg);
    master = axion_agent::type_id::create("master", this);

    if (slave_cfg != null) begin
      uvm_config_db#(axion_config)::set(this, "slave", "cfg", slave_cfg);
      slave = axion_agent::type_id::create("slave", this);
    end

    if (master_cfg.has_scoreboard) begin
      uvm_config_db#(axion_config)::set(this, "scb", "cfg", master_cfg);
      scb = axion_scoreboard::type_id::create("scb", this);
    end
  endfunction

  virtual function void connect_phase(uvm_phase phase);
    super.connect_phase(phase);
    if (scb != null) begin
      master.mon.ap.connect(scb.ap_imp);
    end
  endfunction

endclass : axion_env
