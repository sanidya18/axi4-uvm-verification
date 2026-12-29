//=====================================================================
// axi4_basic_seq.sv (Test 1)
//=====================================================================
class axi4_basic_seq extends axi4_base_seq;
  `uvm_object_utils(axi4_basic_seq)

  function new(string name = "axi4_basic_seq");
    super.new(name);
  endfunction

  task body();
    bit [31:0] wd[1];
    bit [3:0]  ws[1];
    bit [31:0] rd[];
    bit [1:0]  resp;
    bit [31:0] addr;
    int word_idx;

    for (word_idx = 0; word_idx < 256; word_idx++) begin
      addr = word_idx * 4;
      wd[0] = 32'h1000_0000 + word_idx;
      ws[0] = 4'hF;
      do_write(addr, 8'd0, AXI_INCR, 3'b010, wd, ws, resp);
      do_read (addr, 8'd0, AXI_INCR, 3'b010, rd, resp);
    end
  endtask
endclass
