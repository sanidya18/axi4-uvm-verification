//=====================================================================
// axi4_coverage.sv
//=====================================================================
class axi4_coverage extends uvm_subscriber #(axi4_txn);
  `uvm_component_utils(axi4_coverage)

  covergroup cg_txn with function sample(
      axi_txn_kind_e knd, axi_burst_e brst, bit [7:0] ln,
      bit [2:0] sz, bit [1:0] rsp, bit aligned);
    option.per_instance = 1;

    cp_dir: coverpoint knd {
      bins read  = {AXI_READ};
      bins write = {AXI_WRITE};
    }
    cp_burst: coverpoint brst {
      bins fixed = {AXI_FIXED};
      bins incr  = {AXI_INCR};
      bins wrap  = {AXI_WRAP};
    }
    cp_len: coverpoint ln {
      bins beats_1     = {0};
      bins beats_2     = {1};
      bins beats_4     = {3};
      bins beats_8     = {7};
      bins beats_16    = {15};
      bins beats_other = default;
    }
    cp_size: coverpoint sz {
      bins byte1 = {0};
      bins byte2 = {1};
      bins byte4 = {2};
    }
    cp_resp: coverpoint rsp {
      bins okay       = {2'b00};
      bins slverr     = {2'b10};
      bins other_resp = default;
    }
    cp_align: coverpoint aligned {
      bins aligned_bin   = {1};
      bins unaligned_bin = {0};
    }
    cross_type_len: cross cp_burst, cp_len;
  endgroup

  covergroup cg_wstrb with function sample(int cat);
    option.per_instance = 1;
    cp_wstrb: coverpoint cat {
      bins all_ones    = {0};
      bins single_byte = {1};
      bins partial     = {2};
    }
  endgroup

  function new(string name, uvm_component parent);
    super.new(name, parent);
    cg_txn   = new();
    cg_wstrb = new();
  endfunction

  function automatic int wstrb_category(bit [3:0] s);
    if (s == 4'hF)
      return 0;
    if (s == 4'h1 || s == 4'h2 || s == 4'h4 || s == 4'h8)
      return 1;
    return 2;
  endfunction

  function void write(axi4_txn t);
    bit aligned;
    int i;

    aligned = (t.addr[1:0] == 2'b00);
    cg_txn.sample(t.kind, t.burst, t.len, t.size, t.resp, aligned);

    if (t.kind == AXI_WRITE) begin
      for (i = 0; i <= t.len; i++)
        cg_wstrb.sample(wstrb_category(t.strb[i]));
    end
  endfunction

  function void report_phase(uvm_phase phase);
    `uvm_info("COV", $sformatf("=== FUNCTIONAL COVERAGE: txn=%0.2f%%  wstrb=%0.2f%% ===",
              cg_txn.get_coverage(), cg_wstrb.get_coverage()), UVM_NONE)
  endfunction

endclass
