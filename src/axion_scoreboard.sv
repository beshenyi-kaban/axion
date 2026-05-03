//-----------------------------------------------------------------------------
// axion_scoreboard.sv
//
// AXI scoreboard.  Maintains a reference memory and, for every observed
// transaction, checks:
//
//   * for writes: that the response is OKAY (or one of the configured
//     legal responses) and updates the reference memory using the strobed
//     beats;
//   * for reads:  that the data observed on the R channel matches the data
//     in the reference memory at the address derived from beat_addr().
//
// Mismatches are reported with `uvm_error`.
//-----------------------------------------------------------------------------

class axion_scoreboard extends uvm_component;
  `uvm_component_utils(axion_scoreboard)

  axion_config cfg;
  axion_mem    ref_mem;

  uvm_analysis_imp #(axion_transaction, axion_scoreboard) ap_imp;

  int unsigned m_writes;
  int unsigned m_reads;
  int unsigned m_errors;

  function new(string name, uvm_component parent);
    super.new(name, parent);
    ap_imp = new("ap_imp", this);
  endfunction

  virtual function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    if (!uvm_config_db#(axion_config)::get(this, "", "cfg", cfg)) begin
      `uvm_fatal("AXION/SCB/NOCFG", "axion_config missing")
    end
    ref_mem = axion_mem::type_id::create("ref_mem");
  endfunction

  virtual function void write(axion_transaction t);
    if (t.dir == AXI_WRITE) check_write(t);
    else                    check_read(t);
  endfunction

  virtual function void check_write(axion_transaction t);
    int unsigned bb = cfg.bytes_per_beat();
    m_writes++;
    if (t.resp.size() < 1 || t.resp[0] != AXI_OKAY) begin
      `uvm_error("AXION/SCB/WRESP",
                 $sformatf("write id=%0h addr=%0h non-OKAY resp", t.id, t.addr))
      m_errors++;
    end
    for (int i = 0; i < t.num_beats(); i++) begin
      bit [63:0] base = t.beat_addr(i) & ~(bb - 1);
      ref_mem.write_beat(base, bb, t.data[i], t.strb[i]);
    end
  endfunction

  virtual function void check_read(axion_transaction t);
    int unsigned bb = cfg.bytes_per_beat();
    m_reads++;
    for (int i = 0; i < t.num_beats(); i++) begin
      bit [63:0] base = t.beat_addr(i) & ~(bb - 1);
      bit [AXION_MAX_DATA_BITS-1:0] expect_d;
      ref_mem.read_beat(base, bb, expect_d);
      // Only the active byte lanes for this beat matter.
      bit [AXION_MAX_DATA_BITS/8-1:0] mask = t.default_strobe(i);
      for (int b = 0; b < bb; b++) begin
        if (mask[b]) begin
          if (expect_d[8*b +: 8] != t.data[i][8*b +: 8]) begin
            `uvm_error("AXION/SCB/RDATA",
              $sformatf("read mismatch id=%0h addr=%0h beat=%0d byte=%0d exp=%0h got=%0h",
                        t.id, t.addr, i, b,
                        expect_d[8*b +: 8], t.data[i][8*b +: 8]))
            m_errors++;
          end
        end
      end
    end
  endfunction

  virtual function void report_phase(uvm_phase phase);
    `uvm_info("AXION/SCB",
      $sformatf("writes=%0d reads=%0d errors=%0d", m_writes, m_reads, m_errors),
      UVM_LOW)
  endfunction

endclass : axion_scoreboard
