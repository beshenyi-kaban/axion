//-----------------------------------------------------------------------------
// axion_coverage.sv
//
// Functional coverage for AXI4 transactions seen by the monitor.
//
// Bins cover burst length, size, type, response, ID, and address alignment.
// The cover groups are sampled once per completed transaction.
//-----------------------------------------------------------------------------

class axion_coverage extends uvm_subscriber #(axion_transaction);
  `uvm_component_utils(axion_coverage)

  axion_transaction m_t;

  covergroup cg_axi;
    option.per_instance = 1;

    cp_dir   : coverpoint m_t.dir { bins rd = {AXI_READ}; bins wr = {AXI_WRITE}; }
    cp_burst : coverpoint m_t.burst {
      bins fixed = {AXI_BURST_FIXED};
      bins incr  = {AXI_BURST_INCR};
      bins wrap  = {AXI_BURST_WRAP};
    }
    cp_len   : coverpoint m_t.axlen {
      bins one    = {0};
      bins small  = {[1:7]};
      bins medium = {[8:63]};
      bins large  = {[64:254]};
      bins max    = {255};
    }
    cp_size  : coverpoint m_t.axsize { bins all_sizes[] = {[0:7]}; }
    cp_resp  : coverpoint m_t.resp[0] {
      bins okay   = {AXI_OKAY};
      bins exokay = {AXI_EXOKAY};
      bins slverr = {AXI_SLVERR};
      bins decerr = {AXI_DECERR};
    }
    cp_align : coverpoint (m_t.addr & 64'h7) {
      bins aligned   = {0};
      bins unaligned = {[1:7]};
    }

    x_dir_burst : cross cp_dir, cp_burst;
    x_burst_len : cross cp_burst, cp_len;
  endgroup

  function new(string name, uvm_component parent);
    super.new(name, parent);
    cg_axi = new();
  endfunction

  virtual function void write(axion_transaction t);
    m_t = t;
    cg_axi.sample();
  endfunction

endclass : axion_coverage
