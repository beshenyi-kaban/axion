# Protocol notes

These notes track the parts of the AMBA AXI4 spec (ARM IHI 0022E) that the
axion VIP implements and the simplifications it makes.

## Burst types

AXI defines three burst types:

| Encoding | Name  | Notes                                                      |
|----------|-------|------------------------------------------------------------|
| `2'b00`  | FIXED | Address constant, length 1..16 beats.                      |
| `2'b01`  | INCR  | Address increments by `2**AxSIZE`, length up to 256 beats. |
| `2'b10`  | WRAP  | Length must be 2/4/8/16; address wraps within a region.    |

The transaction class `axion_transaction` enforces these via constraints.

## 4 KB boundary

A burst must not cross a 4 KB region (A3.4.1).  The axion transaction
constraint `c_4k_boundary` ensures:

```
addr[11:0] + (num_beats * beat_bytes) <= 4096
```

Bursts that would exceed this are rejected by `randomize()`.

## ID ordering

* Different IDs may interleave responses freely.
* Same ID: responses arrive in request order (A5.3.1).

The monitor and scoreboard use one FIFO per ID to model this rule.  The
driver uses one semaphore per ID to bound per-ID outstandings.

## Strobes

Write strobes (`WSTRB`) qualify which byte lanes of `WDATA` are valid.  The
reference memory only commits a byte if its strobe is set; the scoreboard
only compares bytes whose strobe was set on the corresponding write.

## Out-of-order responses

The reactive responder generates in-order responses by default.  To exercise
out-of-order paths, use the `axion_seq_random_traffic` sequence with multiple
distinct AWIDs / ARIDs and a non-zero `max_resp_delay`.
