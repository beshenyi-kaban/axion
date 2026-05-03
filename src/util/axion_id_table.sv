//-----------------------------------------------------------------------------
// axion_id_table.sv
//
// Per-ID outstanding tracker.  AXI4 mandates that responses with the same ID
// arrive in request order, but responses with different IDs may interleave
// freely.  The scoreboard uses one queue per ID; the driver uses one
// semaphore per ID to limit per-ID outstandings.
//-----------------------------------------------------------------------------

class axion_id_table #(type T = axion_transaction) extends uvm_object;

  // Per-ID FIFO of pending transactions.
  protected T m_q [bit [AXION_MAX_ID_BITS-1:0]][$];

  // Per-ID semaphores enforcing max_outstanding.
  protected semaphore m_sem [bit [AXION_MAX_ID_BITS-1:0]];

  protected int unsigned m_max_outstanding = 16;

  function new(string name = "axion_id_table");
    super.new(name);
  endfunction

  function void set_max_outstanding(int unsigned n);
    m_max_outstanding = n;
  endfunction

  // Acquire a slot for `id`. Blocks if `max_outstanding` slots are already
  // in flight for that ID. Lazily creates the per-ID semaphore.
  task acquire(bit [AXION_MAX_ID_BITS-1:0] id);
    if (!m_sem.exists(id)) begin
      m_sem[id] = new(m_max_outstanding);
    end
    m_sem[id].get(1);
  endtask

  // Release a slot, called when a response is received.
  function void release_slot(bit [AXION_MAX_ID_BITS-1:0] id);
    if (m_sem.exists(id)) m_sem[id].put(1);
  endfunction

  // Push a pending transaction to the per-ID queue.
  function void push(bit [AXION_MAX_ID_BITS-1:0] id, T t);
    m_q[id].push_back(t);
  endfunction

  // Pop the head pending transaction for `id`. Returns null if none.
  function T pop(bit [AXION_MAX_ID_BITS-1:0] id);
    T t;
    if (!m_q.exists(id) || m_q[id].size() == 0) return null;
    t = m_q[id].pop_front();
    return t;
  endfunction

  function int unsigned pending(bit [AXION_MAX_ID_BITS-1:0] id);
    if (!m_q.exists(id)) return 0;
    return m_q[id].size();
  endfunction

  function int unsigned total_pending();
    int unsigned n = 0;
    foreach (m_q[i]) n += m_q[i].size();
    return n;
  endfunction

endclass : axion_id_table
