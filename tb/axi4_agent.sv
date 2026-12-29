//=====================================================================
// axi4_agent.sv
//=====================================================================
class axi4_agent extends uvm_agent;
  `uvm_component_utils(axi4_agent)

  uvm_active_passive_enum is_active = UVM_ACTIVE;

  axi4_sequencer sqr;
  axi4_driver    drv;
  axi4_monitor   mon;
  uvm_analysis_port #(axi4_txn) ap;

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);

    mon = axi4_monitor::type_id::create("mon", this);
    ap  = new("ap", this);

    if (is_active == UVM_ACTIVE) begin
      sqr = axi4_sequencer::type_id::create("sqr", this);
      drv = axi4_driver::type_id::create("drv", this);
    end
  endfunction

  function void connect_phase(uvm_phase phase);
    super.connect_phase(phase);

    if (is_active == UVM_ACTIVE)
      drv.seq_item_port.connect(sqr.seq_item_export);

    mon.ap.connect(ap);
  endfunction

endclass
