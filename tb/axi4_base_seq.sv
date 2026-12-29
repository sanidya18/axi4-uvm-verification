//=====================================================================
// axi4_base_seq.sv
//=====================================================================
class axi4_base_seq extends uvm_sequence #(axi4_txn);
  `uvm_object_utils(axi4_base_seq)

  function new(string name = "axi4_base_seq");
    super.new(name);
  endfunction

  task automatic do_write(bit [31:0] addr, bit [7:0] len, axi_burst_e burst,
                           bit [2:0] size, bit [31:0] data_q[], bit [3:0] strb_q[],
                           output bit [1:0] resp);
    axi4_txn t;
    t = axi4_txn::type_id::create("t");
    start_item(t);
    t.kind  = AXI_WRITE;
    t.addr  = addr;
    t.len   = len;
    t.burst = burst;
    t.size  = size;
    t.data  = data_q;
    t.strb  = strb_q;
    finish_item(t);
    resp = t.resp;
  endtask

  task automatic do_read(bit [31:0] addr, bit [7:0] len, axi_burst_e burst, bit [2:0] size,
                          output bit [31:0] data_q[], output bit [1:0] resp);
    axi4_txn t;
    t = axi4_txn::type_id::create("t");
    start_item(t);
    t.kind  = AXI_READ;
    t.addr  = addr;
    t.len   = len;
    t.burst = burst;
    t.size  = size;
    finish_item(t);
    data_q = t.data;
    resp   = t.resp;
  endtask

  task body();
    // overridden by subclasses
  endtask
endclass
