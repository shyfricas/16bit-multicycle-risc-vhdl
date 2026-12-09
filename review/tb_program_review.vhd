-- Assisted Program 1 verification; expected data comes from the assignment.
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use std.textio.all;
use work.cpu_pkg.all;
use work.tb_pkg.all;
entity tb_program_review is end;
architecture sim of tb_program_review is
    signal clk:std_logic:='0';
    signal rst:std_logic:='1';
    signal ce:std_logic:='1';
    signal halted:std_logic;
    signal pc,dbg_addr:std_logic_vector(7 downto 0):=(others=>'0');
    signal state:integer range 0 to 12;
    signal dbg_data:word_t;
    signal enabled_cycles:integer:=0;
    signal phase:integer:=0;
    signal done:boolean:=false;
    type int_arr is array(natural range <>) of integer;
    constant expected:int_arr:=(5,12,17,13,4,9,16,7);
begin
    clk<=not clk after 5 ns when not done else '0';
    dut:entity work.cpu_top generic map(PROGRAM=>1)
      port map(clk,rst,ce,halted,pc,state,dbg_addr,dbg_data);
    process
        variable cycles,errors:integer:=0;
        variable held_pc:std_logic_vector(7 downto 0);
        variable held_state:integer;
        file trace:text open write_mode is "program1_review_trace.csv";
        variable row:line;
        procedure memory_check is
        begin
            for i in expected'range loop check_mem(dbg_addr,dbg_data,2*i,expected(i),errors); end loop;
            assert errors=0 report "Program review memory mismatch" severity failure;
        end;
        procedure trace_row is
        begin
            write(row,cycles); write(row,string'(",")); write(row,to_integer(unsigned(pc)));
            write(row,string'(",")); write(row,state); writeline(trace,row);
        end;
    begin
        write(row,string'("enabled_cycle,pc_byte,state")); writeline(trace,row);
        wait for 20 ns; wait until falling_edge(clk); rst<='0';
        loop
            wait until rising_edge(clk); cycles:=cycles+1; enabled_cycles<=cycles;
            wait for 1 ns; trace_row;
            exit when halted='1';
            assert cycles<200 report "Program review HALT timeout" severity failure;
        end loop;
        assert cycles=88 report "Program review expected exactly 88 enabled cycles" severity failure;
        assert pc=x"2C" and state=12 report "Program review final PC/state mismatch" severity failure;
        memory_check;
        report "Program 1 review: PASS (88 cycles; HALT PC=44; all 8 memory words checked)";
        phase<=1;
        for n in 1 to 8 loop
            wait until rising_edge(clk); wait for 1 ns;
            assert pc=x"2C" and state=12 and halted='1' report "HALT did not hold PC/state" severity failure;
            memory_check;
        end loop;
        report "HALT architectural hold: PASS (8 further clocks; PC/state/data memory stable)";
        phase<=2;
        wait until falling_edge(clk); rst<='1'; ce<='0'; wait for 1 ns;
        assert pc=x"00" and state=0 and halted='0' report "Reset must override ce=0" severity failure;
        wait until falling_edge(clk); rst<='0'; ce<='1'; cycles:=0;
        loop
            wait until rising_edge(clk); cycles:=cycles+1; enabled_cycles<=cycles; wait for 1 ns;
            exit when halted='1';
            assert cycles<200 report "Stalled program HALT timeout" severity failure;
            held_pc:=pc; held_state:=state;
            wait until falling_edge(clk); ce<='0';
            for n in 1 to 2 loop
                wait until rising_edge(clk); wait for 1 ns;
                assert pc=held_pc and state=held_state report "CPU advanced while ce=0" severity failure;
            end loop;
            wait until falling_edge(clk); ce<='1';
        end loop;
        assert cycles=88 report "Stalled program changed enabled cycle count" severity failure;
        memory_check;
        report "CPU clock enable review: PASS (88 enabled cycles with two disabled clocks between steps)";
        done<=true; wait;
    end process;
end architecture;
