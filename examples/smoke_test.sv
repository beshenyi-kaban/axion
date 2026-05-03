//-----------------------------------------------------------------------------
// smoke_test.sv
//
// Trivial smoke test: brings up an axion master agent against an internal
// reactive slave, runs a random sequence and a burst sequence back-to-back,
// then exits.  Useful as the first sanity test against a freshly integrated
// VIP.
//-----------------------------------------------------------------------------

`include "uvm_macros.svh"

module tb_smoke;
  import uvm_pkg::*;
  import axion_pkg::*;

  logic ACLK = 0;
  logic ARESETn = 0;
  always #5 ACLK = ~ACLK;

  axion_if #(.ADDR_W(32), .DATA_W(64), .ID_W(4)) axi_if (.ACLK(ACLK), .ARESETn(ARESETn));

  // Loopback: master and slave talk on the same wires.  Real DUTs would sit
  // between two interfaces; for the smoke test the internal reactive slave
  // is enough.
  initial begin
    axion_config m = new("master_cfg");
    axion_config s = new("slave_cfg");
    m.vif = axi_if; m.is_master = 1;
    s.vif = axi_if; s.is_master = 0;
    uvm_config_db#(axion_config)::set(null, "uvm_test_top.env", "master_cfg", m);
    uvm_config_db#(axion_config)::set(null, "uvm_test_top.env", "slave_cfg",  s);

    #20 ARESETn = 1;
    run_test("axion_smoke_test");
  end
endmodule

class axion_smoke_test extends uvm_test;
  `uvm_component_utils(axion_smoke_test)
  axion_env env;

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  virtual function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    env = axion_env::type_id::create("env", this);
  endfunction

  virtual task run_phase(uvm_phase phase);
    axion_random_seq rs = axion_random_seq::type_id::create("rs");
    axion_burst_seq  bs = axion_burst_seq ::type_id::create("bs");

    phase.raise_objection(this);
    rs.start(env.master.sqr);
    bs.start(env.master.sqr);
    #1us;
    phase.drop_objection(this);
  endtask
endclass
