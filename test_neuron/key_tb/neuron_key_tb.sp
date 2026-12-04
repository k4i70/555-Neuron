* NEURON key-case functional testbench (HSPICE), VDD = 0.9 V
* DUT : ../../NEURON.pex.netlist  (post-layout Calibre xACT, UNOPTIMIZED neuron)
* Function: Z = ReLU(B + WA*XA + WB*XB), Z in 0..3 as unsigned binary Z1Z0
* Operand encoding (sign-magnitude ternary, <op>1 = sign, <op>0 = magnitude):
*     0 -> 00     +1 -> 01     -1 -> 11
* Inputs come from key_vectors.vec (one vector / 500 ps), through 2 INV stages
* (realistic slews), outputs each drive an FO4 load (4x INV, 3-fin PMOS / 2-fin NMOS).
*
* case           B  WA XA WB XB   sum  expected Z1Z0  purpose
* ALL_ZERO       0  0  0  0  0     0   00  reset / all zero
* BIAS_POS      +1  0  0  0  0    +1   01  bias passes through
* BIAS_NEG      -1  0  0  0  0    -1   00  ReLU clamps negative
* ZERO_WEIGHT    0  0 +1  0 +1     0   00  zero weights block inputs
* ONE_PRODUCT    0 +1 +1  0 -1    +1   01  one product, other ignored (WB=0)
* NEG_TIMES_NEG  0 -1 -1 +1 +1    +2   10  (-1)(-1) = +1 sign handling
* MAX_OUT       +1 +1 +1 -1 -1    +3   11  maximum output
* MIN_SUM       -1 +1 -1 -1 +1    -3   00  minimum sum, every input toggles, Z 11->00
* CANCEL        +1 +1 -1  0  0     0   00  exact cancellation
* ZERO_TO_MAX   +1 +1 +1 -1 -1    +3   11  Z 00->11 swing
* Z0F_SETUP     +1 -1  0 +1  0    +1   01  setup
* Z0_FALL       +1 -1 -1 +1  0    +2   10  XA 0->-1: WORST CASE (Z0 fall, critical path
*                                           NAND2 -> MAJI5M -> OAI32, 62.1 ps in exhaustive run)
* Z0R_SETUP      0 -1  0 +1 -1    -1   00  setup
* Z0_RISE        0 -1  0 -1 -1    +1   01  WB +1->-1: worst Z0 rise (60.2 ps)
* Z1R_SETUP     +1 -1  0 -1  0    +1   01  setup
* Z1_RISE       +1 -1 -1 -1  0    +2   10  XA 0->-1: worst Z1 rise (56.6 ps)
* Z1_FALL       +1 -1  0 -1  0    +1   01  XA -1->0: Z1 fall
*
.option post=1 probe ingold=2 measform=3
.include "/srv/auto/apps/asap7pdk/2022-fixed/asap7PDK_r1p7/models/hspice/7nm_TT_160803.pm"
.include "../../NEURON.pex.netlist"

* input driver INV (schematic INV from NEURON_cur.cdl, 3n/3p)
.SUBCKT TB_INV IN OUT VDD VSS
MM0 OUT IN VSS VSS nmos_rvt w=81.0n l=20n nfin=3
MM1 OUT IN VDD VDD pmos_rvt w=81.0n l=20n nfin=3
.ENDS

vdd VDD 0 0.9
vss VSS 0 0

* input vectors -> src_<pin>
.vec "key_vectors.vec"
xd1_B0 B0_src mid_B0 VDD VSS TB_INV
xd2_B0 mid_B0 B0 VDD VSS TB_INV
xd1_B1 B1_src mid_B1 VDD VSS TB_INV
xd2_B1 mid_B1 B1 VDD VSS TB_INV
xd1_WA0 WA0_src mid_WA0 VDD VSS TB_INV
xd2_WA0 mid_WA0 WA0 VDD VSS TB_INV
xd1_WA1 WA1_src mid_WA1 VDD VSS TB_INV
xd2_WA1 mid_WA1 WA1 VDD VSS TB_INV
xd1_WB0 WB0_src mid_WB0 VDD VSS TB_INV
xd2_WB0 mid_WB0 WB0 VDD VSS TB_INV
xd1_WB1 WB1_src mid_WB1 VDD VSS TB_INV
xd2_WB1 mid_WB1 WB1 VDD VSS TB_INV
xd1_XA0 XA0_src mid_XA0 VDD VSS TB_INV
xd2_XA0 mid_XA0 XA0 VDD VSS TB_INV
xd1_XA1 XA1_src mid_XA1 VDD VSS TB_INV
xd2_XA1 mid_XA1 XA1 VDD VSS TB_INV
xd1_XB0 XB0_src mid_XB0 VDD VSS TB_INV
xd2_XB0 mid_XB0 XB0 VDD VSS TB_INV
xd1_XB1 XB1_src mid_XB1 VDD VSS TB_INV
xd2_XB1 mid_XB1 XB1 VDD VSS TB_INV

* DUT (PEX port order)
xdut VSS VDD XA1 XA0 WA1 WA0 WB1 XB1 XB0 WB0 B1 B0 Z0 Z1 Z2 NEURON
* FO4 load on each output: 4x schematic-level INV (PMOS 3 fins, NMOS 2 fins),
* plain nmos_rvt/pmos_rvt devices, no extracted parasitics
.SUBCKT TB_LOAD IN OUT VDD VSS
MM0 OUT IN VSS VSS nmos_rvt w=54.0n l=20n nfin=2
MM1 OUT IN VDD VDD pmos_rvt w=81.0n l=20n nfin=3
.ENDS
xl0_Z0 Z0 lo0_Z0 VDD VSS TB_LOAD
xl1_Z0 Z0 lo1_Z0 VDD VSS TB_LOAD
xl2_Z0 Z0 lo2_Z0 VDD VSS TB_LOAD
xl3_Z0 Z0 lo3_Z0 VDD VSS TB_LOAD
xl0_Z1 Z1 lo0_Z1 VDD VSS TB_LOAD
xl1_Z1 Z1 lo1_Z1 VDD VSS TB_LOAD
xl2_Z1 Z1 lo2_Z1 VDD VSS TB_LOAD
xl3_Z1 Z1 lo3_Z1 VDD VSS TB_LOAD

.probe tran v(B1) v(B0) v(WA1) v(WA0) v(XA1) v(XA0) v(WB1) v(WB0) v(XB1) v(XB0) v(Z1) v(Z0)

* ---- output levels, sampled 10 ps before the next vector ----
.meas tran z0_ALL_ZERO   find v(z0) at=490p
.meas tran z1_ALL_ZERO   find v(z1) at=490p
.meas tran z0_BIAS_POS   find v(z0) at=990p
.meas tran z1_BIAS_POS   find v(z1) at=990p
.meas tran z0_BIAS_NEG   find v(z0) at=1490p
.meas tran z1_BIAS_NEG   find v(z1) at=1490p
.meas tran z0_ZERO_WEIGHT   find v(z0) at=1990p
.meas tran z1_ZERO_WEIGHT   find v(z1) at=1990p
.meas tran z0_ONE_PRODUCT   find v(z0) at=2490p
.meas tran z1_ONE_PRODUCT   find v(z1) at=2490p
.meas tran z0_NEG_TIMES_NEG   find v(z0) at=2990p
.meas tran z1_NEG_TIMES_NEG   find v(z1) at=2990p
.meas tran z0_MAX_OUT   find v(z0) at=3490p
.meas tran z1_MAX_OUT   find v(z1) at=3490p
.meas tran z0_MIN_SUM   find v(z0) at=3990p
.meas tran z1_MIN_SUM   find v(z1) at=3990p
.meas tran z0_CANCEL   find v(z0) at=4490p
.meas tran z1_CANCEL   find v(z1) at=4490p
.meas tran z0_ZERO_TO_MAX   find v(z0) at=4990p
.meas tran z1_ZERO_TO_MAX   find v(z1) at=4990p
.meas tran z0_Z0F_SETUP  find v(z0) at=5490p
.meas tran z1_Z0F_SETUP  find v(z1) at=5490p
.meas tran z0_Z0_FALL  find v(z0) at=5990p
.meas tran z1_Z0_FALL  find v(z1) at=5990p
.meas tran z0_Z0R_SETUP  find v(z0) at=6490p
.meas tran z1_Z0R_SETUP  find v(z1) at=6490p
.meas tran z0_Z0_RISE  find v(z0) at=6990p
.meas tran z1_Z0_RISE  find v(z1) at=6990p
.meas tran z0_Z1R_SETUP  find v(z0) at=7490p
.meas tran z1_Z1R_SETUP  find v(z1) at=7490p
.meas tran z0_Z1_RISE  find v(z0) at=7990p
.meas tran z1_Z1_RISE  find v(z1) at=7990p
.meas tran z0_Z1_FALL  find v(z0) at=8490p
.meas tran z1_Z1_FALL  find v(z1) at=8490p

* ---- propagation delays (DUT input pin 50% -> output 50%) ----
* worst case: Z0_FALL, XA0 rises at ~5.5 ns
.meas tran tpd_z0_fall trig v(xa0) val=0.45 td=5400p rise=1 targ v(z0) val=0.45 td=5400p fall=1
.meas tran tpd_z0_fall_z1rise trig v(xa0) val=0.45 td=5400p rise=1 targ v(z1) val=0.45 td=5400p rise=1
.meas tran tpd_z0_rise trig v(wb1) val=0.45 td=6400p rise=1 targ v(z0) val=0.45 td=6400p rise=1
.meas tran tpd_z1_rise trig v(xa0) val=0.45 td=7400p rise=1 targ v(z1) val=0.45 td=7400p rise=1
.meas tran tpd_z1_rise_z0fall trig v(xa0) val=0.45 td=7400p rise=1 targ v(z0) val=0.45 td=7400p fall=1
.meas tran tpd_z1_fall trig v(xa0) val=0.45 td=7900p fall=1 targ v(z1) val=0.45 td=7900p fall=1
.meas tran tpd_z1_fall_z0rise trig v(xa0) val=0.45 td=7900p fall=1 targ v(z0) val=0.45 td=7900p rise=1

.tran 1p 8500p
.end
