#!/usr/bin/env bash
# Re-run every simulation and regenerate all plots + results/summary.md
# Needs: ngspice, iverilog, python3 (numpy, matplotlib)
set -e
cd "$(dirname "$0")"
( cd ../rtl && iverilog -g2005 -o /tmp/tb_mode_control tb_mode_control.v mode_control.v \
  && vvp -n /tmp/tb_mode_control | grep -v '\$finish' )
python3 scripts/run_all.py
python3 scripts/plot_mode_control.py
