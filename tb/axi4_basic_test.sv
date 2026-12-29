//=====================================================================
// axi4_basic_test.sv (Test 1 - standalone, for waveform capture)
//=====================================================================
class axi4_basic_test extends uvm_test;
  `uvm_component_utils(axi4_basic_test)

  axi4_env env;

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    env = axi4_env::type_id::create("env", this);
  endfunction

  task run_phase(uvm_phase phase);
    axi4_basic_seq seq;

    phase.raise_objection(this);

    seq = axi4_basic_seq::type_id::create("seq");
    seq.start(env.agent.sqr);

    #20;

    if (env.sb.mismatch_count == 0 && env.sb.match_count == 512)
      `uvm_info("BASIC_TEST", $sformatf("BASIC TEST PASS: %0d/%0d transactions matched, 0 mismatches",
                env.sb.match_count, env.sb.match_count), UVM_NONE)
    else
      `uvm_error("BASIC_TEST", $sformatf("BASIC TEST FAIL: %0d matched, %0d mismatched",
                 env.sb.match_count, env.sb.mismatch_count))

    `uvm_info("BASIC_TEST", $sformatf("Coverage: txn=%0.2f%%  wstrb=%0.2f%%",
              env.cov.cg_txn.get_coverage(), env.cov.cg_wstrb.get_coverage()), UVM_NONE)

    phase.drop_objection(this);
  endtask
endclass
