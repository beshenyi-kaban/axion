//-----------------------------------------------------------------------------
// axion_if.sv
//
// AXI4 interface with master / slave / monitor clocking blocks.
//
// Widths are parameterizable but the static maximums in axion_pkg apply for
// the transaction class.  The interface keeps the wire-level signals; the
// modports below define the legal driving direction for each role.
//
// Note on resets: AXI uses an active-low synchronous reset (ARESETn).  The
// driver and responder both observe ARESETn rising-edge to begin driving.
//-----------------------------------------------------------------------------

interface axion_if #(
    parameter int ADDR_W = 32,
    parameter int DATA_W = 64,
    parameter int ID_W   = 4,
    parameter int USER_W = 1
) (
    input logic ACLK,
    input logic ARESETn
);

  // Write address channel
  logic [ID_W-1:0]    AWID;
  logic [ADDR_W-1:0]  AWADDR;
  logic [7:0]         AWLEN;
  logic [2:0]         AWSIZE;
  logic [1:0]         AWBURST;
  logic               AWLOCK;
  logic [3:0]         AWCACHE;
  logic [2:0]         AWPROT;
  logic [3:0]         AWQOS;
  logic [USER_W-1:0]  AWUSER;
  logic               AWVALID;
  logic               AWREADY;

  // Write data channel
  logic [DATA_W-1:0]    WDATA;
  logic [DATA_W/8-1:0]  WSTRB;
  logic                 WLAST;
  logic [USER_W-1:0]    WUSER;
  logic                 WVALID;
  logic                 WREADY;

  // Write response channel
  logic [ID_W-1:0]   BID;
  logic [1:0]        BRESP;
  logic [USER_W-1:0] BUSER;
  logic              BVALID;
  logic              BREADY;

  // Read address channel
  logic [ID_W-1:0]   ARID;
  logic [ADDR_W-1:0] ARADDR;
  logic [7:0]        ARLEN;
  logic [2:0]        ARSIZE;
  logic [1:0]        ARBURST;
  logic              ARLOCK;
  logic [3:0]        ARCACHE;
  logic [2:0]        ARPROT;
  logic [3:0]        ARQOS;
  logic [USER_W-1:0] ARUSER;
  logic              ARVALID;
  logic              ARREADY;

  // Read data channel
  logic [ID_W-1:0]   RID;
  logic [DATA_W-1:0] RDATA;
  logic [1:0]        RRESP;
  logic              RLAST;
  logic [USER_W-1:0] RUSER;
  logic              RVALID;
  logic              RREADY;

  // ---------------------------------------------------------------------------
  // Clocking blocks. All sampling is on the *posedge* of ACLK with a 1step
  // input skew so that monitors capture the value the DUT just drove.
  // ---------------------------------------------------------------------------

  clocking master_cb @(posedge ACLK);
    default input #1step output #1ns;
    output AWID, AWADDR, AWLEN, AWSIZE, AWBURST, AWLOCK, AWCACHE,
           AWPROT, AWQOS, AWUSER, AWVALID;
    input  AWREADY;
    output WDATA, WSTRB, WLAST, WUSER, WVALID;
    input  WREADY;
    input  BID, BRESP, BUSER, BVALID;
    output BREADY;
    output ARID, ARADDR, ARLEN, ARSIZE, ARBURST, ARLOCK, ARCACHE,
           ARPROT, ARQOS, ARUSER, ARVALID;
    input  ARREADY;
    input  RID, RDATA, RRESP, RLAST, RUSER, RVALID;
    output RREADY;
  endclocking

  clocking slave_cb @(posedge ACLK);
    default input #1step output #1ns;
    input  AWID, AWADDR, AWLEN, AWSIZE, AWBURST, AWLOCK, AWCACHE,
           AWPROT, AWQOS, AWUSER, AWVALID;
    output AWREADY;
    input  WDATA, WSTRB, WLAST, WUSER, WVALID;
    output WREADY;
    output BID, BRESP, BUSER, BVALID;
    input  BREADY;
    input  ARID, ARADDR, ARLEN, ARSIZE, ARBURST, ARLOCK, ARCACHE,
           ARPROT, ARQOS, ARUSER, ARVALID;
    output ARREADY;
    output RID, RDATA, RRESP, RLAST, RUSER, RVALID;
    input  RREADY;
  endclocking

  clocking mon_cb @(posedge ACLK);
    default input #1step;
    input AWID, AWADDR, AWLEN, AWSIZE, AWBURST, AWVALID, AWREADY;
    input WDATA, WSTRB, WLAST, WVALID, WREADY;
    input BID, BRESP, BVALID, BREADY;
    input ARID, ARADDR, ARLEN, ARSIZE, ARBURST, ARVALID, ARREADY;
    input RID, RDATA, RRESP, RLAST, RVALID, RREADY;
  endclocking

  modport master  (clocking master_cb, input ACLK, ARESETn);
  modport slave   (clocking slave_cb,  input ACLK, ARESETn);
  modport monitor (clocking mon_cb,    input ACLK, ARESETn);

endinterface : axion_if
