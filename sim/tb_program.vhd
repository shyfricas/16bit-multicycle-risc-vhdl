--  Shaliah Fricas
--  ENGIN 341 Final Project - program testbench (Programs 1 and 2)
--  Runs the chosen program until HALT, counts clock cycles, then checks
--  data memory with check_mem and reports PASS or FAIL.
--  Set the PROGRAM generic to 1 or 2 (Vivado: Simulation Settings > Generics).

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.cpu_pkg.all;
use work.tb_pkg.all;

entity tb_program is
    generic (PROGRAM : integer := 1);
end entity;

architecture sim of tb_program is
    constant T : time := 10 ns;
    signal clk       : std_logic := '0';
    signal rst       : std_logic := '1';
    signal halted    : std_logic;
    signal pc        : std_logic_vector(7 downto 0);
    signal state     : integer range 0 to 12;
    signal dbg_addr  : std_logic_vector(7 downto 0) := (others => '0');
    signal dbg_data  : word_t;
    signal done      : boolean := false;

    type int_arr is array (natural range <>) of integer;
    constant EXP1 : int_arr := (5, 12, 17, 13, 4, 9, 16, 7);           -- addresses 0..14
    constant EXP2 : int_arr := (8, 0, 1, 1, 2, 3, 5, 8, 13, 143);      -- addresses 0..18
begin

    clk <= not clk after T / 2 when not done else '0';

    dut : entity work.cpu_top
        generic map (PROGRAM => PROGRAM, START_PC => x"00")
        port map (clk => clk, rst => rst, ce => '1', halted => halted, pc_out => pc,
                  state_out => state, dbg_addr => dbg_addr, dbg_data => dbg_data);

    process
        variable cycles : integer := 0;
        variable errors : integer := 0;
    begin
        rst <= '1';
        wait for 2 * T;
        wait until falling_edge(clk);
        rst <= '0';

        -- count rising edges until the processor reaches HALT
        loop
            wait until rising_edge(clk);
            cycles := cycles + 1;
            wait for 1 ns;
            exit when halted = '1';
            assert cycles < 5000 report "timeout: HALT never reached" severity failure;
        end loop;

        report "Program " & integer'image(PROGRAM) & " reached HALT at PC = " &
               integer'image(to_integer(unsigned(pc))) & " after " &
               integer'image(cycles) & " clock cycles";

        if PROGRAM = 2 then
            for i in EXP2'range loop
                check_mem(dbg_addr, dbg_data, 2 * i, EXP2(i), errors);
            end loop;
        else
            for i in EXP1'range loop
                check_mem(dbg_addr, dbg_data, 2 * i, EXP1(i), errors);
            end loop;
        end if;

        if errors = 0 then
            report "Program " & integer'image(PROGRAM) & ": PASS (" &
                   integer'image(cycles) & " cycles)";
        else
            report "Program " & integer'image(PROGRAM) & ": FAIL (" &
                   integer'image(errors) & " mismatches)" severity error;
        end if;

        done <= true;
        wait;
    end process;

end architecture;
