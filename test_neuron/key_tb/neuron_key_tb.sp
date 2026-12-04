* NEURON key-case functional testbench (HSPICE), VDD = 0.9 V
* DUT : ../../NEURON.pex.netlist  (post-layout Calibre xACT, UNOPTIMIZED neuron)
* Function: Z = ReLU(B + WA*XA + WB*XB), Z in 0..3 as unsigned binary Z1Z0
* Operand encoding (sign-magnitude ternary, <op>1 = sign, <op>0 = magnitude):
*     0 -> 00     +1 -> 01     -1 -> 11
* Inputs come from key_vectors.vec (one vector / 500 ps), through 2 INV stages
* (realistic slews), outputs each drive an FO4 inverter load.
*
* case  B  WA XA WB XB   sum  expected Z1Z0  purpose
* C0    0  0  0  0  0     0   00  reset / all zero
* C1   +1  0  0  0  0    +1   01  bias passes through
* C2   -1  0  0  0  0    -1   00  ReLU clamps negative
* C3    0  0 +1  0 +1     0   00  zero weights block inputs
* C4    0 +1 +1  0 -1    +1   01  one product, other ignored (WB=0)
* C5    0 -1 -1 +1 +1    +2   10  (-1)(-1) = +1 sign handling
* C6   +1 +1 +1 -1 -1    +3   11  maximum output
* C7   -1 +1 -1 -1 +1    -3   00  minimum sum, every input toggles, Z 11->00
* C8   +1 +1 -1  0  0     0   00  exact cancellation
* C9   +1 +1 +1 -1 -1    +3   11  Z 00->11 swing
* W1a  +1 -1  0 +1  0    +1   01  setup
* W1b  +1 -1 -1 +1  0    +2   10  XA 0->-1: WORST CASE (Z0 fall, critical path
*                                  NAND2 -> MAJI5M -> OAI32, 63.6 ps in exhaustive run)
* W2a   0 -1  0 +1 -1    -1   00  setup
* W2b   0 -1  0 -1 -1    +1   01  WB +1->-1: worst Z0 rise (62.6 ps)
* W3a  +1 -1  0 -1  0    +1   01  setup
* W3b  +1 -1 -1 -1  0    +2   10  XA 0->-1: worst Z1 rise (58.1 ps)
* W3c  +1 -1  0 -1  0    +1   01  XA -1->0: Z1 fall
*
.option post=1 probe ingold=2 measform=3
.include "/srv/auto/apps/asap7pdk/2022-fixed/asap7PDK_r1p7/models/hspice/7nm_TT_160803.pm"
.include "../../NEURON.pex.netlist"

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
* FO4 load on each output
xl0_Z0 Z0 lo0_Z0 VDD VSS TB_INV
xl1_Z0 Z0 lo1_Z0 VDD VSS TB_INV
xl2_Z0 Z0 lo2_Z0 VDD VSS TB_INV
xl3_Z0 Z0 lo3_Z0 VDD VSS TB_INV
xl0_Z1 Z1 lo0_Z1 VDD VSS TB_INV
xl1_Z1 Z1 lo1_Z1 VDD VSS TB_INV
xl2_Z1 Z1 lo2_Z1 VDD VSS TB_INV
xl3_Z1 Z1 lo3_Z1 VDD VSS TB_INV

.probe tran v(B1) v(B0) v(WA1) v(WA0) v(XA1) v(XA0) v(WB1) v(WB0) v(XB1) v(XB0) v(Z1) v(Z0)

* ---- output levels, sampled 10 ps before the next vector ----
.meas tran z0_C0   find v(z0) at=490p
.meas tran z1_C0   find v(z1) at=490p
.meas tran z0_C1   find v(z0) at=990p
.meas tran z1_C1   find v(z1) at=990p
.meas tran z0_C2   find v(z0) at=1490p
.meas tran z1_C2   find v(z1) at=1490p
.meas tran z0_C3   find v(z0) at=1990p
.meas tran z1_C3   find v(z1) at=1990p
.meas tran z0_C4   find v(z0) at=2490p
.meas tran z1_C4   find v(z1) at=2490p
.meas tran z0_C5   find v(z0) at=2990p
.meas tran z1_C5   find v(z1) at=2990p
.meas tran z0_C6   find v(z0) at=3490p
.meas tran z1_C6   find v(z1) at=3490p
.meas tran z0_C7   find v(z0) at=3990p
.meas tran z1_C7   find v(z1) at=3990p
.meas tran z0_C8   find v(z0) at=4490p
.meas tran z1_C8   find v(z1) at=4490p
.meas tran z0_C9   find v(z0) at=4990p
.meas tran z1_C9   find v(z1) at=4990p
.meas tran z0_W1a  find v(z0) at=5490p
.meas tran z1_W1a  find v(z1) at=5490p
.meas tran z0_W1b  find v(z0) at=5990p
.meas tran z1_W1b  find v(z1) at=5990p
.meas tran z0_W2a  find v(z0) at=6490p
.meas tran z1_W2a  find v(z1) at=6490p
.meas tran z0_W2b  find v(z0) at=6990p
.meas tran z1_W2b  find v(z1) at=6990p
.meas tran z0_W3a  find v(z0) at=7490p
.meas tran z1_W3a  find v(z1) at=7490p
.meas tran z0_W3b  find v(z0) at=7990p
.meas tran z1_W3b  find v(z1) at=7990p
.meas tran z0_W3c  find v(z0) at=8490p
.meas tran z1_W3c  find v(z1) at=8490p

* ---- propagation delays (DUT input pin 50% -> output 50%) ----
* worst case: W1b, XA0 rises at ~5.5 ns
.meas tran tpd_W1b_Z0fall trig v(xa0) val=0.45 td=5400p rise=1 targ v(z0) val=0.45 td=5400p fall=1
.meas tran tpd_W1b_Z1rise trig v(xa0) val=0.45 td=5400p rise=1 targ v(z1) val=0.45 td=5400p rise=1
.meas tran tpd_W2b_Z0rise trig v(wb1) val=0.45 td=6400p rise=1 targ v(z0) val=0.45 td=6400p rise=1
.meas tran tpd_W3b_Z1rise trig v(xa0) val=0.45 td=7400p rise=1 targ v(z1) val=0.45 td=7400p rise=1
.meas tran tpd_W3b_Z0fall trig v(xa0) val=0.45 td=7400p rise=1 targ v(z0) val=0.45 td=7400p fall=1
.meas tran tpd_W3c_Z1fall trig v(xa0) val=0.45 td=7900p fall=1 targ v(z1) val=0.45 td=7900p fall=1
.meas tran tpd_W3c_Z0rise trig v(xa0) val=0.45 td=7900p fall=1 targ v(z0) val=0.45 td=7900p rise=1

.tran 1p 8500p
.end
