//-----------------------------------------------------------------------------
// axion_base_seq.sv
//
// Base sequence: provides convenience helpers for common transaction shapes.
// Concrete sequences (random, burst) extend this.
//-----------------------------------------------------------------------------

class axion_base_seq extends uvm_sequence #(axion_transaction);
  `uvm_object_utils(axion_base_seq)

  axion_config cfg;

  function new(string name = "axion_base_seq");
    super.new(name);
  endfunction

  virtual task pre_body();
    if (!uvm_config_db#(axion_config)::get(null,
                                            get_full_name(),
                                            "cfg", cfg)) begin
      // The sequencer is the canonical owner of cfg.
      axion_sequencer s;
      if ($cast(s, m_sequencer)) cfg = s.cfg;
    end
  endtask

  // Single-beat write
  virtual task wr_single(bit [63:0] a, bit [AXION_MAX_DATA_BITS-1:0] d,
                         bit [AXION_MAX_ID_BITS-1:0] id = 0);
    axion_transaction t = axion_transaction::type_id::create("t");
    t.cfg_data_w = cfg.data_width;
    t.cfg_addr_w = cfg.addr_width;
    t.cfg_id_w   = cfg.id_width;
    start_item(t);
    if (!t.randomize() with {
      dir   == AXI_WRITE;
      addr  == a;
      this.id    == id;
      axlen == 0;
      burst == AXI_BURST_INCR;
      axsize == $clog2(cfg.data_width / 8);
    }) `uvm_error("AXION/SEQ", "rand failed")
    t.data[0] = d;
    finish_item(t);
  endtask

  // Single-beat read
  virtual task rd_single(bit [63:0] a, bit [AXION_MAX_ID_BITS-1:0] id = 0);
    axion_transaction t = axion_transaction::type_id::create("t");
    t.cfg_data_w = cfg.data_width;
    start_item(t);
    if (!t.randomize() with {
      dir   == AXI_READ;
      addr  == a;
      this.id    == id;
      axlen == 0;
      burst == AXI_BURST_INCR;
      axsize == $clog2(cfg.data_width / 8);
    }) `uvm_error("AXION/SEQ", "rand failed")
    finish_item(t);
  endtask

endclass : axion_base_seq
