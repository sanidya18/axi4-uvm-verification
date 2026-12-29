//=====================================================================
// axi4_txn.sv
//=====================================================================
class axi4_txn extends uvm_sequence_item;

  rand axi_txn_kind_e kind;
  rand bit [31:0]      addr;
  rand bit [7:0]       len;
  rand axi_burst_e     burst;
  rand bit [2:0]       size;

  rand bit [31:0]      data[];
  rand bit [3:0]       strb[];

  bit [1:0]             resp;

  `uvm_object_utils_begin(axi4_txn)
    `uvm_field_enum(axi_txn_kind_e, kind, UVM_ALL_ON)
    `uvm_field_int(addr, UVM_ALL_ON)
    `uvm_field_int(len, UVM_ALL_ON)
    `uvm_field_enum(axi_burst_e, burst, UVM_ALL_ON)
    `uvm_field_int(size, UVM_ALL_ON)
    `uvm_field_array_int(data, UVM_ALL_ON)
    `uvm_field_array_int(strb, UVM_ALL_ON)
    `uvm_field_int(resp, UVM_ALL_ON & ~UVM_COMPARE)
  `uvm_object_utils_end

  function new(string name = "axi4_txn");
    super.new(name);
  endfunction

  constraint c_size_range  { size inside {3'd0, 3'd1, 3'd2}; }
  constraint c_burst_range { burst inside {AXI_FIXED, AXI_INCR, AXI_WRAP}; }
  constraint c_len_range {
    if (burst == AXI_WRAP) { (len + 1) inside {2, 4, 8, 16}; }
    else                   { len inside {[0:15]}; }
  }
  constraint c_array_size {
    data.size() == len + 1;
    strb.size() == len + 1;
  }

endclass
