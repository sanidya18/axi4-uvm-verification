package axi4_pkg;

  import uvm_pkg::*;
  `include "uvm_macros.svh"

  typedef enum bit [1:0] {AXI_FIXED = 2'b00, AXI_INCR = 2'b01, AXI_WRAP = 2'b10} axi_burst_e;
  typedef enum bit       {AXI_READ = 1'b0, AXI_WRITE = 1'b1}                     axi_txn_kind_e;

  `include "axi4_txn.sv"
  `include "axi4_sequencer.sv"
  `include "axi4_driver.sv"
  `include "axi4_monitor.sv"
  `include "axi4_agent.sv"
  `include "axi4_scoreboard.sv"
  `include "axi4_coverage.sv"
  `include "axi4_env.sv"
  `include "axi4_base_seq.sv"
  `include "axi4_basic_seq.sv"
  `include "axi4_stress_seq.sv"
  `include "axi4_corner_seq.sv"
  `include "axi4_error_seq.sv"
  `include "axi4_basic_test.sv"
  `include "axi4_stress_test.sv"
  `include "axi4_corner_test.sv"
  `include "axi4_error_test.sv"
  `include "axi4_regression_test.sv"

endpackage
