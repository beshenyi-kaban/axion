//-----------------------------------------------------------------------------
// axion_driver.sv
//
// AXI4 master driver.  Pulls axion_transaction items from the sequencer and
// drives them onto the bus through the master clocking block of axion_if.
//
// The driver can sustain `max_outstanding` in-flight transactions per ID;
// it forks an address-channel thread, a write-data thread (for writes) and a
// response-collector thread for each accepted item.
//-----------------------------------------------------------------------------

class axion_driver extends uvm_driver #(axion_transaction);
  `uvm_component_utils(axion_driver)

  axion_config       cfg;
  virtual axion_if   vif;

  // Per-ID outstanding tracker (write + read share the table; AXI separates
  // the namespaces but the agent uses one ID space externally).
  axion_id_table #(axion_transaction) id_tab;

  // Mailboxes used to hand the response collector the expected item.
  protected mailbox #(axion_transaction) m_wr_pending [bit [AXION_MAX_ID_BITS-1:0]];
  protected mailbox #(axion_transaction) m_rd_pending [bit [AXION_MAX_ID_BITS-1:0]];

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  virtual function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    if (!uvm_config_db#(axion_config)::get(this, "", "cfg", cfg)) begin
      `uvm_fatal("AXION/DRV/NOCFG", "axion_config missing")
    end
    vif    = cfg.vif;
    id_tab = axion_id_table#(axion_transaction)::type_id::create("id_tab");
    id_tab.set_max_outstanding(cfg.max_outstanding);
  endfunction

  // ---------------------------------------------------------------------
  // Reset: drive every master-driven signal to its idle level.
  // ---------------------------------------------------------------------
  virtual task reset_signals();
    vif.master_cb.AWVALID <= 1'b0;
    vif.master_cb.WVALID  <= 1'b0;
    vif.master_cb.WLAST   <= 1'b0;
    vif.master_cb.BREADY  <= 1'b0;
    vif.master_cb.ARVALID <= 1'b0;
    vif.master_cb.RREADY  <= 1'b0;
  endtask

  virtual task run_phase(uvm_phase phase);
    forever begin
      // Wait out reset
      @(posedge vif.ARESETn);
      reset_signals();

      // Spawn the response collectors.  These run continuously until the
      // next reset.
      fork
        collect_b_responses();
        collect_r_responses();
      join_none

      // Pull and drive items.
      forever begin
        axion_transaction t;
        seq_item_port.get_next_item(t);

        // Block if too many outstandings for this ID.
        id_tab.acquire(t.id);

        if (t.dir == AXI_WRITE) drive_write(t);
        else                    drive_read(t);

        seq_item_port.item_done();
      end
    end
  endtask

  // ---------------------------------------------------------------------
  // Write transaction: drive AW and W in parallel, accept BVALID later.
  // ---------------------------------------------------------------------
  virtual task drive_write(axion_transaction t);
    if (!m_wr_pending.exists(t.id)) m_wr_pending[t.id] = new();
    m_wr_pending[t.id].put(t);

    fork
      drive_aw(t);
      drive_w(t);
    join
  endtask

  virtual task drive_aw(axion_transaction t);
    @(vif.master_cb);
    vif.master_cb.AWID    <= t.id;
    vif.master_cb.AWADDR  <= t.addr;
    vif.master_cb.AWLEN   <= t.axlen;
    vif.master_cb.AWSIZE  <= t.axsize;
    vif.master_cb.AWBURST <= t.burst;
    vif.master_cb.AWLOCK  <= 1'b0;
    vif.master_cb.AWCACHE <= t.cache;
    vif.master_cb.AWPROT  <= t.prot;
    vif.master_cb.AWQOS   <= t.qos;
    vif.master_cb.AWVALID <= 1'b1;

    // Wait for AWREADY handshake
    do @(vif.master_cb); while (!vif.master_cb.AWREADY);
    vif.master_cb.AWVALID <= 1'b0;
  endtask

  virtual task drive_w(axion_transaction t);
    int unsigned nbeats = t.num_beats();
    for (int i = 0; i < nbeats; i++) begin
      @(vif.master_cb);
      vif.master_cb.WDATA  <= t.data[i];
      vif.master_cb.WSTRB  <= t.strb[i];
      // WLAST asserted on the final beat.  axlen is the encoded count
      // (beats - 1) so the final beat index equals axlen.
      vif.master_cb.WLAST  <= (i == t.axlen);
      vif.master_cb.WVALID <= 1'b1;
      do @(vif.master_cb); while (!vif.master_cb.WREADY);
    end
    vif.master_cb.WVALID <= 1'b0;
    vif.master_cb.WLAST  <= 1'b0;
  endtask

  // ---------------------------------------------------------------------
  // Read transaction: drive AR; the collector handles R beats.
  // ---------------------------------------------------------------------
  virtual task drive_read(axion_transaction t);
    if (!m_rd_pending.exists(t.id)) m_rd_pending[t.id] = new();
    m_rd_pending[t.id].put(t);

    @(vif.master_cb);
    vif.master_cb.ARID    <= t.id;
    vif.master_cb.ARADDR  <= t.addr;
    vif.master_cb.ARLEN   <= t.axlen;
    vif.master_cb.ARSIZE  <= t.axsize;
    vif.master_cb.ARBURST <= t.burst;
    vif.master_cb.ARLOCK  <= 1'b0;
    vif.master_cb.ARCACHE <= t.cache;
    vif.master_cb.ARPROT  <= t.prot;
    vif.master_cb.ARQOS   <= t.qos;
    vif.master_cb.ARVALID <= 1'b1;

    do @(vif.master_cb); while (!vif.master_cb.ARREADY);
    vif.master_cb.ARVALID <= 1'b0;
  endtask

  // ---------------------------------------------------------------------
  // B response collector
  // ---------------------------------------------------------------------
  virtual task collect_b_responses();
    vif.master_cb.BREADY <= 1'b1;
    forever begin
      @(vif.master_cb);
      if (vif.master_cb.BVALID) begin
        bit [AXION_MAX_ID_BITS-1:0] rid = vif.master_cb.BID;
        axion_transaction t;
        if (m_wr_pending.exists(rid) && m_wr_pending[rid].try_get(t)) begin
          t.resp = new[1];
          t.resp[0] = axi_resp_e'(vif.master_cb.BRESP);
          id_tab.release_slot(rid);
        end
      end
    end
  endtask

  // ---------------------------------------------------------------------
  // R response collector. Captures one beat per cycle when RVALID; on RLAST
  // the transaction is considered complete.
  // ---------------------------------------------------------------------
  virtual task collect_r_responses();
    vif.master_cb.RREADY <= 1'b1;
    forever begin
      @(vif.master_cb);
      if (vif.master_cb.RVALID) begin
        bit [AXION_MAX_ID_BITS-1:0] rid = vif.master_cb.RID;
        axion_transaction t;
        if (m_rd_pending.exists(rid) && m_rd_pending[rid].try_peek(t)) begin
          int unsigned n = t.resp.size();
          // grow the captured beat array if needed
          if (n == 0) begin
            t.data = new[t.num_beats()];
            t.resp = new[t.num_beats()];
          end
          // append data and resp
          for (int i = 0; i < t.num_beats(); i++) begin
            if (t.resp[i] === 'x || t.resp[i] == 0) begin
              t.data[i] = vif.master_cb.RDATA;
              t.resp[i] = axi_resp_e'(vif.master_cb.RRESP);
              break;
            end
          end
          if (vif.master_cb.RLAST) begin
            void'(m_rd_pending[rid].try_get(t));
            id_tab.release_slot(rid);
          end
        end
      end
    end
  endtask

endclass : axion_driver
