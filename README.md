# Proyecto final: Juego de la Vida en FPGA

Juego de la Vida por HDMI (640×480 @ 60 Hz) en la tarjeta **ALINX AX7Z020B** (XC7Z020), a partir del proyecto base `game_of_life/` del repositorio [SBYAP_Vivado](https://github.com/AdrianMTZVazquez/SBYAP_Vivado). Se hicieron los cuatro cambios obligatorios, cada uno en su propio commit.

**Integrantes:**

- Stephanie Pacheco Sánchez
- Alex Jael Tenjhay Ramírez
- Brenda Daniela Paredes Núñez
- Valeria González Álvarez
- Tania Vázquez Rodríguez

**Video (≤ 1 min):** _[pegar aquí el enlace al video]_

**Bitstream:** `game_of_life_top.bit`, adjunto aparte en la entrega (el `.gitignore` lo excluye del repositorio).

| Cambio | Archivo | Commit |
|---|---|---|
| 1. Glider nuevo | `life_core.vhd` | `Cambio 1: agregar constante GLIDER al patron inicial` |
| 2. Tablero 160×120 | `game_of_life_top.vhd` | `Cambio 2: tablero de 160x120 celdas de 4x4 pixeles` |
| 3. Colores | `game_of_life_top.vhd` | `Cambio 3: paleta ambar sobre azul marino` |
| 4. Regla HighLife | `life_core.vhd` | `Cambio 4: regla HighLife B36/S23 en next_row` |

![Primer cuadro simulado del top con los cuatro cambios](docs/cuadro_simulado_160x120.png)

*Primer cuadro de video que genera el diseño final, obtenido simulando el top completo con GHDL (`game_of_life/scripts/frame_sim/run_frame.sh`). Arriba a la izquierda está el glider gun, a la izquierda a media altura el glider nuevo y abajo a la derecha el acorn.*

---

## Cambio 1: glider nuevo

**Qué se pidió:** agregar un glider de 5 celdas al patrón inicial que se carga con KEY1.

**Dónde:** `game_of_life.srcs/sources_1/new/life_core.vhd`, constante `GLIDER` y función `init_grid`.

**Antes y después:**

```vhdl
-- Nuevo, junto a GOSPER_GUN y ACORN:
constant GLIDER : points_t := (
    (1,0),(2,1),(0,2),(1,2),(2,2));

-- En init_grid (antes solo estaban GOSPER_GUN y ACORN):
g := place(g, GOSPER_GUN, 2, 2);
g := place(g, ACORN, COLS*2/3, ROWS*2/3);
g := place(g, GLIDER, 16, ROWS/2 + 2);  -- linea nueva
```

**Por qué funciona:** `init_grid` se evalúa durante la síntesis y su resultado es la constante `INIT_PATTERN`. Con ella se inicializan los registros del tablero, y se vuelve a cargar con `cmd_load` (KEY1). `place` pone en `'1'` las celdas `(x0 + x, y0 + y) mod COLS/ROWS`, así que el glider queda guardado en la ROM del patrón sin agregar lógica nueva al ciclo de cálculo.

**Preguntas:**

- **Coordenadas:** relativas `(1,0), (2,1), (0,2), (1,2), (2,2)`, que forman la figura `.#. / ..# / ###`. Se coloca en `x0 = 16, y0 = ROWS/2 + 2`: la celda (16, 32) en el tablero de 80×60 y la (16, 62) en el de 160×120. Es una zona libre debajo del glider gun. La posición se eligió simulando: ahí el glider viaja 309 generaciones (80×60) o 710 (160×120) antes de chocar con otro patrón.
- **Dirección y bordes:** avanza en diagonal hacia **abajo y a la derecha**, una celda cada 4 generaciones. Como el tablero es toroidal (`mod COLS` en `next_row`, y las filas `prev_row`/`first_row` cierran el toro en vertical), al llegar al borde inferior reaparece arriba en la misma columna, y al llegar al borde derecho reaparece a la izquierda. En 160×120 cruza el borde inferior cerca de la generación 232 y sigue intacto del otro lado.

**Cómo se comprobó:** en simulación, el tablero de `tb_life_core` tiene el glider en (16, 32) en la generación 0, y en la generación 8 la misma figura está 2 celdas a la derecha y 2 abajo. En el monitor, al presionar KEY1 aparece el glider a la izquierda a media altura y avanza en diagonal (video, segundo _xx_).

---

## Cambio 2: tablero de 160×120

**Qué se pidió:** cuadruplicar el número de celdas con celdas de 4×4 píxeles en la misma pantalla de 640×480.

**Dónde:** `game_of_life.srcs/sources_1/new/game_of_life_top.vhd`: constantes `COLS` y `ROWS`, asignación de `rd_row` y proceso de generación de píxeles.

**Antes y después:**

```vhdl
-- Antes                                   -- Después
constant COLS : positive := 80;            constant COLS : positive := 160;
constant ROWS : positive := 60;            constant ROWS : positive := 120;
rd_row <= vcount / 8 when ...              rd_row <= vcount / 4 when ...
if x1(2 downto 0) = "111" or               if x1(1 downto 0) = "11" or
   y1(2 downto 0) = "111" then                y1(1 downto 0) = "11" then
elsif row_data(to_integer(x1(9 downto 3))  elsif row_data(to_integer(x1(9 downto 2))
```

**Por qué es necesario cada uno de los cinco cambios:**

1. **`COLS = 160`:** pasa como genérico a `life_core`, que crea filas de 160 bits; 640 px / 4 px por celda = 160 columnas.
2. **`ROWS = 120`:** `life_core` crea 120 filas; 480 líneas / 4 = 120 filas.
3. **`vcount / 4`:** cada fila del tablero ahora ocupa 4 líneas de video, así que la línea `vcount` corresponde a la fila `vcount / 4` (0 a 119). Con `/8` solo se leería la mitad superior del tablero.
4. **`x1(9 downto 2)`:** dividir entre 4 equivale a descartar los 2 bits bajos. El resultado tiene 8 bits (0 a 159), suficiente para indexar 160 columnas. Con `(9 downto 3)` cada celda se vería de 8 px de ancho y solo cabrían 80.
5. **Rejilla `(1 downto 0) = "11"`:** la rejilla se dibuja en el último píxel de cada celda. En celdas de 4 px es el píxel 3 (`"11"`). Con `"111"` la rejilla saldría cada 8 px y no coincidiría con las celdas.

**Ciclos por generación:** `life_core` calcula una fila por ciclo en el estado `STEP`, así que una generación tarda **ROWS = 120 ciclos** (antes 60), más 1 ciclo en `IDLE` para aceptar el comando. El llenado aleatorio mete un bit del LFSR por ciclo: **COLS × ROWS = 19 200 ciclos** (antes 4 800).

**¿Caben en el blanking vertical?** Sí. El blanking dura 45 líneas × 800 ciclos = **36 000 ciclos**, y los comandos se lanzan al inicio del blanking (`frame_tick`, en `vcount = 480`). Una generación usa 120 ciclos (0.3 % del blanking). El llenado aleatorio usa 19 200 ciclos (24 líneas) y termina en la línea 504, antes de que empiece el siguiente cuadro en la 525.

**Recursos y temporización** (Vivado, *Report Utilization* y *Report Timing Summary* después de la implementación):

| Versión | LUTs | Registros | WNS (ns) |
|---|---|---|---|
| 80×60 (base) | _llenar_ | _llenar_ (≈ 5 400 estimados) | _llenar_ |
| 160×120 | _llenar_ | _llenar_ (≈ 20 100 estimados) | _llenar_ |

> Los valores estimados salen de contar los registros del código; se deben reemplazar por los de Vivado. La XC7Z020 tiene 53 200 LUTs y 106 400 registros.

**Por qué crecen los registros:** el tablero completo vive en flip-flops (`signal grid : grid_t`), un registro por celda: 80×60 = 4 800 contra 160×120 = 19 200, cuatro veces más. No se puede inferir como BRAM porque el diseño lee varias filas en el mismo ciclo (`grid(row)`, `grid(row+1)`, `grid(rd_row)`) y `cmd_load` reescribe todo el tablero de golpe. Además, `prev_row`, `first_row`, `rand_row` y `rd_row_data` pasan de 80 a 160 bits. Las LUTs crecen porque hay el doble de celdas por fila que contar en `next_row`, y porque los multiplexores que eligen una fila de entre 120 son más anchos y más profundos. Eso alarga los caminos combinacionales, por lo que se espera un WNS menor que en la versión base (el reloj de píxel es de 25 MHz, 40 ns).

**Cómo se comprobó:** en simulación, el cuadro de video completo (imagen de arriba) muestra celdas de 4×4 y el tablero ocupa toda la pantalla, y `tb_life_core` a 160×120 coincide con el modelo de referencia en 200 generaciones. En el monitor las celdas se ven más pequeñas y caben cuatro veces más (video, segundo _xx_).

---

## Cambio 3: colores

**Qué se pidió:** cambiar los tres colores de la imagen por una paleta propia del equipo.

**Dónde:** `game_of_life.srcs/sources_1/new/game_of_life_top.vhd`, constantes `COLOR_ALIVE`, `COLOR_DEAD` y `COLOR_GRID`.

**Antes y después:**

```vhdl
-- Antes
constant COLOR_ALIVE : std_logic_vector(23 downto 0) := x"30E060";
constant COLOR_DEAD  : std_logic_vector(23 downto 0) := x"101418";
constant COLOR_GRID  : std_logic_vector(23 downto 0) := x"000000";
-- Después: ámbar sobre azul marino
constant COLOR_ALIVE : std_logic_vector(23 downto 0) := x"FFB000";
constant COLOR_DEAD  : std_logic_vector(23 downto 0) := x"0A1A3A";
constant COLOR_GRID  : std_logic_vector(23 downto 0) := x"1E3A6E";
```

**Por qué funciona:** en la etapa 2 del pipeline de píxel, `rgb` toma una de las tres constantes según si el píxel es rejilla, celda viva o celda muerta. `rgb` se reparte en tres bytes, uno por codificador TMDS. Cambiar las constantes solo cambia los valores que llegan a los codificadores; la lógica es la misma.

**Preguntas:**

- **Valores elegidos:** `COLOR_ALIVE = x"FFB000"` (ámbar), `COLOR_DEAD = x"0A1A3A"` (azul marino) y `COLOR_GRID = x"1E3A6E"` (azul medio, para que la rejilla se note sin opacar las celdas).
- **Bits por canal TMDS:** `rgb(23 downto 16)` → **rojo**, canal 2 (`enc_r`, `hdmi_d(2)`); `rgb(15 downto 8)` → **verde**, canal 1 (`enc_g`, `hdmi_d(1)`); `rgb(7 downto 0)` → **azul**, canal 0 (`enc_b`, `hdmi_d(0)`). El canal azul también lleva HSYNC y VSYNC durante el blanking.

**Cómo se comprobó:** el cuadro simulado muestra celdas ámbar sobre fondo azul marino con rejilla azul. En el monitor se ve la misma paleta (video, segundo _xx_).

---

## Cambio 4: regla HighLife

**Qué se pidió:** que una celda muerta también nazca con 6 vecinas (regla B36/S23).

**Dónde:** `game_of_life.srcs/sources_1/new/life_core.vhd`, función `next_row`.

**Antes y después:**

```vhdl
-- Antes (Conway, B3/S23)
if n = 3 or (n = 2 and cur(c) = '1') then
-- Después (HighLife, B36/S23)
if n = 3 or (n = 6 and cur(c) = '0') or (n = 2 and cur(c) = '1') then
```

**Por qué funciona:** `next_row` se sintetiza como un circuito combinacional por celda: un sumador de las 8 vecinas (`n`) y una comparación que decide el siguiente estado. El término nuevo `(n = 6 and cur(c) = '0')` agrega un comparador más en cada celda. La condición `cur(c) = '0'` es necesaria para que una celda viva con 6 vecinas siga muriendo, porque la supervivencia sigue siendo solo con 2 o 3.

**Preguntas:**

- **B36/S23** significa *Birth* con 3 o 6 vecinas y *Survival* con 2 o 3. Una celda muerta nace si tiene exactamente 3 o 6 vecinas vivas; una viva sobrevive si tiene 2 o 3 y muere en cualquier otro caso.
- **Diferencia con el llenado aleatorio (KEY2):** partiendo del mismo llenado (≈ 50 % de celdas vivas), al principio HighLife conserva más celdas que Conway, porque los nacimientos con 6 vecinas son comunes en zonas densas (a la generación 10: 4 935 celdas vivas contra 3 826). Después HighLife se estabiliza antes y queda más vacío: a la generación 1 000 quedan 308 celdas casi todas quietas, contra 835 en Conway, que sigue con actividad mucho más tiempo. _(Datos de simulación; agregar lo observado en el monitor.)_ Otra diferencia: con KEY1, el **glider gun de Gosper deja de funcionar en HighLife**. Dispara un par de planeadores y hacia la generación 70 se desarma en bloques fijos, mientras que el glider nuevo sigue avanzando sin problema.

**Cómo se comprobó:** `check_life.py` ahora usa HighLife como modelo de referencia, y el volcado de `tb_life_core` coincide en las 200 generaciones (errores = 0). Revisado contra la regla de Conway (`check_life.py life_dump.txt 100 conway`), 198 de los 200 tableros son distintos, lo que confirma que la regla sí cambió. En el monitor, con KEY2 la evolución se ve distinta (video, segundo _xx_).

---

## Cómo reproducirlo

1. Abrir `game_of_life/game_of_life.xpr` en Vivado y correr **Generate Bitstream**.
2. En **Hardware Manager**, conectar la tarjeta por JTAG (selector de arranque en modo JTAG) y programar `game_of_life_top.bit`.
3. Conectar un monitor por HDMI y presionar KEY1 para ver el patrón inicial con el glider nuevo.

Simulación sin Vivado (GHDL):

```bash
cd game_of_life/scripts
./run_sim_ghdl.sh              # tb_tmds_encoder + tb_life_core contra check_life.py (HighLife)
./frame_sim/run_frame.sh 0     # simula el top y guarda sim_out/frame_0.png
```

Con Vivado instalado, `./run_sim.sh` hace la misma verificación con xsim. `frame_sim/` incluye modelos mínimos de `MMCME2_BASE`, `BUFG`, `OSERDESE2` y `OBUFDS` que **solo** sirven para simular; no se agregan al proyecto de Vivado.

## Cierre

_[Párrafo del equipo: el problema más difícil que encontraron y cómo lo resolvieron. Por ejemplo: encontrar una posición para el glider donde no chocara pronto con los planeadores del gun ni con el acorn, que se resolvió probando posiciones en simulación; o darse cuenta de que el glider gun deja de funcionar con HighLife.]_
