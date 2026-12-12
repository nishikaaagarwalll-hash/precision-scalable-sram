* Precharge + equaliser: restore a fully discharged bitline (100 fF) to VDD
.include cells.sp
Vdd vdd 0 1.0
Cbl  bl  0 100f
Cblb blb 0 100f
Xpc preb bl blb vdd precharge
* PREB active-low from 1 ns to 5 ns
Vpre preb 0 PWL(0 1 1n 1 1.05n 0 5n 0 5.05n 1)
.ic v(bl)=0 v(blb)=1
.tran 2p 6n
.control
set wr_singlescale
set wr_vecnames
run
wrdata ../results/precharge.dat v(preb) v(bl) v(blb)
* time for BL to reach 95 % of VDD and for |BL-BLB| < 10 mV
meas tran t_pc_95 TRIG v(preb) VAL=0.5 FALL=1 TARG v(bl) VAL=0.95 RISE=1
let dbl = v(blb) - v(bl)
meas tran t_eq_10mv TRIG v(preb) VAL=0.5 FALL=1 TARG dbl VAL=0.01 FALL=1
.endc
.end
