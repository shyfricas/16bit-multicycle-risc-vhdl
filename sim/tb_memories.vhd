--  Shaliah Fricas
--  ENGIN 341 Final Project - program memory and data memory testbench

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.cpu_pkg.all;
use work.tb_pkg.all;

entity tb_memories is
end entity;

architecture sim of tb_memories is
    constant T : time := 10 ns;
    signal clk : std_logic := '0';
    signal done : boolean := false;
    signal p_addr : std_logic_vector(7 downto 0) := (others => '0');
    signal p_dout : word_t;
    signal we : std_logic := '0';
    signal d_addr, dbg_addr : std_logic_vector(7 downto 0) := (others => '0');
    signal din, d_dout, dbg_dout : word_t := (others => '0');
begin

    clk <= not clk after T / 2 when not done else '0';

    u_pm : entity work.prog_mem
        generic map (PROGRAM => 1)
        port map (addr => p_addr, dout => p_dout);

    u_dm : entity work.data_mem
        port map (clk => clk, ce => '1', we => we, addr => d_addr, din => din, dout => d_dout,
                  dbg_addr => dbg_addr, dbg_dout => dbg_dout);

    process
        variable errors : integer := 0;
    begin
        -- program memory: every Program 1 word appears at its even byte address
        for i in 0 to 21 loop
            p_addr <= std_logic_vector(to_unsigned(2 * i, 8));
            wait for 1 ns;
            if p_dout /= PROGRAM1(i) then
                report "prog_mem[" & integer'image(2 * i) & "] = " & to_hex(p_dout) &
                       " expected " & to_hex(PROGRAM1(i)) & "  MISMATCH" severity error;
                errors := errors + 1;
            end if;
        end loop;
        -- an odd address reads the same word as the even address below it
        p_addr <= x"09"; wait for 1 ns;
        assert p_dout = PROGRAM1(4) report "odd address did not map to word 4" severity error;
        if p_dout /= PROGRAM1(4) then errors := errors + 1; end if;
        report "program memory: 22 instructions read back, byte address 9 -> word 4 ok";

        -- data memory: write at addresses 0..30, read back on both ports
        we <= '1';
        for i in 0 to 15 loop
            d_addr <= std_logic_vector(to_unsigned(2 * i, 8));
            din    <= std_logic_vector(to_unsigned(100 + i, 16));
            wait until rising_edge(clk); wait for 1 ns;
        end loop;
        we <= '0';
        for i in 0 to 15 loop
            d_addr   <= std_logic_vector(to_unsigned(2 * i, 8));
            dbg_addr <= std_logic_vector(to_unsigned(2 * i, 8));
            wait for 1 ns;
            if d_dout /= std_logic_vector(to_unsigned(100 + i, 16)) or d_dout /= dbg_dout then
                report "data_mem[" & integer'image(2 * i) & "] = " & to_hex(d_dout) & "  MISMATCH" severity error;
                errors := errors + 1;
            end if;
        end loop;
        report "data memory: 16 words written and read back on both ports";

        -- write enable low: memory must not change
        d_addr <= x"04"; din <= x"FFFF";
        wait until rising_edge(clk); wait for 1 ns;
        if d_dout /= x"0066" then
            report "data_mem changed with we = 0  MISMATCH" severity error;
            errors := errors + 1;
        else
            report "data memory: write ignored when we = 0";
        end if;

        if errors = 0 then
            report "Memories testbench: PASS";
        else
            report "Memories testbench: FAIL (" & integer'image(errors) & " errors)" severity error;
        end if;
        done <= true;
        wait;
    end process;

end architecture;
