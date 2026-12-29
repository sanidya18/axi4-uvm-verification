//=====================================================================
// axi4_regression_test.sv
// Runs ALL FOUR sequences (Basic, Stress, Corner, Error) back-to-back
// on ONE shared axi4_env, so scoreboard + coverage accumulate across
// every test. Expected: 512+600+15+9 = 1136 matched, 0 mismatches.
//=====================================================================
class axi4_regression_test extends uvm_test;
  `uvm_component_utils(axi4_regression_test)

  axi4_env env;

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    env = axi4_env::type_id::create("env", this);
  endfunction

  task run_phase(uvm_phase phase);
    axi4_basic_seq  basic_seq;
    axi4_stress_seq stress_seq;
    axi4_corner_seq corner_seq;
    axi4_error_seq  error_seq;
    int expected_txns;

    phase.raise_objection(this);

    `uvm_info("REGRESSION", "Starting Basic Test sequence...", UVM_NONE)
    basic_seq = axi4_basic_seq::type_id::create("basic_seq");
    basic_seq.start(env.agent.sqr);
    `uvm_info("REGRESSION", $sformatf("After Basic: match=%0d mismatch=%0d",
              env.sb.match_count, env.sb.mismatch_count), UVM_NONE)

    `uvm_info("REGRESSION", "Starting Stress Test sequence...", UVM_NONE)
    stress_seq = axi4_stress_seq::type_id::create("stress_seq");
    stress_seq.start(env.agent.sqr);
    `uvm_info("REGRESSION", $sformatf("After Stress: match=%0d mismatch=%0d",
              env.sb.match_count, env.sb.mismatch_count), UVM_NONE)

    `uvm_info("REGRESSION", "Starting Corner Case Test sequence...", UVM_NONE)
    corner_seq = axi4_corner_seq::type_id::create("corner_seq");
    corner_seq.start(env.agent.sqr);
    `uvm_info("REGRESSION", $sformatf("After Corner: match=%0d mismatch=%0d",
              env.sb.match_count, env.sb.mismatch_count), UVM_NONE)

    `uvm_info("REGRESSION", "Starting Error Injection Test sequence...", UVM_NONE)
    error_seq = axi4_error_seq::type_id::create("error_seq");
    error_seq.start(env.agent.sqr);
    `uvm_info("REGRESSION", $sformatf("After Error: match=%0d mismatch=%0d",
              env.sb.match_count, env.sb.mismatch_count), UVM_NONE)

    #20;

    expected_txns = 512 + 600 + 15 + 9;

    if (env.sb.mismatch_count == 0 && env.sb.match_count == expected_txns)
      `uvm_info("REGRESSION", $sformatf("REGRESSION PASS: %0d/%0d total transactions matched, 0 mismatches",
                env.sb.match_count, expected_txns), UVM_NONE)
    else
      `uvm_error("REGRESSION", $sformatf("REGRESSION FAIL: %0d matched, %0d mismatched (expected %0d matched, 0 mismatched)",
                 env.sb.match_count, env.sb.mismatch_count, expected_txns))

    `uvm_info("REGRESSION", $sformatf("=== CUMULATIVE COVERAGE (all 4 tests): txn=%0.2f%%  wstrb=%0.2f%% ===",
              env.cov.cg_txn.get_coverage(), env.cov.cg_wstrb.get_coverage()), UVM_NONE)

    phase.drop_objection(this);
  endtask
endclass
