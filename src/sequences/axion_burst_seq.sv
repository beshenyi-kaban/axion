//-----------------------------------------------------------------------------
// axion_burst_seq.sv
//
// Stress sequence focused on long INCR bursts and WRAP bursts.  Useful as a
// regression for cache-line-fill style traffic.
//-----------------------------------------------------------------------------

class axion_burst_seq extends axion_base_seq;
  `uvm_object_utils(axion_burst_seq)

  rand int unsigned reps = 32;
  rand bit          do_wrap = 1'b1;

  function new(string name = "axion_burst_seq");
    super.new(name);
  endfunction

  virtual task body();
    for (int i = 0; i < reps; i++) begin
      axion_transaction t = axion_transaction::type_id::create("t");
      t.cfg_data_w = cfg.data_width;
      t.cfg_axi3   = cfg.axi3_legacy;
      start_item(t);
      if (!t.randomize() with {
        addr inside {[cfg.mem_base : cfg.mem_base + cfg.mem_size - 1]};
        burst inside {AXI_BURST_INCR, AXI_BURST_WRAP};
        // Force a cache-line-ish length: 4 or 8 beats.
        axlen inside {3, 7};
        axsize == $clog2(cfg.data_width / 8);
      }) `uvm_error("AXION/SEQ", "rand failed")
      finish_item(t);
    end
  endtask

endclass : axion_burst_seq
