#!/bin/zsh -l
# Run the NEURON key-case testbench on ../../NEURON.pex.netlist at VDD = 0.9 V.
cd ${0:A:h}
module load synopsys/hspice/2026.03 >/dev/null 2>&1
hspice -i neuron_key_tb.sp -o neuron_key_tb > hspice.out 2>&1 || { tail hspice.out; exit 1; }
python3 check.py neuron_key_tb.mt0.csv | tee report.txt
