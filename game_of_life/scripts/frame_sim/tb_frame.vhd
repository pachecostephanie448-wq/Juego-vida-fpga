-- Simula el top completo y guarda el primer cuadro visible (640x480) como
-- texto: una linea por pixel con el color en hexadecimal RRGGBB.
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use STD.TEXTIO.ALL;
use IEEE.STD_LOGIC_TEXTIO.ALL;

entity tb_frame is
    generic (OUT_FILE : string := "frame.txt"; FRAME : natural := 1);
end entity;

architecture sim of tb_frame is
    signal keys_n : std_logic_vector(3 downto 0) := "1111";
    signal leds_n : std_logic_vector(3 downto 0);
    signal hcp, hcn : std_logic;
    signal hdp, hdn : std_logic_vector(2 downto 0);
    file f : text open write_mode is OUT_FILE;
begin
    dut : entity work.game_of_life_top
        port map (sys_clk => '0', keys_n => keys_n, leds_n => leds_n,
                  hdmi_clk_p => hcp, hdmi_clk_n => hcn, hdmi_d_p => hdp, hdmi_d_n => hdn);

    process
        alias clk is << signal .tb_frame.dut.clk_pix : std_logic >>;
        alias de  is << signal .tb_frame.dut.de2 : std_logic >>;
        alias rgb is << signal .tb_frame.dut.rgb : std_logic_vector(23 downto 0) >>;
        variable l : line;
        variable p : natural := 0;  -- pixeles visibles vistos desde el reset
    begin
        loop
            wait until rising_edge(clk);
            if de = '1' then
                if p >= FRAME*640*480 then
                    hwrite(l, rgb);
                    writeline(f, l);
                end if;
                p := p + 1;
                exit when p = (FRAME+1)*640*480;
            end if;
        end loop;
        report "tb_frame: cuadro guardado" severity note;
        file_close(f);
        std.env.finish;
    end process;
end architecture;
