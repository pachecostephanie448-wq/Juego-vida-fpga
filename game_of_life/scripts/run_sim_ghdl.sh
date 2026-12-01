#!/bin/bash
# Igual que run_sim.sh, pero con GHDL (libre) en lugar de xsim, por si no se
# tiene Vivado a la mano. Simula tb_tmds_encoder y tb_life_core y compara el
# volcado del tablero contra check_life.py.
# Uso: ./run_sim_ghdl.sh   (los archivos quedan en scripts/sim_out/)
set -e

HERE=$(cd "$(dirname "$0")" && pwd)
SRCS="$HERE/../game_of_life.srcs"
OUT="$HERE/sim_out"
GENS=${GENS:-100}
mkdir -p "$OUT" && cd "$OUT"

FLAGS="--std=08 -frelaxed"
ghdl -a $FLAGS "$SRCS"/sources_1/new/life_core.vhd \
               "$SRCS"/sources_1/new/tmds_encoder.vhd \
               "$SRCS"/sim_1/new/tb_life_core.vhd \
               "$SRCS"/sim_1/new/tb_tmds_encoder.vhd

ghdl -e $FLAGS tb_tmds_encoder
ghdl -r $FLAGS tb_tmds_encoder 2>&1 | grep -E 'note|error|failure' || true

ghdl -e $FLAGS tb_life_core
ghdl -r $FLAGS tb_life_core -gGENS=$GENS 2>&1 | grep -E 'note|error|failure' || true
python3 "$HERE/check_life.py" life_dump.txt $GENS
