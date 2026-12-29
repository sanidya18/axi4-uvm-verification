import uvm_pkg::*;
import axi4_pkg::*;

//=====================================================================
// tb_top.sv - top module.
// Instantiates: axi4_if, DUT, and the SVA protocol checker (wired
// directly to vif signals since `bind` is not supported on this
// toolchain). run_test() selects which UVM test runs.
//=====================================================================
module tb_top;

  localparam ADDR_WIDTH = 32;
  localparam DATA_WIDTH = 32;

  logic aclk = 0;
  logic aresetn;

  always #5 aclk = ~aclk;

  axi4_if #(.ADDR_WIDTH(ADDR_WIDTH), .DATA_WIDTH(DATA_WIDTH)) vif (.aclk(aclk), .aresetn(aresetn));

  axi4_slave_mem #(.ADDR_WIDTH(ADDR_WIDTH), .DATA_WIDTH(DATA_WIDTH)) dut (
    .aclk    (aclk),
    .aresetn (aresetn),
    .awaddr  (vif.awaddr),  .awlen (vif.awlen),  .awsize (vif.awsize),
    .awburst (vif.awburst), .awvalid(vif.awvalid), .awready(vif.awready),
    .wdata   (vif.wdata),   .wstrb (vif.wstrb),   .wlast  (vif.wlast),
    .wvalid  (vif.wvalid),  .wready(vif.wready),
    .bresp   (vif.bresp),   .bvalid(vif.bvalid),  .bready (vif.bready),
    .araddr  (vif.araddr),  .arlen (vif.arlen),   .arsize (vif.arsize),
    .arburst (vif.arburst), .arvalid(vif.arvalid), .arready(vif.arready),
    .rdata   (vif.rdata),   .rresp (vif.rresp),   .rlast  (vif.rlast),
    .rvalid  (vif.rvalid),  .rready(vif.rready)
  );

  axi4_protocol_checker #(.ADDR_WIDTH(ADDR_WIDTH), .DATA_WIDTH(DATA_WIDTH)) u_checker (
    .aclk    (aclk),
    .aresetn (aresetn),
    .awaddr  (vif.awaddr),  .awlen (vif.awlen),  .awsize (vif.awsize),
    .awburst (vif.awburst), .awvalid(vif.awvalid), .awready(vif.awready),
    .wdata   (vif.wdata),   .wstrb (vif.wstrb),   .wlast  (vif.wlast),
    .wvalid  (vif.wvalid),  .wready(vif.wready),
    .bresp   (vif.bresp),   .bvalid(vif.bvalid),  .bready (vif.bready),
    .araddr  (vif.araddr),  .arlen (vif.arlen),   .arsize (vif.arsize),
    .arburst (vif.arburst), .arvalid(vif.arvalid), .arready(vif.arready),
    .rdata   (vif.rdata),   .rresp (vif.rresp),   .rlast  (vif.rlast),
    .rvalid  (vif.rvalid),  .rready(vif.rready)
  );

  initial begin
    aresetn = 0;
    repeat (3) @(posedge aclk);
    aresetn = 1;
  end

  // Explicit VCD dump - guarantees EPWave has a file to open regardless
  // of the "Open EPWave after run" checkbox's behavior on this config.
  initial begin
    $dumpfile("dump.vcd");
    $dumpvars(0, tb_top.vif);
  end

  initial begin
    uvm_config_db#(virtual axi4_if.driver_mp)::set(null, "*", "vif", vif.driver_mp);
    uvm_config_db#(virtual axi4_if.monitor_mp)::set(null, "*", "vif", vif.monitor_mp);
    run_test("axi4_regression_test");
  end

endmodule
