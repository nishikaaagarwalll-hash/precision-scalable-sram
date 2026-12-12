* Top-level column: precharge + 6T cell + write driver + sense amplifier
* Sequence: WRITE 1 -> READ -> WRITE 0 -> READ  (20 ns per cycle, VDD = 1 V)
.include cells.sp
.param cbl=100f
* separate supplies so the energy of each block can be measured
Vcell vddc 0 1.0
Vpc   vddp 0 1.0
Vsa   vdds 0 1.0
Vwd   vddw 0 1.0

* bitline load: 128-row column (cell junctions + wire) modelled as 100 fF per line (~0.8 fF per cell)
Cbl  bl  0 {cbl}
Cblb blb 0 {cbl}

Xpc  preb bl blb vddp precharge
* selected column: local (segment) wordline LWL1 = AND(WL, SEG_EN1), SEG_EN1 = 1
Vlw1  vddl1 0 1.0
Ven1  segen1 0 1.0
Xlw1 wl segen1 lwl1n vddl1 0 nand2
Xli1 lwl1n lwl1 vddl1 0 inv
Xc   lwl1 bl blb q qb vddc 0 sram6t
Xwd  we d bl blb vddw 0 writedrv
Xsa  bl blb sae out outb dout vdds 0 senseamp
* ---- column in ANOTHER 8-column segment (segment not selected) ----
* divided wordline: its local wordline LWL2 = AND(WL, SEG_EN2) stays low (SEG_EN2 = 0),
* so its bitlines do not discharge and its sense amp stays off
Vpc2  vddp2 0 1.0
Vcl2  vddc2 0 1.0
Vlw2  vddl2 0 1.0
Ven2  segen2 0 0
Cbl2  bl2  0 {cbl}
Cblb2 blb2 0 {cbl}
Xlw2 wl segen2 lwl2n vddl2 0 nand2
Xli2 lwl2n lwl2 vddl2 0 inv
Xpc2 preb bl2 blb2 vddp2 precharge
Xc2  lwl2 bl2 blb2 q2 qb2 vddc2 0 sram6t
.ic v(q2)=0 v(qb2)=1
Cout  out  0 2f
Coutb outb 0 2f

* control timing (tr = tf = 50 ps)
*            precharge low (active) 0-4 ns of every cycle
Vpre preb 0 PULSE(0 1 4n 50p 50p 15.9n 20n)
*            wordline: 1.5 ns pulse in write cycles, 0.25 ns pulse in read cycles (closed when SAE fires)
Vwl  wl   0 PWL(0 0 5n 0 5.05n 1 6.5n 1 6.55n 0 25n 0 25.05n 1 25.25n 1 25.3n 0
+                 45n 0 45.05n 1 46.5n 1 46.55n 0 65n 0 65.05n 1 65.25n 1 65.3n 0)
*            sense-amp enable only in read cycles (1 and 3): held until the next precharge
Vsae sae  0 PWL(0 0 25.25n 0 25.3n 1 39.9n 1 39.95n 0 65.25n 0 65.3n 1 79.9n 1 79.95n 0)
*            write enable only in write cycles (0 and 2)
Vwe  we   0 PWL(0 0 4.5n 0 4.55n 1 6.5n 1 6.55n 0 44.5n 0 44.55n 1 46.5n 1 46.55n 0)
*            data: 1 for first write, 0 for second
Vd   d    0 PWL(0 1 39n 1 39.05n 0)

.ic v(q)=0 v(qb)=1 v(xsa.dout)=0 v(xsa.doutb)=1
.tran 5p 80n

.control
set wr_singlescale
set wr_vecnames
run
wrdata ../results/read_write.dat v(preb) v(lwl1) v(we) v(sae) v(bl) v(blb) v(q) v(qb) v(out) v(outb) v(dout)
* --- write: local WL rise -> Q crosses 0.5 V
meas tran t_write1 TRIG v(lwl1) VAL=0.5 RISE=1 TARG v(q) VAL=0.5 RISE=1
meas tran t_write0 TRIG v(lwl1) VAL=0.5 RISE=3 TARG v(q) VAL=0.5 FALL=1
* --- read 1 (cycle 1): bitline differential when SAE fires, SAE -> OUT delay, WL -> OUT delay
meas tran bl_at_sae1 FIND v(bl) AT=25.25n
meas tran blb_at_sae1 FIND v(blb) AT=25.25n
meas tran t_sae_out1 TRIG v(sae) VAL=0.5 RISE=1 TARG v(out) VAL=0.5 RISE=1
meas tran t_wl_out1 TRIG v(wl) VAL=0.5 RISE=2 TARG v(out) VAL=0.5 RISE=1
meas tran dout_after_read1 FIND v(dout) AT=39n
meas tran out_hi1 FIND v(out) AT=30n
* --- read 0 (cycle 3)
meas tran bl_at_sae0 FIND v(bl) AT=65.25n
meas tran blb_at_sae0 FIND v(blb) AT=65.25n
meas tran t_sae_outb0 TRIG v(sae) VAL=0.5 RISE=2 TARG v(outb) VAL=0.5 RISE=1
meas tran dout_after_read0 FIND v(dout) AT=79n
meas tran outb_hi0 FIND v(outb) AT=70n
meas tran blb_min_read1 MIN v(blb) FROM=25n TO=40n
* --- energy per read cycle of one column (bitline restore happens in the NEXT precharge)
*     read cycle 1 = 20-40 ns, its bitline restore = 40-44 ns precharge
meas tran e_pc_read INTEG i(Vpc) FROM=40n TO=45n
meas tran e_sa_read INTEG i(Vsa) FROM=20n TO=40n
meas tran e_cell_read INTEG i(Vcell) FROM=20n TO=40n
meas tran e_lwl_read INTEG i(Vlw1) FROM=20n TO=40n
* unselected column: energy over read cycle 1 incl. its next precharge (20-45 ns)
meas tran e_unsel_pc INTEG i(Vpc2) FROM=20n TO=45n
meas tran e_unsel_cell INTEG i(Vcl2) FROM=20n TO=45n
meas tran e_unsel_lwl INTEG i(Vlw2) FROM=20n TO=45n
meas tran unsel_bl_min MIN v(bl2) FROM=25n TO=27n
meas tran q2_after FIND v(q2) AT=79n
meas tran e_pc_write INTEG i(Vpc) FROM=20n TO=25n
meas tran e_wd_write INTEG i(Vwd) FROM=0n TO=20n
.endc
.end
