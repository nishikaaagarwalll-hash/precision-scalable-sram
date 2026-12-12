* Sense amplifier: resolve a small bitline differential (BL = 1 V, BLB = 1 V - dV)
.include cells.sp
.param dv=0.1
Vdd vdd 0 1.0
Vbl  bl  0 1.0
Vblb blb 0 {1.0-dv}
Vsae sae 0 PWL(0 0 1n 0 1.05n 1 4n 1 4.05n 0)
Xsa bl blb sae out outb dout vdd 0 senseamp
Cout  out  0 2f
Coutb outb 0 2f
.tran 2p 5n
.control
set wr_singlescale
set wr_vecnames
run
wrdata ../results/senseamp_100mV.dat v(sae) v(bl) v(blb) v(xsa.s) v(xsa.sb) v(out) v(outb)
meas tran t_sa TRIG v(sae) VAL=0.5 RISE=1 TARG v(out) VAL=0.5 RISE=1
foreach d 0.05 0.025 0.01 -0.01 -0.1
  let vb = 1 - $d
  alter Vblb dc=vb
  tran 2p 5n
  meas tran out_at_3n FIND v(out) AT=3n
  meas tran outb_at_3n FIND v(outb) AT=3n
  echo "dV = $d V"
end
.endc
.end
