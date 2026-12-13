# FPGA settings
FPGA_PART = xc7a100tcsg324-1
FPGA_TOP = top_module

# Files for synthesis
SYN_FILES += src/rtl/*.sv
SYN_FILES += src/rtl/*.v

# XDC files
XDC_FILES += src/xdc/*.xdc

# IP (one Tcl script per IP)
IP_TCL_FILES += src/ip/*.tcl

# Simulation files (UVM testbench); every folder becomes an include dir
SIM_FILES += src/tb/*.sv src/tb/*.svh
SIM_FILES += src/tb/*/*.sv src/tb/*/*.svh
# SIM_TOP = tb_top

include vivado.mk
