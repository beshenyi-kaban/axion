//-----------------------------------------------------------------------------
// axion_mem.sv
//
// Sparse byte-addressable reference memory used by the responder and the
// scoreboard. Backed by an associative array of bytes; reads to never-written
// addresses return 8'h00.
//-----------------------------------------------------------------------------

class axion_mem extends uvm_object;
  `uvm_object_utils(axion_mem)

  // Underlying storage: byte address -> byte value.
  protected byte unsigned m_store [bit [63:0]];

  function new(string name = "axion_mem");
    super.new(name);
  endfunction

  // Write a single byte. Subsequent writes to the same address overwrite.
  virtual function void write_byte(bit [63:0] a, byte unsigned v);
    m_store[a] = v;
  endfunction

  // Read a single byte. Defaults to 0 for unwritten locations.
  virtual function byte unsigned read_byte(bit [63:0] a);
    if (m_store.exists(a)) return m_store[a];
    return 8'h00;
  endfunction

  // Apply a beat with strobe gating. `lane_bytes` is the bus width in bytes,
  // `beat_addr` is the address of byte-lane 0 of the beat, `data` and `strb`
  // are the wire-level beat. Only lanes whose strobe is set are committed.
  virtual function void write_beat(
      bit [63:0]                          beat_addr,
      int unsigned                        lane_bytes,
      bit [AXION_MAX_DATA_BITS-1:0]       data,
      bit [AXION_MAX_DATA_BITS/8-1:0]     strb);
    for (int b = 0; b < lane_bytes; b++) begin
      if (strb[b]) begin
        m_store[beat_addr + b] = data[8*b +: 8];
      end
    end
  endfunction

  // Read a beat-sized slab into `data`. The bus-width-aligned base address
  // is implicit (caller passes the byte-lane-0 address).
  virtual function void read_beat(
      bit [63:0]                       base,
      int unsigned                     lane_bytes,
      output bit [AXION_MAX_DATA_BITS-1:0] data);
    data = '0;
    for (int b = 0; b < lane_bytes; b++) begin
      data[8*b +: 8] = read_byte(base + b);
    end
  endfunction

  virtual function int unsigned size();
    return m_store.size();
  endfunction

endclass : axion_mem
