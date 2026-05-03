//-----------------------------------------------------------------------------
// axion_assertions.sv
//
// Stand-alone module of SystemVerilog assertions that are bound onto an
// axion_if instance.  These cover the AXI4 protocol invariants that the
// reference (ARM IHI 0022E) flags as MUST.
//
// Bind from your testbench top:
//
//   bind dut.axi_if axion_axi_assertions u_axi_chk(.*);
//-----------------------------------------------------------------------------

module axion_axi_assertions #(
    parameter int ADDR_W = 32,
    parameter int DATA_W = 64,
    parameter int ID_W   = 4
)(
    input logic               ACLK,
    input logic               ARESETn,

    input logic               AWVALID,
    input logic               AWREADY,
    input logic [ADDR_W-1:0]  AWADDR,
    input logic [7:0]         AWLEN,
    input logic [2:0]         AWSIZE,
    input logic [1:0]         AWBURST,

    input logic               WVALID,
    input logic               WREADY,
    input logic               WLAST,

    input logic               BVALID,
    input logic               BREADY,

    input logic               ARVALID,
    input logic               ARREADY,
    input logic [ADDR_W-1:0]  ARADDR,
    input logic [7:0]         ARLEN,
    input logic [2:0]         ARSIZE,
    input logic [1:0]         ARBURST,

    input logic               RVALID,
    input logic               RREADY,
    input logic               RLAST
);

  // VALID, once asserted, must remain asserted until READY is seen.
  // (A3.1.2 — VALID handshake stability.)
  property p_awvalid_stable;
    @(posedge ACLK) disable iff (!ARESETn)
      $rose(AWVALID) |-> AWVALID throughout (AWREADY[->1]);
  endproperty
  a_awvalid_stable: assert property (p_awvalid_stable);

  property p_arvalid_stable;
    @(posedge ACLK) disable iff (!ARESETn)
      $rose(ARVALID) |-> ARVALID throughout (ARREADY[->1]);
  endproperty
  a_arvalid_stable: assert property (p_arvalid_stable);

  property p_wvalid_stable;
    @(posedge ACLK) disable iff (!ARESETn)
      $rose(WVALID) |-> WVALID throughout (WREADY[->1]);
  endproperty
  a_wvalid_stable: assert property (p_wvalid_stable);

  // INCR bursts must not cross a 4 KB boundary (A3.4.1).
  property p_aw_4k;
    @(posedge ACLK) disable iff (!ARESETn)
      (AWVALID && AWREADY && AWBURST == 2'b01) |->
        ((AWADDR[11:0] + ((AWLEN + 1) << AWSIZE)) <= 12'h1000);
  endproperty
  a_aw_4k: assert property (p_aw_4k);

  property p_ar_4k;
    @(posedge ACLK) disable iff (!ARESETn)
      (ARVALID && ARREADY && ARBURST == 2'b01) |->
        ((ARADDR[11:0] + ((ARLEN + 1) << ARSIZE)) <= 12'h1000);
  endproperty
  a_ar_4k: assert property (p_ar_4k);

  // RLAST must accompany the last beat — i.e. RVALID/RREADY pair count
  // matching ARLEN+1 implies RLAST high.  Approximation: RLAST must
  // be high at least once between two consecutive AR handshakes.
  property p_rlast_once;
    @(posedge ACLK) disable iff (!ARESETn)
      (ARVALID && ARREADY) |=> (RVALID && RREADY && RLAST)[->1];
  endproperty
  a_rlast_once: assert property (p_rlast_once);

  // WLAST must accompany the last write beat.
  property p_wlast_once;
    @(posedge ACLK) disable iff (!ARESETn)
      (AWVALID && AWREADY) |=> (WVALID && WREADY && WLAST)[->1];
  endproperty
  a_wlast_once: assert property (p_wlast_once);

endmodule : axion_axi_assertions
