-- Assisted ORI program verification. Hand-calculated expected memory values.
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.cpu_pkg.all;
use work.tb_pkg.all;
entity tb_ori_program is end;
architecture sim of tb_ori_program is
    signal clk:std_logic:='0'; signal rst:std_logic:='1';
    signal halted:std_logic; signal pc,dbg_addr:std_logic_vector(7 downto 0):=(others=>'0');
    signal state:integer range 0 to 12; signal dbg_data:word_t;
    signal cycles_out:integer:=0; signal done:boolean:=false;
    type int_arr is array(natural range <>) of integer;
    constant expected:int_arr:=(17,32,63,0,65535,16,17,0,63,31,63,65534);
begin
    clk<=not clk after 5 ns when not done else '0';
    dut:entity work.cpu_top generic map(PROGRAM=>3)
      port map(clk,rst,'1',halted,pc,state,dbg_addr,dbg_data);
    process
        variable cycles,errors:integer:=0;
    begin
        wait for 20 ns; wait until falling_edge(clk); rst<='0';
        loop
            wait until rising_edge(clk); cycles:=cycles+1; cycles_out<=cycles; wait for 1 ns;
            exit when halted='1';
            assert cycles<300 report "ORI HALT timeout" severity failure;
        end loop;
        assert cycles=110 report "ORI expected 110 enabled clock cycles" severity failure;
        assert pc=x"38" and state=12 report "ORI final PC/state mismatch" severity failure;
        for i in expected'range loop check_mem(dbg_addr,dbg_data,2*i,expected(i),errors); end loop;
        assert errors=0 report "ORI program memory mismatch" severity failure;
        report "ORI program: PASS (110 cycles; 12 memory words; zero extension, bit 5, upper bits, rs=rt and R0)";
        done<=true; wait;
    end process;
end architecture;
