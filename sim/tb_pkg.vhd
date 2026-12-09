--  Shaliah Fricas
--  ENGIN 341 Final Project - testbench helpers (function + procedure, Section 6.4)

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.cpu_pkg.all;

package tb_pkg is

    -- function: 16-bit word to a "0x008F" style string
    function to_hex(w : word_t) return string;

    -- procedure: read one data memory word through the debug port and compare it
    procedure check_mem(
        signal dbg_addr : out std_logic_vector(7 downto 0);
        signal dbg_data : in  word_t;
        addr     : in    integer;
        expected : in    integer;
        errors   : inout integer);

end package;

package body tb_pkg is

    function to_hex(w : word_t) return string is
        constant digits : string(1 to 16) := "0123456789ABCDEF";
        variable s      : string(1 to 6) := "0x0000";
        variable nib    : integer;
    begin
        for i in 0 to 3 loop
            nib := to_integer(unsigned(w(15 - 4 * i downto 12 - 4 * i)));
            s(3 + i) := digits(nib + 1);
        end loop;
        return s;
    end function;

    procedure check_mem(
        signal dbg_addr : out std_logic_vector(7 downto 0);
        signal dbg_data : in  word_t;
        addr     : in    integer;
        expected : in    integer;
        errors   : inout integer) is
        variable exp_w : word_t;
    begin
        exp_w := std_logic_vector(to_unsigned(expected, 16));
        dbg_addr <= std_logic_vector(to_unsigned(addr, 8));
        wait for 1 ns;   -- let the combinational read settle
        if dbg_data = exp_w then
            report "  mem[" & integer'image(addr) & "] = " & to_hex(dbg_data) &
                   "  (expected " & to_hex(exp_w) & ")  ok";
        else
            report "  mem[" & integer'image(addr) & "] = " & to_hex(dbg_data) &
                   "  (expected " & to_hex(exp_w) & ")  MISMATCH" severity error;
            errors := errors + 1;
        end if;
    end procedure;

end package body;
