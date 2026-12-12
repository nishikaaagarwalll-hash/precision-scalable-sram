* Hierarchical 4:16 row decoder: two 2:4 predecoders + NAND2/INV final stage + WL drivers
* Each wordline drives 25 fF (64 cells x 2 access-transistor gates + wire)
.include cells.sp
Vdd vdd 0 1.0
Vdec vddd 0 1.0
* address counts 0..15, 4 ns per address; EN high after 1 ns
Va0 a0 0 PULSE(0 1 4n 50p 50p 3.95n 8n)
Va1 a1 0 PULSE(0 1 8n 50p 50p 7.95n 16n)
Va2 a2 0 PULSE(0 1 16n 50p 50p 15.95n 32n)
Va3 a3 0 PULSE(0 1 32n 50p 50p 31.95n 64n)
Ven en 0 PWL(0 0 1n 0 1.05n 1)

* predecoders
Xp0 a0 a1 en p0 p1 p2 p3 vddd 0 dec2to4
Xp1 a2 a3 en q0 q1 q2 q3 vddd 0 dec2to4

* final decode: WL(4j+i) = AND(p_i, q_j), WL driver sized for 25 fF
.subckt rowdrv p q wl vdd vss
Xn p q y vdd vss nand2
Xi y wl vdd vss inv wn=600n wp=1200n
Cwl wl vss 25f
.ends rowdrv
Xw0  p0 q0 wl0  vddd 0 rowdrv
Xw1  p1 q0 wl1  vddd 0 rowdrv
Xw2  p2 q0 wl2  vddd 0 rowdrv
Xw3  p3 q0 wl3  vddd 0 rowdrv
Xw4  p0 q1 wl4  vddd 0 rowdrv
Xw5  p1 q1 wl5  vddd 0 rowdrv
Xw6  p2 q1 wl6  vddd 0 rowdrv
Xw7  p3 q1 wl7  vddd 0 rowdrv
Xw8  p0 q2 wl8  vddd 0 rowdrv
Xw9  p1 q2 wl9  vddd 0 rowdrv
Xw10 p2 q2 wl10 vddd 0 rowdrv
Xw11 p3 q2 wl11 vddd 0 rowdrv
Xw12 p0 q3 wl12 vddd 0 rowdrv
Xw13 p1 q3 wl13 vddd 0 rowdrv
Xw14 p2 q3 wl14 vddd 0 rowdrv
Xw15 p3 q3 wl15 vddd 0 rowdrv

.tran 5p 65n
.control
set wr_singlescale
set wr_vecnames
run
wrdata ../results/decoder.dat v(a0) v(a1) v(a2) v(a3) v(en) v(wl0) v(wl1) v(wl2) v(wl3) v(wl4) v(wl5) v(wl6) v(wl7) v(wl8) v(wl9) v(wl10) v(wl11) v(wl12) v(wl13) v(wl14) v(wl15)
* address 0 -> 1 transition at 4 ns: WL1 rise delay, WL0 fall delay
meas tran t_dec_rise TRIG v(a0) VAL=0.5 RISE=1 TARG v(wl1) VAL=0.5 RISE=1
meas tran t_dec_fall TRIG v(a0) VAL=0.5 RISE=1 TARG v(wl0) VAL=0.5 FALL=1
* worst case: address 7 -> 8 (all four bits change) at 32 ns
meas tran t_dec_7to8 TRIG v(a3) VAL=0.5 RISE=1 TARG v(wl8) VAL=0.5 RISE=1
* energy for 15 address changes (4 ns .. 64 ns)
meas tran e_dec INTEG i(Vdec) FROM=3n TO=64n
.endc
.end
