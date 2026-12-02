# Proyecto final: Juego de la Vida en FPGA

En este proyecto implementamos el Juego de la Vida con salida HDMI (640×480 a 60 Hz) en la tarjeta **ALINX AX7Z020B** (XC7Z020). Partimos del proyecto base `game_of_life/` del repositorio [SBYAP_Vivado](https://github.com/AdrianMTZVazquez/SBYAP_Vivado) y le hicimos los cuatro cambios que se pedían, cada uno en su propio commit.

**Integrantes:**

- Stephanie Pacheco Sánchez
- Alex Jael Tenjhay Ramírez
- Brenda Daniela Paredes Núñez
- Valeria González Álvarez
- Tania Vázquez Rodríguez

**Video:** [ver en Google Drive](https://drive.google.com/drive/folders/1QSDi0vkq4cCZm0TzUKtPWrrr5nn7VrLJ?usp=drive_link)

**Bitstream:** `game_of_life_top.bit`. Lo entregamos aparte porque el `.gitignore` excluye los `.bit` del repositorio.

| Cambio | Archivo | Commit |
|---|---|---|
| 1. Glider nuevo | `life_core.vhd` | `Cambio 1: agregar constante GLIDER al patron inicial` |
| 2. Tablero 160×120 | `game_of_life_top.vhd` | `Cambio 2: tablero de 160x120 celdas de 4x4 pixeles` |
| 3. Colores | `game_of_life_top.vhd` | `Cambio 3: paleta ambar sobre azul marino` |
| 4. Regla HighLife | `life_core.vhd` | `Cambio 4: regla HighLife B36/S23 en next_row` |

![Primer cuadro simulado del top con los cuatro cambios](docs/cuadro_simulado_160x120.png)

*Este es el primer cuadro de video que genera nuestro diseño final. Lo obtuvimos simulando el top completo con GHDL (`game_of_life/scripts/frame_sim/run_frame.sh`). Arriba a la izquierda está el glider gun, a la izquierda a media altura el glider que agregamos y abajo a la derecha el acorn.*

---

## Cambio 1: glider nuevo

**Qué había que hacer:** agregar un glider de 5 celdas al patrón inicial que se carga con KEY1.

**Dónde lo cambiamos:** `game_of_life.srcs/sources_1/new/life_core.vhd`, en la constante `GLIDER` y la función `init_grid`.

**Código:**

```vhdl
-- Constante nueva, junto a GOSPER_GUN y ACORN:
constant GLIDER : points_t := (
    (1,0),(2,1),(0,2),(1,2),(2,2));

-- En init_grid (antes solo estaban GOSPER_GUN y ACORN):
g := place(g, GOSPER_GUN, 2, 2);
g := place(g, ACORN, COLS*2/3, ROWS*2/3);
g := place(g, GLIDER, 16, ROWS/2 + 2);  -- linea nueva
```

**Por qué funciona:** `init_grid` se evalúa durante la síntesis y su resultado es la constante `INIT_PATTERN`. Con esa constante se inicializan los registros del tablero, y se vuelve a cargar cada vez que se presiona KEY1 (`cmd_load`). La función `place` pone en `'1'` las celdas `(x0 + x, y0 + y) mod COLS/ROWS`. Así, el glider queda dentro del patrón inicial sin agregar lógica nueva al ciclo de cálculo.

**Coordenadas:** usamos las posiciones relativas `(1,0), (2,1), (0,2), (1,2), (2,2)`, que forman la figura `.#. / ..# / ###`. Lo colocamos en `x0 = 16, y0 = ROWS/2 + 2`, que es la celda (16, 32) en el tablero de 80×60 y la (16, 62) en el de 160×120. Es una zona libre debajo del glider gun. Elegimos la posición probando en simulación: ahí el glider avanza 309 generaciones (en 80×60) o 710 (en 160×120) antes de chocar con otro patrón.

**Dirección y bordes:** el glider avanza en diagonal hacia abajo y a la derecha, una celda cada 4 generaciones. El tablero es toroidal: en horizontal por el `mod COLS` de `next_row`, y en vertical porque las filas `prev_row` y `first_row` conectan la última fila con la primera. Por eso, cuando el glider llega al borde de abajo reaparece arriba en la misma columna, y cuando llega al borde derecho reaparece a la izquierda. En 160×120 cruza el borde de abajo cerca de la generación 232 y sigue completo del otro lado.

**Cómo lo comprobamos:** en la simulación de `tb_life_core` el glider está en (16, 32) en la generación 0, y en la generación 8 la misma figura aparece 2 celdas a la derecha y 2 hacia abajo. En el monitor, al presionar KEY1 el glider aparece a la izquierda a media altura y avanza en diagonal.

---

## Cambio 2: tablero de 160×120

**Qué había que hacer:** cuadruplicar el número de celdas usando celdas de 4×4 píxeles en la misma pantalla de 640×480.

**Dónde lo cambiamos:** `game_of_life.srcs/sources_1/new/game_of_life_top.vhd`, en las constantes `COLS` y `ROWS`, en la asignación de `rd_row` y en el proceso que genera los píxeles.

**Código:**

```vhdl
-- Antes                                   -- Después
constant COLS : positive := 80;            constant COLS : positive := 160;
constant ROWS : positive := 60;            constant ROWS : positive := 120;
rd_row <= vcount / 8 when ...              rd_row <= vcount / 4 when ...
if x1(2 downto 0) = "111" or               if x1(1 downto 0) = "11" or
   y1(2 downto 0) = "111" then                y1(1 downto 0) = "11" then
elsif row_data(to_integer(x1(9 downto 3))  elsif row_data(to_integer(x1(9 downto 2))
```

**Por qué hace falta cada uno de los cinco cambios:**

1. **`COLS = 160`:** se pasa como genérico a `life_core`, que crea filas de 160 bits. 640 px entre 4 px por celda da 160 columnas.
2. **`ROWS = 120`:** `life_core` crea 120 filas. 480 líneas entre 4 da 120 filas.
3. **`vcount / 4`:** ahora cada fila del tablero ocupa 4 líneas de video, así que la línea `vcount` corresponde a la fila `vcount / 4` (de 0 a 119). Si dejáramos `/8`, solo se leería la mitad de arriba del tablero.
4. **`x1(9 downto 2)`:** dividir entre 4 es lo mismo que quitar los 2 bits más bajos. El resultado tiene 8 bits (0 a 255), que alcanzan para las 160 columnas. Con `(9 downto 3)` cada celda se vería de 8 px de ancho y solo cabrían 80.
5. **Rejilla con `(1 downto 0) = "11"`:** la rejilla se dibuja en el último píxel de cada celda. En una celda de 4 px los píxeles van de 0 a 3, y el último es el 3 (`"11"`). Con `"111"` la rejilla saldría cada 8 px y no coincidiría con las celdas.

**Ciclos por generación:** `life_core` calcula una fila por ciclo en el estado `STEP`, así que una generación tarda 120 ciclos (antes eran 60), más 1 ciclo en `IDLE` para aceptar el comando. El llenado aleatorio mete un bit del LFSR por ciclo, así que tarda COLS × ROWS = 19 200 ciclos (antes eran 4 800).

**¿Alcanza el blanking vertical?** Sí. El blanking dura 45 líneas × 800 ciclos = 36 000 ciclos, y los comandos se lanzan al inicio del blanking (`frame_tick`, cuando `vcount = 480`). Una generación usa 120 ciclos, el 0.3 % del blanking. El llenado aleatorio usa 19 200 ciclos (24 líneas) y termina en la línea 504, antes de que empiece el siguiente cuadro en la 525.

**Recursos y temporización:** tomamos estos valores de *Report Utilization* y *Report Timing Summary* de Vivado, después de la implementación. No alcanzamos a compilar la versión base de 80×60 para medirla, pero por el código esperamos unos 5 400 registros, cerca de la cuarta parte, porque el tablero tiene cuatro veces menos celdas.

| Versión | LUTs | Registros | WNS (ns) |
|---|---|---|---|
| 160×120 | 17 062 | 20 093 | 19.920 |

La XC7Z020 tiene 53 200 LUTs y 106 400 registros, así que el diseño cabe sin problema. El WNS es positivo y Vivado reporta que se cumplen todas las restricciones de tiempo: con el reloj de píxel de 25 MHz (40 ns), el camino más lento usa unos 20 ns.

**Por qué crecen los registros:** el tablero completo se guarda en flip-flops (`signal grid : grid_t`), un registro por celda. Pasamos de 80×60 = 4 800 a 160×120 = 19 200 registros solo para el tablero, cuatro veces más.

El tablero no se puede guardar en BRAM porque el diseño lee varias filas en el mismo ciclo (`grid(row)`, `grid(row+1)`, `grid(rd_row)`) y `cmd_load` reescribe todo el tablero de una vez. Además, `prev_row`, `first_row`, `rand_row` y `rd_row_data` pasan de 80 a 160 bits. Las LUTs también crecen: hay el doble de celdas por fila en `next_row`, y los multiplexores que eligen una fila de entre 120 son más grandes. Eso alarga los caminos combinacionales, pero con un reloj de píxel de 25 MHz (40 ns por ciclo) hay bastante margen.

**Cómo lo comprobamos:** en el cuadro de video simulado (la imagen de arriba) las celdas miden 4×4 y el tablero ocupa toda la pantalla. Además, `tb_life_core` con 160×120 coincide con el modelo de referencia durante 200 generaciones. En el monitor las celdas se ven más pequeñas y caben cuatro veces más.

---

## Cambio 3: colores

**Qué había que hacer:** cambiar los tres colores de la imagen por una paleta propia.

**Dónde lo cambiamos:** `game_of_life.srcs/sources_1/new/game_of_life_top.vhd`, en las constantes `COLOR_ALIVE`, `COLOR_DEAD` y `COLOR_GRID`.

**Código:**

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

**Por qué funciona:** en la etapa 2 del pipeline de píxel, la señal `rgb` toma una de las tres constantes según si el píxel es rejilla, celda viva o celda muerta. Después `rgb` se reparte en tres bytes, uno para cada codificador TMDS. Al cambiar las constantes solo cambian los valores que llegan a los codificadores; la lógica queda igual.

**Colores que elegimos:** `COLOR_ALIVE = x"FFB000"` (ámbar), `COLOR_DEAD = x"0A1A3A"` (azul marino) y `COLOR_GRID = x"1E3A6E"` (azul medio). Escogimos el azul medio para que la rejilla se note sin opacar las celdas.

**Bits de cada canal TMDS:**

- `rgb(23 downto 16)` → rojo, canal 2 (`enc_r`, `hdmi_d(2)`)
- `rgb(15 downto 8)` → verde, canal 1 (`enc_g`, `hdmi_d(1)`)
- `rgb(7 downto 0)` → azul, canal 0 (`enc_b`, `hdmi_d(0)`)

El canal azul también lleva HSYNC y VSYNC durante el blanking.

**Cómo lo comprobamos:** el cuadro simulado muestra celdas ámbar sobre fondo azul marino con la rejilla en azul medio, y en el monitor se ve la misma paleta.

---

## Cambio 4: regla HighLife

**Qué había que hacer:** que una celda muerta también nazca cuando tiene 6 vecinas (regla B36/S23).

**Dónde lo cambiamos:** `game_of_life.srcs/sources_1/new/life_core.vhd`, en la función `next_row`.

**Código:**

```vhdl
-- Antes (Conway, B3/S23)
if n = 3 or (n = 2 and cur(c) = '1') then
-- Después (HighLife, B36/S23)
if n = 3 or (n = 6 and cur(c) = '0') or (n = 2 and cur(c) = '1') then
```

**Por qué funciona:** `next_row` se sintetiza como un circuito combinacional por celda: un sumador que cuenta las 8 vecinas (`n`) y una comparación que decide el siguiente estado. El término nuevo, `(n = 6 and cur(c) = '0')`, agrega un comparador más en cada celda. La condición `cur(c) = '0'` es necesaria para que una celda viva con 6 vecinas siga muriendo, porque la supervivencia sigue siendo solo con 2 o 3 vecinas.

**Qué significa B36/S23:** *Birth* con 3 o 6 vecinas y *Survival* con 2 o 3. Una celda muerta nace si tiene exactamente 3 o 6 vecinas vivas. Una celda viva sobrevive si tiene 2 o 3 y muere en cualquier otro caso.

**Diferencia con el llenado aleatorio (KEY2):** partiendo del mismo llenado (alrededor de 50 % de celdas vivas), al principio HighLife conserva más celdas que Conway, porque en las zonas densas es común que una celda tenga 6 vecinas. En la generación 10 había 4 935 celdas vivas con HighLife y 3 826 con Conway. Después HighLife se estabiliza antes y el tablero queda más vacío: en la generación 1 000 quedan 308 celdas, casi todas quietas, contra 835 en Conway, que sigue teniendo actividad mucho más tiempo.

También notamos que con KEY1 el glider gun de Gosper deja de funcionar en HighLife. Dispara un par de gliders y alrededor de la generación 70 se desarma en bloques fijos. El glider que agregamos sí sigue avanzando sin problema.

**Cómo lo comprobamos:** cambiamos `check_life.py` para que use HighLife como modelo de referencia, y el volcado de `tb_life_core` coincide en las 200 generaciones (0 errores). Al compararlo contra la regla de Conway (`check_life.py life_dump.txt 100 conway`), 198 de los 200 tableros salen distintos, lo que confirma que la regla sí cambió. En el monitor, con KEY2 la evolución se ve distinta a la del proyecto base.

---

## Cómo reproducirlo

1. Abrir `game_of_life/game_of_life.xpr` en Vivado y correr **Generate Bitstream**.
2. En **Hardware Manager**, conectar la tarjeta por JTAG (con el selector de arranque en modo JTAG) y programar `game_of_life_top.bit`.
3. Conectar un monitor por HDMI y presionar KEY1 para ver el patrón inicial con el glider nuevo.

También se puede simular sin Vivado, con GHDL:

```bash
cd game_of_life/scripts
./run_sim_ghdl.sh              # tb_tmds_encoder + tb_life_core contra check_life.py (HighLife)
./frame_sim/run_frame.sh 0     # simula el top y guarda sim_out/frame_0.png
```

Con Vivado instalado, `./run_sim.sh` hace la misma verificación con xsim. La carpeta `frame_sim/` tiene modelos mínimos de `MMCME2_BASE`, `BUFG`, `OSERDESE2` y `OBUFDS` que solo sirven para simular; no hay que agregarlos al proyecto de Vivado.

## Conclusión

Lo más difícil fue encontrar una posición para el glider nuevo donde no chocara pronto con los gliders que dispara el glider gun ni con el acorn. Las primeras posiciones que probamos chocaban en pocas generaciones, así que fuimos probando distintas coordenadas en simulación hasta encontrar una zona libre donde el glider avanza cientos de generaciones sin chocar. También nos sorprendió que, al cambiar a HighLife, el glider gun dejara de funcionar. Al principio pensamos que era un error en el código, pero al compararlo con el modelo de referencia confirmamos que es un efecto de la regla y no un fallo del diseño.
