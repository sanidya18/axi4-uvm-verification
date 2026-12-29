//=====================================================================
// axi4_protocol_checker.sv
// SystemVerilog Assertions for AXI4 handshake protocol compliance.
// Instantiated directly in tb_top (bind not supported on this
// toolchain). Does not modify axi4_if, the DUT, or any UVM component.
//
// Checks PROTOCOL-LEVEL timing rules (VALID/READY handshake
// mechanics), a different kind of check than the scoreboard
// (end-to-end functional correctness) or the monitor's WLAST/RLAST
// check. An assertion failure here means a handshake was driven
// illegally even if the eventual transferred data was correct.
//
// 12 assertion instances total:
//   1. VALID-stable-until-READY on all 5 channels (AW/W/B/AR/R)
//   2. No X on any VALID signal / any READY signal (2 instances)
//   3. Payload stability while VALID is pending, all 5 channels
//
// Every instance has its own named pass/fail counter; a final block
// prints a per-assertion breakdown plus totals at end of simulation.
//=====================================================================

module axi4_protocol_checker #(
    parameter ADDR_WIDTH = 32,
    parameter DATA_WIDTH = 32
)(
    input logic aclk,
    input logic aresetn,

    input logic [ADDR_WIDTH-1:0]     awaddr,
    input logic [7:0]                awlen,
    input logic [2:0]                awsize,
    input logic [1:0]                awburst,
    input logic                      awvalid,
    input logic                      awready,

    input logic [DATA_WIDTH-1:0]     wdata,
    input logic [(DATA_WIDTH/8)-1:0] wstrb,
    input logic                      wlast,
    input logic                      wvalid,
    input logic                      wready,

    input logic [1:0]                bresp,
    input logic                      bvalid,
    input logic                      bready,

    input logic [ADDR_WIDTH-1:0]     araddr,
    input logic [7:0]                arlen,
    input logic [2:0]                arsize,
    input logic [1:0]                arburst,
    input logic                      arvalid,
    input logic                      arready,

    input logic [DATA_WIDTH-1:0]     rdata,
    input logic [1:0]                rresp,
    input logic                      rlast,
    input logic                      rvalid,
    input logic                      rready
);

  // Two-stage synchronizer for assertion enable, delayed relative to
  // aresetn. axi4_if's control signals have no default value (X
  // until the driver's first clocking-block write, one cycle after
  // aresetn deasserts). A single-stage register racing on the SAME
  // edge that changes aresetn can end up with no real delay. The
  // second stage only ever updates from the first stage's PREVIOUS
  // value, guaranteeing at least one full extra clock edge of delay.
  logic aresetn_d1, aresetn_d2;
  always_ff @(posedge aclk or negedge aresetn) begin
    if (!aresetn) begin
      aresetn_d1 <= 1'b0;
      aresetn_d2 <= 1'b0;
    end else begin
      aresetn_d1 <= 1'b1;
      aresetn_d2 <= aresetn_d1;
    end
  end

  // -------------------------------------------------------------
  // Pass/fail counters - one pair per assertion instance
  // -------------------------------------------------------------
  int cnt_aw_vur_pass, cnt_aw_vur_fail;
  int cnt_w_vur_pass,  cnt_w_vur_fail;
  int cnt_b_vur_pass,  cnt_b_vur_fail;
  int cnt_ar_vur_pass, cnt_ar_vur_fail;
  int cnt_r_vur_pass,  cnt_r_vur_fail;

  int cnt_valid_nox_pass, cnt_valid_nox_fail;
  int cnt_ready_nox_pass, cnt_ready_nox_fail;

  int cnt_aw_stab_pass, cnt_aw_stab_fail;
  int cnt_w_stab_pass,  cnt_w_stab_fail;
  int cnt_b_stab_pass,  cnt_b_stab_fail;
  int cnt_ar_stab_pass, cnt_ar_stab_fail;
  int cnt_r_stab_pass,  cnt_r_stab_fail;

  // -------------------------------------------------------------
  // 1. VALID-stable-until-READY
  // -------------------------------------------------------------
  property p_valid_until_ready(valid, ready);
    @(posedge aclk) disable iff (!aresetn_d2)
    (valid && !ready) |=> valid;
  endproperty

  assert property (p_valid_until_ready(awvalid, awready))
    cnt_aw_vur_pass++;
    else begin
      cnt_aw_vur_fail++;
      $error("PROTOCOL VIOLATION: AWVALID deasserted before AWREADY at time %0t", $time);
    end

  assert property (p_valid_until_ready(wvalid, wready))
    cnt_w_vur_pass++;
    else begin
      cnt_w_vur_fail++;
      $error("PROTOCOL VIOLATION: WVALID deasserted before WREADY at time %0t", $time);
    end

  assert property (p_valid_until_ready(bvalid, bready))
    cnt_b_vur_pass++;
    else begin
      cnt_b_vur_fail++;
      $error("PROTOCOL VIOLATION: BVALID deasserted before BREADY at time %0t", $time);
    end

  assert property (p_valid_until_ready(arvalid, arready))
    cnt_ar_vur_pass++;
    else begin
      cnt_ar_vur_fail++;
      $error("PROTOCOL VIOLATION: ARVALID deasserted before ARREADY at time %0t", $time);
    end

  assert property (p_valid_until_ready(rvalid, rready))
    cnt_r_vur_pass++;
    else begin
      cnt_r_vur_fail++;
      $error("PROTOCOL VIOLATION: RVALID deasserted before RREADY at time %0t", $time);
    end

  // -------------------------------------------------------------
  // 2. No X propagation on any VALID/READY control signal.
  // -------------------------------------------------------------
  property p_no_x(sig);
    @(posedge aclk) disable iff (!aresetn_d2)
    !$isunknown(sig);
  endproperty

  assert property (p_no_x({awvalid, wvalid, bvalid, arvalid, rvalid}))
    cnt_valid_nox_pass++;
    else begin
      cnt_valid_nox_fail++;
      $error("PROTOCOL VIOLATION: X detected on a VALID signal at time %0t", $time);
    end

  assert property (p_no_x({awready, wready, bready, arready, rready}))
    cnt_ready_nox_pass++;
    else begin
      cnt_ready_nox_fail++;
      $error("PROTOCOL VIOLATION: X detected on a READY signal at time %0t", $time);
    end

  // -------------------------------------------------------------
  // 3. Payload stability while VALID is pending (not yet accepted).
  // -------------------------------------------------------------
  property p_stable_while_pending(valid, ready, sig);
    @(posedge aclk) disable iff (!aresetn_d2)
    (valid && !ready) |=> $stable(sig);
  endproperty

  assert property (p_stable_while_pending(awvalid, awready, {awaddr, awlen, awburst, awsize}))
    cnt_aw_stab_pass++;
    else begin
      cnt_aw_stab_fail++;
      $error("PROTOCOL VIOLATION: AW payload changed while AWVALID pending at time %0t", $time);
    end

  assert property (p_stable_while_pending(wvalid, wready, {wdata, wstrb, wlast}))
    cnt_w_stab_pass++;
    else begin
      cnt_w_stab_fail++;
      $error("PROTOCOL VIOLATION: W payload changed while WVALID pending at time %0t", $time);
    end

  assert property (p_stable_while_pending(bvalid, bready, bresp))
    cnt_b_stab_pass++;
    else begin
      cnt_b_stab_fail++;
      $error("PROTOCOL VIOLATION: BRESP changed while BVALID pending at time %0t", $time);
    end

  assert property (p_stable_while_pending(arvalid, arready, {araddr, arlen, arburst, arsize}))
    cnt_ar_stab_pass++;
    else begin
      cnt_ar_stab_fail++;
      $error("PROTOCOL VIOLATION: AR payload changed while ARVALID pending at time %0t", $time);
    end

  assert property (p_stable_while_pending(rvalid, rready, {rdata, rresp, rlast}))
    cnt_r_stab_pass++;
    else begin
      cnt_r_stab_fail++;
      $error("PROTOCOL VIOLATION: R payload changed while RVALID pending at time %0t", $time);
    end

  // -------------------------------------------------------------
  // Final summary - per-assertion breakdown plus totals
  // -------------------------------------------------------------
  final begin
    int total_pass, total_fail;
    total_pass = cnt_aw_vur_pass + cnt_w_vur_pass + cnt_b_vur_pass + cnt_ar_vur_pass + cnt_r_vur_pass
               + cnt_valid_nox_pass + cnt_ready_nox_pass
               + cnt_aw_stab_pass + cnt_w_stab_pass + cnt_b_stab_pass + cnt_ar_stab_pass + cnt_r_stab_pass;
    total_fail = cnt_aw_vur_fail + cnt_w_vur_fail + cnt_b_vur_fail + cnt_ar_vur_fail + cnt_r_vur_fail
               + cnt_valid_nox_fail + cnt_ready_nox_fail
               + cnt_aw_stab_fail + cnt_w_stab_fail + cnt_b_stab_fail + cnt_ar_stab_fail + cnt_r_stab_fail;

    $display("");
    $display("=========================================================");
    $display("        ASSERTION EVALUATION SUMMARY (axi4_protocol_checker)");
    $display("=========================================================");
    $display("%-45s %8s %8s", "Assertion", "PASS", "FAIL");
    $display("---------------------------------------------------------");
    $display("%-45s %8d %8d", "AW: VALID-stable-until-READY", cnt_aw_vur_pass, cnt_aw_vur_fail);
    $display("%-45s %8d %8d", "W : VALID-stable-until-READY", cnt_w_vur_pass,  cnt_w_vur_fail);
    $display("%-45s %8d %8d", "B : VALID-stable-until-READY", cnt_b_vur_pass,  cnt_b_vur_fail);
    $display("%-45s %8d %8d", "AR: VALID-stable-until-READY", cnt_ar_vur_pass, cnt_ar_vur_fail);
    $display("%-45s %8d %8d", "R : VALID-stable-until-READY", cnt_r_vur_pass,  cnt_r_vur_fail);
    $display("%-45s %8d %8d", "No-X on VALID signals",        cnt_valid_nox_pass, cnt_valid_nox_fail);
    $display("%-45s %8d %8d", "No-X on READY signals",        cnt_ready_nox_pass, cnt_ready_nox_fail);
    $display("%-45s %8d %8d", "AW: payload stable while pending", cnt_aw_stab_pass, cnt_aw_stab_fail);
    $display("%-45s %8d %8d", "W : payload stable while pending", cnt_w_stab_pass,  cnt_w_stab_fail);
    $display("%-45s %8d %8d", "B : resp stable while pending",    cnt_b_stab_pass,  cnt_b_stab_fail);
    $display("%-45s %8d %8d", "AR: payload stable while pending", cnt_ar_stab_pass, cnt_ar_stab_fail);
    $display("%-45s %8d %8d", "R : payload stable while pending", cnt_r_stab_pass,  cnt_r_stab_fail);
    $display("---------------------------------------------------------");
    $display("%-45s %8d %8d", "TOTAL (12 assertions)", total_pass, total_fail);
    $display("=========================================================");
    $display("");
  end

endmodule
