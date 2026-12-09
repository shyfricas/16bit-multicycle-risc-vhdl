--  Shaliah Fricas
--  ENGIN 341 Final Project - register file testbench
--  Writes and reads all 8 registers, checks R0 stays 0, both read ports,
--  write enable off, and reset.

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.cpu_pkg.all;
use work.tb_pkg.all;

entity tb_regfile is
end entity;

architecture sim of tb_regfile is
    constant T : time := 10 ns;
    signal clk, rst, we : std_logic := '0';
    signal ra1, ra2, wa : std_logic_vector(2 downto 0) := "000";
    signal wd, rd1, rd2 : word_t := (others => '0');
    signal done : boolean := false;
begin

    clk <= not clk after T / 2 when not done else '0';

    dut : entity work.regfile
        port map (clk => clk, rst => rst, ce => '1', we => we, ra1 => ra1, ra2 => ra2,
                  wa => wa, wd => wd, rd1 => rd1, rd2 => rd2);

    process
        variable errors : integer := 0;

        procedure expect(port_name : string; got, exp : word_t) is
        begin
            if got /= exp then
                report port_name & " = " & to_hex(got) & " expected " & to_hex(exp) & "  MISMATCH" severity error;
                errors := errors + 1;
            end if;
        end procedure;
    begin
        rst <= '1'; wait for T; rst <= '0';

        -- write 0x1110 * i into every register
        we <= '1';
        for i in 0 to 7 loop
            wa <= std_logic_vector(to_unsigned(i, 3));
            wd <= std_logic_vector(to_unsigned(16#1110# * i + 16#0101#, 16));
            wait until rising_edge(clk); wait for 1 ns;
        end loop;
        we <= '0';

        -- read them back on both ports (R0 must still be 0)
        for i in 0 to 7 loop
            ra1 <= std_logic_vector(to_unsigned(i, 3));
            ra2 <= std_logic_vector(to_unsigned(7 - i, 3));
            wait for 1 ns;
            if i = 0 then
                expect("R0 via port 1", rd1, x"0000");
            else
                expect("R" & integer'image(i) & " via port 1", rd1,
                       std_logic_vector(to_unsigned(16#1110# * i + 16#0101#, 16)));
            end if;
            if 7 - i = 0 then
                expect("R0 via port 2", rd2, x"0000");
            else
                expect("R" & integer'image(7 - i) & " via port 2", rd2,
                       std_logic_vector(to_unsigned(16#1110# * (7 - i) + 16#0101#, 16)));
            end if;
        end loop;
        report "wrote and read back R1-R7, R0 stayed 0x0000";

        -- write enable low: R3 must not change
        wa <= "011"; wd <= x"BEEF"; we <= '0';
        wait until rising_edge(clk); wait for 1 ns;
        ra1 <= "011"; wait for 1 ns;
        expect("R3 with we = 0", rd1, x"3431");
        report "write ignored when we = 0";

        -- reset clears everything
        rst <= '1'; wait for 1 ns; rst <= '0';
        ra1 <= "101"; wait for 1 ns;
        expect("R5 after reset", rd1, x"0000");
        report "reset cleared the registers";

        if errors = 0 then
            report "Register file testbench: PASS";
        else
            report "Register file testbench: FAIL (" & integer'image(errors) & " errors)" severity error;
        end if;
        done <= true;
        wait;
    end process;

end architecture;
