* Read SNM across temperature (-40 C, 27 C, 125 C) and supply (0.9 V, 1.0 V, 1.1 V)
.include cells.sp
Vdd vdd 0 1.0
Vin in 0 0
Vbl bl 0 1.0
Vwl wl 0 1.0
Mpu out in vdd vdd pmos90 W=120n L=100n
Mpd out in 0   0   nmos90 W=400n L=100n
Max bl  wl out 0   nmos90 W=150n L=100n
.control
set wr_singlescale
set wr_vecnames
foreach t -40 27 125
  option temp=$t
  dc Vin 0 1.0 0.002
  wrdata ../results/vtc_read_T{$t}.dat v(out)
end
option temp=27
foreach v 0.9 1.1
  alter Vdd dc=$v
  alter Vbl dc=$v
  alter Vwl dc=$v
  dc Vin 0 $v 0.002
  wrdata ../results/vtc_read_V{$v}.dat v(out)
end
.endc
.end
