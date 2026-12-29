//=====================================================================
// axi4_if.sv
// AXI4 interface bundling all 5 channels + clock/reset
// Parameters match axi4_slave_mem exactly (ADDR_WIDTH, DATA_WIDTH)
//=====================================================================

interface axi4_if #(
    parameter ADDR_WIDTH = 32,
    parameter DATA_WIDTH = 32
)(
    input logic aclk,
    input logic aresetn
);

  // Write Address Channel
  logic [ADDR_WIDTH-1:0]     awaddr;
  logic [7:0]                awlen;
  logic [2:0]                awsize;
  logic [1:0]                awburst;
  logic                      awvalid;
  logic                      awready;

  // Write Data Channel
  logic [DATA_WIDTH-1:0]     wdata;
  logic [(DATA_WIDTH/8)-1:0] wstrb;
  logic                      wlast;
  logic                      wvalid;
  logic                      wready;

  // Write Response Channel
  logic [1:0]                bresp;
  logic                      bvalid;
  logic                      bready;

  // Read Address Channel
  logic [ADDR_WIDTH-1:0]     araddr;
  logic [7:0]                arlen;
  logic [2:0]                arsize;
  logic [1:0]                arburst;
  logic                      arvalid;
  logic                      arready;

  // Read Data Channel
  logic [DATA_WIDTH-1:0]     rdata;
  logic [1:0]                rresp;
  logic                      rlast;
  logic                      rvalid;
  logic                      rready;

  // -------------------------------------------------------------
  // Clocking blocks
  // -------------------------------------------------------------

  // Driver: drives master-side signals, samples slave-side responses
  clocking cb_driver @(posedge aclk);
    default input #1step output #2;
    output awaddr, awlen, awsize, awburst, awvalid;
    input  awready;
    output wdata, wstrb, wlast, wvalid;
    input  wready;
    input  bresp, bvalid;
    output bready;
    output araddr, arlen, arsize, arburst, arvalid;
    input  arready;
    input  rdata, rresp, rlast, rvalid;
    output rready;
  endclocking

  // Monitor: pure sampling, drives nothing
  clocking cb_monitor @(posedge aclk);
    default input #1step;
    input awaddr, awlen, awsize, awburst, awvalid, awready;
    input wdata, wstrb, wlast, wvalid, wready;
    input bresp, bvalid, bready;
    input araddr, arlen, arsize, arburst, arvalid, arready;
    input rdata, rresp, rlast, rvalid, rready;
  endclocking

  modport driver_mp  (clocking cb_driver,  input aclk, aresetn);
  modport monitor_mp (clocking cb_monitor, input aclk, aresetn);

endinterface
