//=====================================================================
// axi4_error_seq.sv (Test 4)
//=====================================================================
class axi4_error_seq extends axi4_base_seq;
  `uvm_object_utils(axi4_error_seq)

  bit [1:0] resp_400_wr, resp_400_rd;
  bit [1:0] resp_huge_wr, resp_huge_rd;
  bit [1:0] resp_burst_wr, resp_burst_rd;
  bit [1:0] resp_normal_wr, resp_normal_rd;
  bit [1:0] resp_repeat_wr;

  function new(string name = "axi4_error_seq");
    super.new(name);
  endfunction

  task body();
    bit [31:0] wd1[1];
    bit [3:0]  ws1[1];
    bit [31:0] rd1[];

    bit [31:0] wd4[4];
    bit [3:0]  ws4[4];
    bit [31:0] rd4[];
    int i;

    wd1[0] = 32'hBAD0_0001; ws1[0] = 4'hF;
    do_write(32'h400, 8'd0, AXI_INCR, 3'b010, wd1, ws1, resp_400_wr);
    do_read (32'h400, 8'd0, AXI_INCR, 3'b010, rd1, resp_400_rd);

    wd1[0] = 32'hBAD0_0002; ws1[0] = 4'hF;
    do_write(32'hFFFF_FFF0, 8'd0, AXI_INCR, 3'b010, wd1, ws1, resp_huge_wr);
    do_read (32'hFFFF_FFF0, 8'd0, AXI_INCR, 3'b010, rd1, resp_huge_rd);

    for (i = 0; i < 4; i++) begin wd4[i] = 32'hBAD0_0010 + i; ws4[i] = 4'hF; end
    do_write(32'h3F8, 8'd3, AXI_INCR, 3'b010, wd4, ws4, resp_burst_wr);
    do_read (32'h3F8, 8'd3, AXI_INCR, 3'b010, rd4, resp_burst_rd);

    wd1[0] = 32'hC0DE_0000; ws1[0] = 4'hF;
    do_write(32'h200, 8'd0, AXI_INCR, 3'b010, wd1, ws1, resp_normal_wr);
    do_read (32'h200, 8'd0, AXI_INCR, 3'b010, rd1, resp_normal_rd);

    wd1[0] = 32'hBAD0_0003; ws1[0] = 4'hF;
    do_write(32'h400, 8'd0, AXI_INCR, 3'b010, wd1, ws1, resp_repeat_wr);
  endtask
endclass
