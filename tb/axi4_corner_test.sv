//=====================================================================
// axi4_corner_test.sv (Test 3 - standalone, for waveform capture)
//=====================================================================
class axi4_corner_test extends uvm_test;
  `uvm_component_utils(axi4_corner_test)

  axi4_env env;

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    env = axi4_env::type_id::create("env", this);
  endfunction

  task run_phase(uvm_phase phase);
    axi4_corner_seq seq;
    int expected_txns;

    phase.raise_objection(this);

    seq = axi4_corner_seq::type_id::create("seq");
    expected_txns = 15;
    seq.start(env.agent.sqr);

    #20;

    if (env.sb.mismatch_count == 0 && env.sb.match_count == expected_txns)
      `uvm_info("CORNER_TEST", $sformatf("CORNER CASE TEST PASS: %0d/%0d transactions matched, 0 mismatches",
                env.sb.match_count, expected_txns), UVM_NONE)
    else
      `uvm_error("CORNER_TEST", $sformatf("CORNER CASE TEST FAIL: %0d matched, %0d mismatched",
                 env.sb.match_count, env.sb.mismatch_count))

    `uvm_info("CORNER_TEST", $sformatf("Coverage: txn=%0.2f%%  wstrb=%0.2f%%",
              env.cov.cg_txn.get_coverage(), env.cov.cg_wstrb.get_coverage()), UVM_NONE)

    phase.drop_objection(this);
  endtask
endclass
