-- Modelos minimos de primitivas Xilinx, SOLO para simular el top con GHDL
-- (no se usan en Vivado). Generan el reloj de pixel directamente.
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
package VComponents is
    component MMCME2_BASE
        generic (CLKIN1_PERIOD : real := 0.0; DIVCLK_DIVIDE : integer := 1;
                 CLKFBOUT_MULT_F : real := 5.0; CLKOUT0_DIVIDE_F : real := 1.0;
                 CLKOUT1_DIVIDE : integer := 1);
        port (CLKIN1, CLKFBIN, PWRDWN, RST : in std_logic;
              CLKFBOUT, CLKOUT0, CLKOUT1, LOCKED : out std_logic);
    end component;
    component BUFG port (I : in std_logic; O : out std_logic); end component;
    component OBUFDS port (I : in std_logic; O, OB : out std_logic); end component;
    component OSERDESE2
        generic (DATA_RATE_OQ, DATA_RATE_TQ : string := "DDR"; DATA_WIDTH : integer := 4;
                 SERDES_MODE : string := "MASTER"; TRISTATE_WIDTH : integer := 4);
        port (OQ, OFB, TQ, TFB, SHIFTOUT1, SHIFTOUT2, TBYTEOUT : out std_logic;
              CLK, CLKDIV, D1, D2, D3, D4, D5, D6, D7, D8, OCE, RST,
              SHIFTIN1, SHIFTIN2, T1, T2, T3, T4, TBYTEIN, TCE : in std_logic);
    end component;
end package;

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
entity MMCME2_BASE is
    generic (CLKIN1_PERIOD : real := 0.0; DIVCLK_DIVIDE : integer := 1;
             CLKFBOUT_MULT_F : real := 5.0; CLKOUT0_DIVIDE_F : real := 1.0;
             CLKOUT1_DIVIDE : integer := 1);
    port (CLKIN1, CLKFBIN, PWRDWN, RST : in std_logic;
          CLKFBOUT, CLKOUT0, CLKOUT1, LOCKED : out std_logic);
end entity;
architecture sim of MMCME2_BASE is
    signal c : std_logic := '0';
begin
    c        <= not c after 20 ns;  -- 25 MHz
    CLKOUT0  <= c;
    CLKOUT1  <= '0';                -- el serializador no se simula
    CLKFBOUT <= '0';
    LOCKED   <= '0', '1' after 200 ns;
end architecture;

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
entity BUFG is port (I : in std_logic; O : out std_logic); end entity;
architecture sim of BUFG is begin O <= I; end architecture;

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
entity OBUFDS is port (I : in std_logic; O, OB : out std_logic); end entity;
architecture sim of OBUFDS is begin O <= I; OB <= not I; end architecture;

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
entity OSERDESE2 is
    generic (DATA_RATE_OQ, DATA_RATE_TQ : string := "DDR"; DATA_WIDTH : integer := 4;
             SERDES_MODE : string := "MASTER"; TRISTATE_WIDTH : integer := 4);
    port (OQ, OFB, TQ, TFB, SHIFTOUT1, SHIFTOUT2, TBYTEOUT : out std_logic;
          CLK, CLKDIV, D1, D2, D3, D4, D5, D6, D7, D8, OCE, RST,
          SHIFTIN1, SHIFTIN2, T1, T2, T3, T4, TBYTEIN, TCE : in std_logic);
end entity;
architecture sim of OSERDESE2 is
begin
    OQ <= '0'; OFB <= '0'; TQ <= '0'; TFB <= '0';
    SHIFTOUT1 <= '0'; SHIFTOUT2 <= '0'; TBYTEOUT <= '0';
end architecture;
