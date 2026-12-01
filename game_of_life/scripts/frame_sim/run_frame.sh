#!/bin/bash
# Simula el top con GHDL y guarda un cuadro de video como frame.png.
# Uso: ./run_frame.sh [cuadro]   (cuadro 0 = primer cuadro tras el reset)
set -e
HERE=$(cd "$(dirname "$0")" && pwd)
SRCS="$HERE/../../game_of_life.srcs/sources_1/new"
FRAME=${1:-0}
OUT="$HERE/../sim_out/frame" && mkdir -p "$OUT" && cd "$OUT"
FLAGS="--std=08 -frelaxed"
ghdl -a $FLAGS --work=unisim "$HERE/unisim_stub.vhd"
ghdl -a $FLAGS "$SRCS"/debounce.vhd "$SRCS"/tmds_encoder.vhd "$SRCS"/tmds_serializer.vhd \
               "$SRCS"/life_core.vhd "$SRCS"/game_of_life_top.vhd "$HERE/tb_frame.vhd"
ghdl -e $FLAGS tb_frame
ghdl -r $FLAGS tb_frame -gFRAME=$FRAME 2>&1 | grep -E 'note|error|failure' || true
python3 "$HERE/frame_to_png.py" frame.txt "$HERE/../sim_out/frame_$FRAME.png"
