# axion VIP - simulation Makefile
#
# Targets:
#   make TEST=smoke_test SIMULATOR=vcs       # Synopsys VCS
#   make TEST=smoke_test SIMULATOR=questa    # Mentor Questa
#   make TEST=smoke_test SIMULATOR=xcelium   # Cadence Xcelium

TEST       ?= smoke_test
SIMULATOR  ?= vcs
UVM_HOME   ?= $(VCS_HOME)/etc/uvm-1.2

VCS_FLAGS  = -full64 -sverilog -ntb_opts uvm-1.2 -timescale=1ns/1ps \
             +define+UVM_NO_DEPRECATED -debug_access+all
QUESTA_FLAGS = -sv -mfcu +acc -L $(QUESTA_HOME)/uvm-1.2
XCELIUM_FLAGS = -sv -uvm -uvmhome $(XCELIUM_HOME)/tools/uvm/uvm_lib/uvm-1.2

all: run

run:
ifeq ($(SIMULATOR),vcs)
	vcs $(VCS_FLAGS) -f filelist.f -o simv +UVM_TESTNAME=$(TEST)
	./simv +UVM_TESTNAME=$(TEST)
else ifeq ($(SIMULATOR),questa)
	vlog $(QUESTA_FLAGS) -f filelist.f
	vsim -c -do "run -all; quit -f" tb_smoke +UVM_TESTNAME=$(TEST)
else ifeq ($(SIMULATOR),xcelium)
	xrun $(XCELIUM_FLAGS) -f filelist.f +UVM_TESTNAME=$(TEST)
endif

clean:
	rm -rf simv simv.daidir csrc work transcript *.log *.vpd *.fsdb ucli.key xcelium.d xrun.history xrun.log
