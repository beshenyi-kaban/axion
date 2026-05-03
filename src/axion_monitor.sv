//-----------------------------------------------------------------------------
// axion_monitor.sv
//
// Passive AXI monitor.  Reconstructs full transactions by sampling the five
// channel handshakes through the monitor clocking block, then publishes each
// reconstructed transaction on `ap` for the scoreboard / coverage to consume.
//-----------------------------------------------------------------------------

class axion_monitor extends uvm_monitor;
  `uvm_component_utils(axion_monitor)

  axion_config     cfg;
  virtual axion_if vif;

  uvm_analysis_port #(axion_transaction) ap;

  // Per-ID FIFOs of in-flight requests (write or read).  Indexed by AWID/ARID.
  protected axion_transaction m_aw_inflight [bit [AXION_MAX_ID_BITS-1:0]][$];
  protected axion_transaction m_ar_inflight [bit [AXION_MAX_ID_BITS-1:0]][$];

  // The single in-progress write data burst (AXI4 has only one outstanding
  // W stream — beats are delivered in AW-issue order regardless of ID).
  protected axion_transaction m_w_current = null;
  protected int unsigned      m_w_beat    = 0;

  function new(string name, uvm_component parent);
    super.new(name, parent);
    ap = new("ap", this);
  endfunction

  virtual function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    if (!uvm_config_db#(axion_config)::get(this, "", "cfg", cfg)) begin
      `uvm_fatal("AXION/MON/NOCFG", "axion_config missing")
    end
    vif = cfg.vif;
  endfunction

  virtual task run_phase(uvm_phase phase);
    fork
      sample_aw();
      sample_w();
      sample_b();
      sample_ar();
      sample_r();
    join_none
  endtask

  // -------------------------------------------------------------------
  // AW
  // -------------------------------------------------------------------
  virtual task sample_aw();
    forever begin
      @(vif.mon_cb);
      if (vif.mon_cb.AWVALID && vif.mon_cb.AWREADY) begin
        axion_transaction t = axion_transaction::type_id::create("aw");
        t.dir    = AXI_WRITE;
        t.id     = vif.mon_cb.AWID;
        t.addr   = vif.mon_cb.AWADDR;
        t.axlen  = vif.mon_cb.AWLEN;
        t.axsize = vif.mon_cb.AWSIZE;
        t.burst  = axi_burst_e'(vif.mon_cb.AWBURST);
        t.cfg_data_w = cfg.data_width;
        t.data = new[t.num_beats()];
        t.strb = new[t.num_beats()];
        m_aw_inflight[t.id].push_back(t);
        // The W burst will be associated with the head of the global AW
        // FIFO — but since AXI4 keeps W data ordered with respect to AW
        // issuance, the head of any AW per-ID FIFO matches.
        if (m_w_current == null) begin
          m_w_current = t;
          m_w_beat    = 0;
        end
      end
    end
  endtask

  // -------------------------------------------------------------------
  // W
  // -------------------------------------------------------------------
  virtual task sample_w();
    forever begin
      @(vif.mon_cb);
      if (vif.mon_cb.WVALID && vif.mon_cb.WREADY) begin
        if (m_w_current != null) begin
          m_w_current.data[m_w_beat] = vif.mon_cb.WDATA;
          m_w_current.strb[m_w_beat] = vif.mon_cb.WSTRB;
          m_w_beat++;
          if (vif.mon_cb.WLAST) begin
            // Move on to the next pending AW (any ID).
            m_w_current = null;
            m_w_beat    = 0;
            foreach (m_aw_inflight[i]) begin
              if (m_aw_inflight[i].size() > 1) begin
                m_w_current = m_aw_inflight[i][1];
                break;
              end
            end
          end
        end
      end
    end
  endtask

  // -------------------------------------------------------------------
  // B
  // -------------------------------------------------------------------
  virtual task sample_b();
    forever begin
      @(vif.mon_cb);
      if (vif.mon_cb.BVALID && vif.mon_cb.BREADY) begin
        bit [AXION_MAX_ID_BITS-1:0] bid = vif.mon_cb.BID;
        if (m_aw_inflight.exists(bid) && m_aw_inflight[bid].size() > 0) begin
          axion_transaction t = m_aw_inflight[bid].pop_front();
          t.resp = new[1];
          t.resp[0] = axi_resp_e'(vif.mon_cb.BRESP);
          ap.write(t);
        end
      end
    end
  endtask

  // -------------------------------------------------------------------
  // AR
  // -------------------------------------------------------------------
  virtual task sample_ar();
    forever begin
      @(vif.mon_cb);
      if (vif.mon_cb.ARVALID && vif.mon_cb.ARREADY) begin
        axion_transaction t = axion_transaction::type_id::create("ar");
        t.dir    = AXI_READ;
        t.id     = vif.mon_cb.ARID;
        t.addr   = vif.mon_cb.ARADDR;
        t.axlen  = vif.mon_cb.ARLEN;
        t.axsize = vif.mon_cb.ARSIZE;
        t.burst  = axi_burst_e'(vif.mon_cb.ARBURST);
        t.cfg_data_w = cfg.data_width;
        t.data = new[t.num_beats()];
        t.resp = new[t.num_beats()];
        m_ar_inflight[t.id].push_back(t);
      end
    end
  endtask

  // -------------------------------------------------------------------
  // R
  // -------------------------------------------------------------------
  virtual task sample_r();
    forever begin
      @(vif.mon_cb);
      if (vif.mon_cb.RVALID && vif.mon_cb.RREADY) begin
        bit [AXION_MAX_ID_BITS-1:0] rid = vif.mon_cb.RID;
        if (m_ar_inflight.exists(rid) && m_ar_inflight[rid].size() > 0) begin
          axion_transaction t = m_ar_inflight[rid][0];
          int unsigned i;
          // determine the next beat slot (first unset element of resp[]).
          for (i = 0; i < t.num_beats(); i++) begin
            if (t.resp[i] == 0) break;
          end
          if (i < t.num_beats()) begin
            t.data[i] = vif.mon_cb.RDATA;
            t.resp[i] = axi_resp_e'(vif.mon_cb.RRESP);
          end
          if (vif.mon_cb.RLAST) begin
            void'(m_ar_inflight[rid].pop_front());
            ap.write(t);
          end
        end
      end
    end
  endtask

endclass : axion_monitor
