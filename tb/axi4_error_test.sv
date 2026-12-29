//=====================================================================
// axi4_error_test.sv (Test 4 - standalone, for waveform capture)
//=====================================================================
class axi4_error_test extends uvm_test;
  `uvm_component_utils(axi4_error_test)

  axi4_env env;

  int pass_count = 0;
  int fail_count = 0;

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    env = axi4_env::type_id::create("env", this);
  endfunction

  task automatic do_check(string name, bit cond);
    if (cond) begin
      pass_count++;
      `uvm_info("ERROR_TEST", $sformatf("[PASS] %s", name), UVM_LOW)
    end else begin
      fail_count++;
      `uvm_error("ERROR_TEST", $sformatf("[FAIL] %s", name))
    end
  endtask

  task run_phase(uvm_phase phase);
    axi4_error_seq seq;
    int expected_txns;

    phase.raise_objection(this);

    seq = axi4_error_seq::type_id::create("seq");
    expected_txns = 9;
    seq.start(env.agent.sqr);

    #20;

    do_check("ET1: write just past end -> SLVERR", seq.resp_400_wr == 2'b10);
    do_check("ET2: read just past end -> SLVERR",  seq.resp_400_rd == 2'b10);
    do_check("ET3: write huge address -> SLVERR",  seq.resp_huge_wr == 2'b10);
    do_check("ET4: read huge address -> SLVERR",   seq.resp_huge_rd == 2'b10);
    do_check("ET5: burst crossing boundary write -> SLVERR", seq.resp_burst_wr == 2'b10);
    do_check("ET6: burst crossing boundary read -> SLVERR",  seq.resp_burst_rd == 2'b10);
    do_check("ET7: normal write stays OKAY", seq.resp_normal_wr == 2'b00);
    do_check("ET7: normal read stays OKAY",  seq.resp_normal_rd == 2'b00);
    do_check("ET8: repeated error is consistent -> SLVERR", seq.resp_repeat_wr == 2'b10);

    do_check("scoreboard: all transactions matched expected", env.sb.match_count == expected_txns);
    do_check("scoreboard: no unexpected mismatches", env.sb.mismatch_count == 0);

    if (fail_count == 0)
      `uvm_info("ERROR_TEST", $sformatf("ERROR INJECTION TEST PASS: %0d/%0d checks passed", pass_count, pass_count), UVM_NONE)
    else
      `uvm_error("ERROR_TEST", $sformatf("ERROR INJECTION TEST FAIL: %0d passed, %0d failed", pass_count, fail_count))

    phase.drop_objection(this);
  endtask
endclass
