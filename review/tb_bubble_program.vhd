--  Shaliah Fricas
--  ENGIN 341 Final Project - bonus bubble sort test (program 6)
--  Expected data memory: 1, 3, 5, 7, 9, 14. Expected 699 cycles.

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.cpu_pkg.all;
use work.tb_pkg.all;

entity tb_bubble_program is
end tb_bubble_program;

architecture Behavioral of tb_bubble_program is
    signal clk : std_logic := '0';
    signal rst : std_logic := '1';
    signal halted : std_logic;
    signal pc, dbg_addr : std_logic_vector(7 downto 0) := (others => '0');
    signal state : integer range 0 to 12;
    signal dbg_data : word_t;
    signal done : boolean := false;
    type int_arr is array (natural range<>) of integer;
    constant expected : int_arr := (1, 3, 5, 7, 9, 14);
    
begin
    clk <= not clk after 5 ns when not done else '0';
    dut : entity work.cpu_top
        generic map (PROGRAM => 6)
        port map (clk, rst, '1', halted, pc,  state, dbg_addr, dbg_data);
    
    process
        variable cycles, errors : integer := 0;
    begin
        wait for 20 ns;
        wait until falling_edge(clk);
        rst <= '0';
        loop
            wait until rising_edge(clk);
            cycles := cycles + 1;
            wait for 1 ns;
            exit when halted = '1';
            assert cycles < 2000 report "Bubble sort HALT timeout" severity failure;
        end loop;
        
        assert cycles = 699 report "Bubble sort expected 699 clock cycles" severity error;
        
        for i in expected'range loop
            check_mem(dbg_addr, dbg_data, 2 * i, expected(i), errors);
        end loop;
        if errors = 0 and cycles = 699 then
            report "Bubble sort program: PASS (" & integer'image(cycles) & " cycles)";
        else
            report "Bubble sort program: FAIL" severity error;
        end if;
        done <= true;
        wait;
    end process;

end Behavioral;
