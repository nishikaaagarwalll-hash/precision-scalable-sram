* ============================================================
* Shared subcircuits - Precision-Scalable SRAM (90 nm PTM, VDD = 1 V)
* L = 100 nm for all devices
* ============================================================
.include ../models/ptm90.lib

* ---------- static CMOS gates ----------
.subckt inv a y vdd vss wn=200n wp=400n
Mp y a vdd vdd pmos90 W={wp} L=100n
Mn y a vss vss nmos90 W={wn} L=100n
.ends inv

.subckt nand2 a b y vdd vss
Mp1 y a vdd vdd pmos90 W=400n L=100n
Mp2 y b vdd vdd pmos90 W=400n L=100n
Mn1 y a n1  vss nmos90 W=400n L=100n
Mn2 n1 b vss vss nmos90 W=400n L=100n
.ends nand2

.subckt nand3 a b c y vdd vss
Mp1 y a vdd vdd pmos90 W=400n L=100n
Mp2 y b vdd vdd pmos90 W=400n L=100n
Mp3 y c vdd vdd pmos90 W=400n L=100n
Mn1 y a n1  vss nmos90 W=600n L=100n
Mn2 n1 b n2 vss nmos90 W=600n L=100n
Mn3 n2 c vss vss nmos90 W=600n L=100n
.ends nand3

* ---------- 6T SRAM cell ----------
* PU = 120n, PD = 400n, AX = 150n  -> cell ratio (PD/AX) = 2.67, pull-up ratio (PU/AX) = 0.8
.subckt sram6t wl bl blb q qb vdd vss
Mpu1 q  qb vdd vdd pmos90 W=120n L=100n
Mpd1 q  qb vss vss nmos90 W=400n L=100n
Mpu2 qb q  vdd vdd pmos90 W=120n L=100n
Mpd2 qb q  vss vss nmos90 W=400n L=100n
Max1 bl  wl q  vss nmos90 W=150n L=100n
Max2 blb wl qb vss nmos90 W=150n L=100n
.ends sram6t

* ---------- PMOS precharge + equaliser (active-low PREB) ----------
.subckt precharge preb bl blb vdd
Mp1 bl  preb vdd vdd pmos90 W=500n L=100n
Mp2 blb preb vdd vdd pmos90 W=500n L=100n
Meq bl  preb blb vdd pmos90 W=250n L=100n
.ends precharge

* ---------- latch-type sense amplifier with PMOS isolation ----------
* SAE low : isolation PMOS on, latch nodes s/sb track BL/BLB, tail off, OUT = OUTB = 0
* SAE high: bitlines isolated, tail on, latch regenerates; OUT/OUTB give a full-swing pulse
* An SR latch (DOUT) holds the read value until the next read.
.subckt senseamp bl blb sae out outb dout vdd vss
Mi1  s  sae bl  vdd pmos90 W=400n L=100n
Mi2  sb sae blb vdd pmos90 W=400n L=100n
Mp1  s  sb vdd vdd pmos90 W=200n L=100n
Mp2  sb s  vdd vdd pmos90 W=200n L=100n
Mn1  s  sb tail vss nmos90 W=400n L=100n
Mn2  sb s  tail vss nmos90 W=400n L=100n
Mt   tail sae vss vss nmos90 W=600n L=100n
Xse  sae saeb vdd vss inv
* OUT = NOR(sb, SAEB) follows the stored bit Q (BL side); OUTB = NOR(s, SAEB)
Xo1  sb saeb out  vdd vss nor2
Xo2  s  saeb outb vdd vss nor2
* output data latch (SR NOR latch: set by OUT, reset by OUTB)
Xl1  outb doutb dout  vdd vss nor2
Xl2  out  dout  doutb vdd vss nor2
.ends senseamp

.subckt nor2 a b y vdd vss
Mp1 n1 a vdd vdd pmos90 W=800n L=100n
Mp2 y  b n1  vdd pmos90 W=800n L=100n
Mn1 y  a vss vss nmos90 W=200n L=100n
Mn2 y  b vss vss nmos90 W=200n L=100n
.ends nor2

* ---------- write driver ----------
* WE high: D=1 pulls BLB low, D=0 pulls BL low
.subckt writedrv we d bl blb vdd vss
Xdi d db vdd vss inv
Mn1 bl  we n1 vss nmos90 W=800n L=100n
Mn2 n1  db vss vss nmos90 W=800n L=100n
Mn3 blb we n2 vss nmos90 W=800n L=100n
Mn4 n2  d  vss vss nmos90 W=800n L=100n
.ends writedrv

* ---------- 2:4 decoder with enable (building block of the predecoder) ----------
.subckt dec2to4 a0 a1 en d0 d1 d2 d3 vdd vss
Xi0 a0 a0b vdd vss inv
Xi1 a1 a1b vdd vss inv
Xn0 a0b a1b en y0 vdd vss nand3
Xn1 a0  a1b en y1 vdd vss nand3
Xn2 a0b a1  en y2 vdd vss nand3
Xn3 a0  a1  en y3 vdd vss nand3
Xo0 y0 d0 vdd vss inv wn=300n wp=600n
Xo1 y1 d1 vdd vss inv wn=300n wp=600n
Xo2 y2 d2 vdd vss inv wn=300n wp=600n
Xo3 y3 d3 vdd vss inv wn=300n wp=600n
.ends dec2to4
