# Cadence Xcelium
# make                          run the full regression
# make TEST=axi4_corner_test    run one test
TEST ?= axi4_regression_test
SRC = ../rtl/axi4_slave_mem.sv ../tb/axi4_if.sv ../tb/axi4_protocol_checker.sv ../tb/axi4_pkg.sv ../tb/tb_top.sv

run:
	xrun -64bit -sv -uvm -uvmhome CDNS-1.2 -timescale 1ns/1ns -access +rw -coverage functional +incdir+../tb $(SRC) -top tb_top +UVM_TESTNAME=$(TEST)

clean:
	rm -rf xcelium.d xrun.* cov_work dump.vcd

.PHONY: run clean
