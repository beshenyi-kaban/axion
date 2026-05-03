//-----------------------------------------------------------------------------
// axion_sequencer.sv
//
// Standard UVM sequencer parameterized to axion_transaction.  Reset behaviour
// is delegated to the agent: on falling edge of ARESETn the sequencer is
// stopped via stop_sequences() to flush any in-flight items.
//-----------------------------------------------------------------------------

class axion_sequencer extends uvm_sequencer #(axion_transaction);
  `uvm_component_utils(axion_sequencer)

  axion_config cfg;

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  virtual function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    if (!uvm_config_db#(axion_config)::get(this, "", "cfg", cfg)) begin
      `uvm_fatal("AXION/SEQR/NOCFG", "axion_config not found in DB")
    end
  endfunction

endclass : axion_sequencer
