//=====================================================================
// axi4_corner_seq.sv (Test 3)
//=====================================================================
class axi4_corner_seq extends axi4_base_seq;
  `uvm_object_utils(axi4_corner_seq)

  function new(string name = "axi4_corner_seq");
    super.new(name);
  endfunction

  task body();
    bit [31:0] wd16[16];
    bit [3:0]  ws16[16];
    bit [31:0] rd16[];

    bit [31:0] wd8[8];
    bit [3:0]  ws8[8];
    bit [31:0] rd8[];

    bit [31:0] wd1[1];
    bit [3:0]  ws1[1];
    bit [31:0] rd1[];

    bit [31:0] wd4[4];
    bit [3:0]  ws4[4];
    bit [31:0] rd4[];

    bit [1:0]  resp;
    int i;

    for (i = 0; i < 16; i++) begin wd16[i] = 32'h9000_0000 + i; ws16[i] = 4'hF; end
    do_write(32'h000, 8'd15, AXI_INCR, 3'b010, wd16, ws16, resp);
    do_read (32'h000, 8'd15, AXI_INCR, 3'b010, rd16, resp);

    for (i = 0; i < 8; i++) begin wd8[i] = 32'hA000_0000 + i; ws8[i] = 4'hF; end
    do_write(32'h018, 8'd7, AXI_WRAP, 3'b010, wd8, ws8, resp);
    do_read (32'h018, 8'd7, AXI_WRAP, 3'b010, rd8, resp);

    wd1[0] = 32'h0000_00AB; ws1[0] = 4'b0010;
    do_write(32'h005, 8'd0, AXI_INCR, 3'b000, wd1, ws1, resp);
    do_read (32'h005, 8'd0, AXI_INCR, 3'b000, rd1, resp);

    wd1[0] = 32'h0000_CDCD; ws1[0] = 4'hF;
    do_write(32'h007, 8'd0, AXI_INCR, 3'b001, wd1, ws1, resp);
    do_read (32'h007, 8'd0, AXI_INCR, 3'b001, rd1, resp);

    wd1[0] = 32'hFFFF_FFFF; ws1[0] = 4'hF;
    do_write(32'h020, 8'd0, AXI_INCR, 3'b010, wd1, ws1, resp);

    wd1[0] = 32'h00CC_00DD; ws1[0] = 4'b0101;
    do_write(32'h020, 8'd0, AXI_INCR, 3'b010, wd1, ws1, resp);
    do_read (32'h020, 8'd0, AXI_INCR, 3'b010, rd1, resp);

    wd1[0] = 32'h0000_00EE; ws1[0] = 4'b0001;
    do_write(32'h020, 8'd0, AXI_INCR, 3'b010, wd1, ws1, resp);
    do_read (32'h020, 8'd0, AXI_INCR, 3'b010, rd1, resp);

    for (i = 0; i < 4; i++) begin wd4[i] = 32'hB0B0_0000 + i; ws4[i] = 4'hF; end
    do_write(32'h030, 8'd3, AXI_FIXED, 3'b010, wd4, ws4, resp);
    do_read (32'h030, 8'd3, AXI_FIXED, 3'b010, rd4, resp);
  endtask
endclass
