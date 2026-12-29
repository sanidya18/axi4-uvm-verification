//=====================================================================
// axi4_stress_seq.sv (Test 2)
//=====================================================================
class axi4_stress_seq extends axi4_base_seq;
  `uvm_object_utils(axi4_stress_seq)

  int num_iterations = 300;

  function new(string name = "axi4_stress_seq");
    super.new(name);
  endfunction

  task body();
    axi4_txn gen;
    bit [31:0] wd[];
    bit [3:0]  ws[];
    bit [31:0] rd[];
    bit [1:0]  resp;
    int i, j, beats;
    bit ok;

    gen = axi4_txn::type_id::create("gen");

    for (i = 0; i < num_iterations; i++) begin
      ok = gen.randomize() with { addr inside {[0:1023]}; };
      if (!ok)
        `uvm_error("STRESS_SEQ", $sformatf("randomize() failed on iteration %0d", i))

      beats = gen.len + 1;
      wd = new[beats];
      ws = new[beats];
      for (j = 0; j < beats; j++) begin
        wd[j] = gen.data[j];
        ws[j] = 4'hF;
      end

      do_write(gen.addr, gen.len, gen.burst, gen.size, wd, ws, resp);
      do_read (gen.addr, gen.len, gen.burst, gen.size, rd, resp);
    end
  endtask
endclass
