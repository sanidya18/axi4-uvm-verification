//=====================================================================
// axi4_scoreboard.sv
//=====================================================================
class axi4_scoreboard extends uvm_scoreboard;
  `uvm_component_utils(axi4_scoreboard)

  uvm_analysis_imp #(axi4_txn, axi4_scoreboard) item_collected_export;

  bit [7:0] mem_bytes[0:1023];

  localparam bit [31:0] MEM_BYTES_LOCAL = 32'd1024;
  localparam bit [31:0] REG_MEM_SIZE    = 32'h0000_03F0;
  localparam bit [31:0] REG_STATUS      = 32'h0000_0001;
  localparam bit [31:0] REG_VERSION     = 32'h0000_0100;
  localparam bit [31:0] REG_SLAVE_ID    = 32'hA541_0001;

  int match_count    = 0;
  int mismatch_count = 0;

  function new(string name, uvm_component parent);
    super.new(name, parent);
    item_collected_export = new("item_collected_export", this);
  endfunction

  function automatic bit ref_addr_oor(bit [31:0] a, bit [2:0] size);
    bit [1:0] align_mask;
    align_mask = (2'd1 << size) - 2'd1;
    return (a >= MEM_BYTES_LOCAL) || ((a[1:0] & align_mask) != 2'b00);
  endfunction

  function automatic bit ref_is_readonly(bit [31:0] a);
    return (a >= 32'h3F0) && (a < MEM_BYTES_LOCAL);
  endfunction

  function automatic bit [31:0] ref_readonly_word(bit [31:0] word_addr);
    case (word_addr)
      32'h3F0: return REG_MEM_SIZE;
      32'h3F4: return REG_STATUS;
      32'h3F8: return REG_VERSION;
      32'h3FC: return REG_SLAVE_ID;
      default: return 32'hDEAD_BEEF;
    endcase
  endfunction

  function automatic bit [31:0] ref_narrow_rdata(bit [31:0] full_word, bit [1:0] byte_offset, bit [2:0] size);
    bit [31:0] result;
    result = '0;
    case (size)
      3'b000:  result[byte_offset*8 +: 8]  = full_word[byte_offset*8 +: 8];
      3'b001:  result[byte_offset*8 +: 16] = full_word[byte_offset*8 +: 16];
      default: result = full_word;
    endcase
    return result;
  endfunction

  function automatic bit [31:0] ref_next_addr(bit [31:0] cur_addr, bit [1:0] burst, bit [7:0] len, bit [2:0] size);
    bit [31:0] xfer_bytes, wrap_size, wrap_base, wrap_next;
    xfer_bytes = (32'd1 << size);
    case (burst)
      2'b00: return cur_addr; // FIXED
      2'b10: begin           // WRAP
        wrap_size = (len + 1) * xfer_bytes;
        wrap_base = (cur_addr / wrap_size) * wrap_size;
        wrap_next = cur_addr + xfer_bytes;
        return (wrap_next >= wrap_base + wrap_size) ? wrap_base : wrap_next;
      end
      default: return cur_addr + xfer_bytes; // INCR
    endcase
  endfunction

  function automatic bit [31:0] ref_read_word(bit [31:0] byte_addr);
    bit [31:0] base;
    base = {byte_addr[31:2], 2'b00};
    return {mem_bytes[base+3], mem_bytes[base+2], mem_bytes[base+1], mem_bytes[base]};
  endfunction

  function void write(axi4_txn t);
    if (t.kind == AXI_WRITE)
      handle_write(t);
    else
      handle_read(t);
  endfunction

  function automatic void handle_write(axi4_txn t);
    bit [31:0] addr, base;
    bit        err;
    bit [1:0]  exp_resp;
    int i, b;

    addr = t.addr;
    err  = 1'b0;

    for (i = 0; i <= t.len; i++) begin
      if (ref_addr_oor(addr, t.size)) begin
        err = 1'b1;
      end else if (!ref_is_readonly(addr)) begin
        base = {addr[31:2], 2'b00};
        for (b = 0; b < 4; b++)
          if (t.strb[i][b])
            mem_bytes[base + b] = t.data[i][b*8 +: 8];
      end
      addr = ref_next_addr(addr, t.burst, t.len, t.size);
    end

    exp_resp = err ? 2'b10 : 2'b00;
    if (exp_resp == t.resp) begin
      match_count++;
    end else begin
      mismatch_count++;
      `uvm_error("SB", $sformatf("WRITE resp mismatch @0x%0h: expected %0b, got %0b", t.addr, exp_resp, t.resp))
    end
  endfunction

  function automatic void handle_read(axi4_txn t);
    bit [31:0] addr, exp_data;
    bit [1:0]  exp_resp;
    int i;
    bit beat_mismatch;

    addr = t.addr;
    beat_mismatch = 1'b0;

    for (i = 0; i <= t.len; i++) begin
      if (ref_addr_oor(addr, t.size)) begin
        exp_resp = 2'b10;
        exp_data = t.data[i];
      end else if (ref_is_readonly(addr)) begin
        exp_resp = 2'b00;
        exp_data = ref_narrow_rdata(ref_readonly_word({addr[31:2], 2'b00}), addr[1:0], t.size);
      end else begin
        exp_resp = 2'b00;
        exp_data = ref_narrow_rdata(ref_read_word(addr), addr[1:0], t.size);
      end

      if (i == t.len && exp_resp !== t.resp) begin
        beat_mismatch = 1'b1;
        `uvm_error("SB", $sformatf("READ resp mismatch @0x%0h final beat: expected %0b, got %0b", addr, exp_resp, t.resp))
      end

      if (exp_resp == 2'b00 && exp_data !== t.data[i]) begin
        beat_mismatch = 1'b1;
        `uvm_error("SB", $sformatf("READ data mismatch @0x%0h beat %0d: expected 0x%0h, got 0x%0h", addr, i, exp_data, t.data[i]))
      end

      addr = ref_next_addr(addr, t.burst, t.len, t.size);
    end

    if (beat_mismatch) mismatch_count++;
    else               match_count++;
  endfunction

  function void report_phase(uvm_phase phase);
    `uvm_info("SB", $sformatf("=== SCOREBOARD FINAL: %0d MATCH, %0d MISMATCH ===", match_count, mismatch_count), UVM_NONE)
  endfunction

endclass
