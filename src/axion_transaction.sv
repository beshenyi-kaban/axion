//-----------------------------------------------------------------------------
// axion_transaction.sv
//
// AXI4 transaction. Represents either a write (address + data beats + resp)
// or a read (address + N data beats + resp).  The class uses dynamic arrays
// for `data`, `strb` and `resp` so a single object covers any burst length.
//
// Constraints enforce 4 KB boundary, legal AxLEN/AxSIZE combinations and
// burst-type rules (WRAP must be a power-of-two number of beats; FIXED is
// length-1..16).
//-----------------------------------------------------------------------------

class axion_transaction extends uvm_sequence_item;

  // ---- request --------------------------------------------------------
  rand axi_dir_e             dir;
  rand bit [AXION_MAX_ID_BITS-1:0]   id;
  rand bit [AXION_MAX_ADDR_BITS-1:0] addr;
  rand bit [7:0]             axlen;     // encoded: actual_beats = axlen + 1
  rand bit [2:0]             axsize;    // log2(bytes/beat)
  rand axi_burst_e           burst;
  rand bit [3:0]             cache;
  rand bit [2:0]             prot;
  rand bit [3:0]             qos;

  // ---- payload --------------------------------------------------------
  rand bit [AXION_MAX_DATA_BITS-1:0]   data [];
  rand bit [AXION_MAX_DATA_BITS/8-1:0] strb [];

  // ---- response -------------------------------------------------------
  // For reads, there is one response per beat (RRESP).  For writes, only
  // one response total (BRESP).  We store BRESP at index 0 for writes.
  axi_resp_e resp [];

  // Effective widths from the agent config. Set by the sequencer / driver
  // before randomization so the constraints adapt to the agent geometry.
  int unsigned cfg_addr_w = 32;
  int unsigned cfg_data_w = 64;
  int unsigned cfg_id_w   = 4;
  bit          cfg_axi3   = 1'b0;

  `uvm_object_utils_begin(axion_transaction)
    `uvm_field_enum (axi_dir_e,  dir,   UVM_DEFAULT)
    `uvm_field_int  (id,    UVM_DEFAULT)
    `uvm_field_int  (addr,  UVM_DEFAULT)
    `uvm_field_int  (axlen, UVM_DEFAULT)
    `uvm_field_int  (axsize,UVM_DEFAULT)
    `uvm_field_enum (axi_burst_e, burst, UVM_DEFAULT)
    `uvm_field_array_int(data, UVM_DEFAULT)
    `uvm_field_array_int(strb, UVM_DEFAULT)
  `uvm_object_utils_end

  function new(string name = "axion_transaction");
    super.new(name);
  endfunction

  // Bytes per beat from axsize.
  function int unsigned beat_bytes();
    return (1 << axsize);
  endfunction

  // Number of data beats in the burst.
  function int unsigned num_beats();
    return axlen + 1;
  endfunction

  // Total bytes transferred in the burst (excluding strobe gating).
  function int unsigned total_bytes();
    return num_beats() * beat_bytes();
  endfunction

  // -----------------------------------------------------------------
  // Constraints
  // -----------------------------------------------------------------

  // axsize must not exceed the bus width
  constraint c_size_legal {
    (1 << axsize) <= (cfg_data_w / 8);
  }

  // FIXED bursts: 1..16 beats. WRAP: power-of-two beats, 2/4/8/16. INCR
  // can go up to 256 in AXI4 or 16 in AXI3.
  constraint c_len_burst {
    if (burst == AXI_BURST_FIXED) {
      axlen inside {[0:15]};
    }
    if (burst == AXI_BURST_WRAP) {
      axlen inside {1, 3, 7, 15};
    }
    if (burst == AXI_BURST_INCR) {
      if (cfg_axi3) axlen inside {[0:15]};
      else          axlen inside {[0:255]};
    }
  }

  // 4 KB boundary: an INCR burst must not cross a 4 KB region.
  constraint c_4k_boundary {
    if (burst == AXI_BURST_INCR) {
      // last byte of burst must be in the same 4 KB page as the first byte
      (addr[11:0] + (num_beats() * beat_bytes())) <= AXION_BOUNDARY;
    }
  }

  // For WRAP bursts the start address must be aligned to the transfer size.
  constraint c_wrap_align {
    if (burst == AXI_BURST_WRAP) {
      (addr % (1 << axsize)) == 0;
    }
  }

  // -----------------------------------------------------------------
  // post_randomize: size the dynamic arrays.
  // -----------------------------------------------------------------
  function void post_randomize();
    int unsigned n = num_beats();
    data = new[n];
    strb = new[n];
    if (dir == AXI_READ)  resp = new[n];
    else                  resp = new[1];
    foreach (data[i]) begin
      data[i] = {$urandom, $urandom, $urandom, $urandom};
      // default strobe = all bytes valid
      strb[i] = '1;
    end
  endfunction

  // -----------------------------------------------------------------
  // Address of beat `i` for the current burst type.  For INCR, addresses
  // increment by beat_bytes(); for FIXED they stay constant; for WRAP the
  // address wraps inside a (num_beats * beat_bytes)-aligned region.
  // -----------------------------------------------------------------
  function bit [AXION_MAX_ADDR_BITS-1:0] beat_addr(int unsigned i);
    bit [AXION_MAX_ADDR_BITS-1:0] a;
    int unsigned wrap_boundary;
    case (burst)
      AXI_BURST_FIXED: a = addr;
      AXI_BURST_INCR : a = addr + i * beat_bytes();
      AXI_BURST_WRAP : begin
        wrap_boundary = num_beats() * beat_bytes();
        a = (addr & ~(wrap_boundary - 1)) +
            ((addr + i * beat_bytes()) & (wrap_boundary - 1));
      end
      default: a = addr;
    endcase
    return a;
  endfunction

  // Compute the byte-lane mask for a given beat.  For an aligned transfer
  // this is the active byte lanes of the beat; for narrow / unaligned
  // transfers the strobes only cover the relevant lanes.
  function bit [AXION_MAX_DATA_BITS/8-1:0] default_strobe(int unsigned i);
    bit [AXION_MAX_DATA_BITS/8-1:0] m;
    int unsigned lo, hi, bb;
    bit [AXION_MAX_ADDR_BITS-1:0] a = beat_addr(i);
    bb = beat_bytes();
    lo = a % (cfg_data_w / 8);
    hi = lo + bb;
    m  = '0;
    for (int b = lo; b < hi; b++) m[b] = 1'b1;
    return m;
  endfunction

  // Convenience for printing
  function string convert2string();
    return $sformatf("%s id=%0h addr=%0h len=%0d size=%0d burst=%s",
                     dir.name(), id, addr, axlen, axsize, burst.name());
  endfunction

endclass : axion_transaction
