//=====================================================================
// axi4_driver.sv
//=====================================================================
class axi4_driver extends uvm_driver #(axi4_txn);
  `uvm_component_utils(axi4_driver)

  virtual axi4_if.driver_mp vif;

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    if (!uvm_config_db#(virtual axi4_if.driver_mp)::get(this, "", "vif", vif))
      `uvm_fatal("NOVIF", "virtual interface must be set for vif via config_db")
  endfunction

  task run_phase(uvm_phase phase);
    wait (vif.aresetn === 1'b1);
    @(vif.cb_driver);

    vif.cb_driver.awvalid <= 1'b0;
    vif.cb_driver.wvalid  <= 1'b0;
    vif.cb_driver.wlast   <= 1'b0;
    vif.cb_driver.bready  <= 1'b0;
    vif.cb_driver.arvalid <= 1'b0;
    vif.cb_driver.rready  <= 1'b0;

    forever begin
      axi4_txn req;
      seq_item_port.get_next_item(req);
      if (req.kind == AXI_WRITE)
        drive_write(req);
      else
        drive_read(req);
      seq_item_port.item_done();
    end
  endtask

  task automatic drive_write(axi4_txn req);
    int i;
    vif.cb_driver.awaddr  <= req.addr;
    vif.cb_driver.awlen   <= req.len;
    vif.cb_driver.awsize  <= req.size;
    vif.cb_driver.awburst <= req.burst;
    vif.cb_driver.awvalid <= 1'b1;
    @(vif.cb_driver);
    while (!vif.cb_driver.awready) @(vif.cb_driver);
    vif.cb_driver.awvalid <= 1'b0;

    for (i = 0; i <= req.len; i++) begin
      vif.cb_driver.wdata  <= req.data[i];
      vif.cb_driver.wstrb  <= req.strb[i];
      vif.cb_driver.wlast  <= (i == req.len);
      vif.cb_driver.wvalid <= 1'b1;
      @(vif.cb_driver);
      while (!vif.cb_driver.wready) @(vif.cb_driver);
    end
    vif.cb_driver.wvalid <= 1'b0;
    vif.cb_driver.wlast  <= 1'b0;

    vif.cb_driver.bready <= 1'b1;
    @(vif.cb_driver);
    while (!vif.cb_driver.bvalid) @(vif.cb_driver);
    req.resp = vif.cb_driver.bresp;
    @(vif.cb_driver);
    vif.cb_driver.bready <= 1'b0;
  endtask

  task automatic drive_read(axi4_txn req);
    int i;
    vif.cb_driver.araddr  <= req.addr;
    vif.cb_driver.arlen   <= req.len;
    vif.cb_driver.arsize  <= req.size;
    vif.cb_driver.arburst <= req.burst;
    vif.cb_driver.arvalid <= 1'b1;
    @(vif.cb_driver);
    while (!vif.cb_driver.arready) @(vif.cb_driver);
    vif.cb_driver.arvalid <= 1'b0;

    if (req.data.size() != req.len + 1)
      req.data = new[req.len + 1];

    vif.cb_driver.rready <= 1'b1;
    for (i = 0; i <= req.len; i++) begin
      @(vif.cb_driver);
      while (!vif.cb_driver.rvalid) @(vif.cb_driver);
      req.data[i] = vif.cb_driver.rdata;
      req.resp    = vif.cb_driver.rresp;
      @(vif.cb_driver);
    end
    vif.cb_driver.rready <= 1'b0;
  endtask

endclass
