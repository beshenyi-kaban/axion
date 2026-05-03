//-----------------------------------------------------------------------------
// axion_random_seq.sv
//
// Drives a configurable number of randomly-generated transactions, mixing
// reads and writes across the agent's address window.
//-----------------------------------------------------------------------------

class axion_random_seq extends axion_base_seq;
  `uvm_object_utils(axion_random_seq)

  rand int unsigned num_xacts = 64;
  rand bit          mix_rw    = 1'b1;

  constraint c_n { num_xacts inside {[1:1024]}; }

  function new(string name = "axion_random_seq");
    super.new(name);
  endfunction

  virtual task body();
    for (int i = 0; i < num_xacts; i++) begin
      axion_transaction t = axion_transaction::type_id::create("t");
      t.cfg_data_w = cfg.data_width;
      t.cfg_addr_w = cfg.addr_width;
      t.cfg_id_w   = cfg.id_width;
      t.cfg_axi3   = cfg.axi3_legacy;
      start_item(t);
      if (!t.randomize() with {
        addr inside {[cfg.mem_base : cfg.mem_base + cfg.mem_size - 1]};
        if (!mix_rw) dir == AXI_WRITE;
      }) `uvm_error("AXION/SEQ", "rand failed")
      finish_item(t);
    end
  endtask

endclass : axion_random_seq
