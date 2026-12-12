* 6T SRAM half-cell VTCs for hold and read SNM (butterfly curves)
.include cells.sp
.param vsup=1.0
Vdd vdd 0 {vsup}
Vin in 0 0
Vbl bl 0 {vsup}
Vwl wl 0 0
* half cell: inverter (PU/PD) + access transistor to precharged bitline
Mpu out in vdd vdd pmos90 W=120n L=100n
Mpd out in 0   0   nmos90 W=400n L=100n
Max bl  wl out 0   nmos90 W=150n L=100n
.control
set wr_singlescale
set wr_vecnames
dc Vin 0 1.0 0.002
wrdata ../results/vtc_hold.dat v(out)
alter Vwl dc=1.0
dc Vin 0 1.0 0.002
wrdata ../results/vtc_read.dat v(out)
.endc
.end
