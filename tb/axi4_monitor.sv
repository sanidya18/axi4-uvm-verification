//=====================================================================
// axi4_monitor.sv
//=====================================================================
class axi4_monitor extends uvm_monitor;
  `uvm_component_utils(axi4_monitor)

  virtual axi4_if.monitor_mp vif;
  uvm_analysis_port #(axi4_txn) ap;

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    ap = new("ap", this);
    if (!uvm_config_db#(virtual axi4_if.monitor_mp)::get(this, "", "vif", vif))
      `uvm_fatal("NOVIF", "virtual interface must be set for vif via config_db")
  endfunction

  task run_phase(uvm_phase phase);
    wait (vif.aresetn === 1'b1);
    forever begin
      @(vif.cb_monitor);
      if (vif.cb_monitor.awvalid && vif.cb_monitor.awready)
        collect_write();
      else if (vif.cb_monitor.arvalid && vif.cb_monitor.arready)
        collect_read();
    end
  endtask

  task automatic collect_write();
    axi4_txn txn;
    int i;
    bit [31:0] addr = vif.cb_monitor.awaddr;
    bit [7:0]  len  = vif.cb_monitor.awlen;
    bit [1:0]  burst= vif.cb_monitor.awburst;
    bit [2:0]  size = vif.cb_monitor.awsize;
    bit [31:0] data_q[] = new[len+1];
    bit [3:0]  strb_q[] = new[len+1];

    i = 0;
    while (i <= len) begin
      @(vif.cb_monitor);
      if (vif.cb_monitor.wvalid && vif.cb_monitor.wready) begin
        data_q[i] = vif.cb_monitor.wdata;
        strb_q[i] = vif.cb_monitor.wstrb;
        if (i == len) begin
          if (!vif.cb_monitor.wlast)
            `uvm_error("MON", "WLAST not asserted on final write beat")
        end else if (vif.cb_monitor.wlast) begin
          `uvm_error("MON", $sformatf("WLAST asserted early at beat %0d/%0d", i, len))
        end
        i++;
      end
    end

    do @(vif.cb_monitor); while (!(vif.cb_monitor.bvalid && vif.cb_monitor.bready));

    txn = axi4_txn::type_id::create("mon_wr_txn");
    txn.kind  = AXI_WRITE;
    txn.addr  = addr;
    txn.len   = len;
    txn.burst = axi_burst_e'(burst);
    txn.size  = size;
    txn.data  = data_q;
    txn.strb  = strb_q;
    txn.resp  = vif.cb_monitor.bresp;
    ap.write(txn);
  endtask

  task automatic collect_read();
    axi4_txn txn;
    int i;
    bit [31:0] addr = vif.cb_monitor.araddr;
    bit [7:0]  len  = vif.cb_monitor.arlen;
    bit [1:0]  burst= vif.cb_monitor.arburst;
    bit [2:0]  size = vif.cb_monitor.arsize;
    bit [31:0] data_q[] = new[len+1];
    bit [1:0]  resp;

    i = 0;
    while (i <= len) begin
      @(vif.cb_monitor);
      if (vif.cb_monitor.rvalid && vif.cb_monitor.rready) begin
        data_q[i] = vif.cb_monitor.rdata;
        resp = vif.cb_monitor.rresp;
        if (i == len) begin
          if (!vif.cb_monitor.rlast)
            `uvm_error("MON", "RLAST not asserted on final read beat")
        end else if (vif.cb_monitor.rlast) begin
          `uvm_error("MON", $sformatf("RLAST asserted early at beat %0d/%0d", i, len))
        end
        i++;
      end
    end

    txn = axi4_txn::type_id::create("mon_rd_txn");
    txn.kind  = AXI_READ;
    txn.addr  = addr;
    txn.len   = len;
    txn.burst = axi_burst_e'(burst);
    txn.size  = size;
    txn.data  = data_q;
    txn.resp  = resp;
    ap.write(txn);
  endtask

endclass
