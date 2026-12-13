###################################################################
#
# Xilinx Vivado FPGA Makefile
#
# Copyright (c) 2016 Alex Forencich
# Adapted for mini_dma: globs that match nothing are skipped,
# UVM simulation settings, Vivado found without a sourced shell.
#
###################################################################
#
# Parameters:
# FPGA_TOP     - Top module name
# FPGA_PART    - FPGA part (e.g. xc7a100tcsg324-1)
# SYN_FILES    - space-separated list of source files
# XDC_FILES    - space-separated list of timing constraint files
# XCI_FILES    - space-separated list of IP XCI files
# IP_TCL_FILES - space-separated list of IP Tcl scripts
# SIM_FILES    - space-separated list of simulation (UVM) files
# SIM_TOP      - simulation top module (optional)
#
###################################################################

SHELL = /bin/bash

# Use vivado from PATH, otherwise source the default install's settings script
VIVADO_SETTINGS ?= $(HOME)/tools/Xilinx/2026.2/Vivado/settings64.sh
ifeq ($(shell command -v vivado),)
  VIVADO = source $(VIVADO_SETTINGS) > /dev/null && vivado
else
  VIVADO = vivado
endif

# phony targets
.PHONY: vivado project tmpclean clean distclean

# prevent make from deleting intermediate files and reports
.PRECIOUS: %.xpr %.bit %.mcs %.prm
.SECONDARY:

CONFIG ?= config.mk
-include ../$(CONFIG)

# Paths relative to prj/; patterns that match no file are dropped
SYN_FILES_REL    = $(wildcard $(patsubst %, ../%, $(SYN_FILES)))
XDC_FILES_REL    = $(wildcard $(patsubst %, ../%, $(XDC_FILES)))
XCI_FILES_REL    = $(wildcard $(patsubst %, ../%, $(XCI_FILES)))
IP_TCL_FILES_REL = $(wildcard $(patsubst %, ../%, $(IP_TCL_FILES)))
SIM_FILES_REL    = $(wildcard $(patsubst %, ../%, $(SIM_FILES)))
SIM_INC_DIRS     = $(sort $(abspath $(dir $(SIM_FILES_REL))))

###################################################################
# Main Targets
#
# vivado:    create the project (if needed) and open it in the GUI
# project:   create the project only
# clean:     remove output files and project files
###################################################################

vivado: $(FPGA_TOP).xpr
	$(VIVADO) $(FPGA_TOP).xpr

project: $(FPGA_TOP).xpr

tmpclean:
	-rm -rf *.log *.jou *.cache *.gen *.hbs *.hw *.ip_user_files *.runs *.xpr *.html *.xml *.sim *.srcs *.str .Xil defines.v
	-rm -rf create_project.tcl run_synth.tcl run_impl.tcl generate_bit.tcl

clean: tmpclean
	-rm -rf *.bit program.tcl generate_mcs.tcl *.mcs *.prm flash.tcl

distclean: clean
	-rm -rf rev

###################################################################
# Target implementations
###################################################################

# Vivado project file
%.xpr: Makefile $(XCI_FILES_REL) $(IP_TCL_FILES_REL)
	rm -rf defines.v
	touch defines.v
	for x in $(DEFS); do echo '`define' $$x >> defines.v; done
	echo "create_project -force -part $(FPGA_PART) $*" > create_project.tcl
	echo "add_files -fileset sources_1 defines.v" >> create_project.tcl
	for x in $(SYN_FILES_REL); do echo "add_files -fileset sources_1 $$x" >> create_project.tcl; done
	for x in $(XDC_FILES_REL); do echo "add_files -fileset constrs_1 $$x" >> create_project.tcl; done
	for x in $(SIM_FILES_REL); do echo "add_files -fileset sim_1 $$x" >> create_project.tcl; done
	echo "set_property include_dirs {$(SIM_INC_DIRS)} [get_filesets sim_1]" >> create_project.tcl
	echo "set_property -name {xsim.compile.xvlog.more_options} -value {-L uvm} -objects [get_filesets sim_1]" >> create_project.tcl
	echo "set_property -name {xsim.elaborate.xelab.more_options} -value {-L uvm} -objects [get_filesets sim_1]" >> create_project.tcl
	echo "set_property -name {xsim.simulate.runtime} -value {all} -objects [get_filesets sim_1]" >> create_project.tcl
	$(if $(SIM_TOP),echo "set_property top $(SIM_TOP) [get_filesets sim_1]" >> create_project.tcl)
	for x in $(XCI_FILES_REL); do echo "import_ip $$x" >> create_project.tcl; done
	for x in $(IP_TCL_FILES_REL); do echo "source $$x" >> create_project.tcl; done
	echo "exit" >> create_project.tcl
	$(VIVADO) -nojournal -nolog -mode batch -source create_project.tcl
