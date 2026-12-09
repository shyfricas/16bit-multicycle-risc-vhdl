--  Shaliah Fricas
--  ENGIN 341 Final Project - ALU testbench
--  Covers every base ALU operation plus carry-out, overflow and the zero flag.

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.cpu_pkg.all;
use work.tb_pkg.all;

entity tb_alu is
end entity;

architecture sim of tb_alu is
    signal a, b, result : word_t := (others => '0');
    signal alu_op : std_logic_vector(3 downto 0) := (others => '0');
    signal zero, carry, overflow : std_logic;
begin

    dut : entity work.alu
        port map (a => a, b => b, alu_op => alu_op, result => result,
                  zero => zero, carry => carry, overflow => overflow);

    process
        variable errors : integer := 0;

        procedure check(name : string; op : std_logic_vector(3 downto 0);
                        va, vb, exp : word_t; exp_z, exp_c, exp_v : std_logic) is
        begin
            a <= va; b <= vb; alu_op <= op;
            wait for 10 ns;
            if result = exp and zero = exp_z and carry = exp_c and overflow = exp_v then
                report name & ": " & to_hex(va) & ", " & to_hex(vb) & " -> " & to_hex(result) & "  ok";
            else
                report name & ": " & to_hex(va) & ", " & to_hex(vb) & " -> " & to_hex(result) &
                       " expected " & to_hex(exp) & " (Z C V = " & std_logic'image(zero) &
                       std_logic'image(carry) & std_logic'image(overflow) & ")  MISMATCH" severity error;
                errors := errors + 1;
            end if;
        end procedure;
    begin
        --     name                op       a        b        expected  Z    C    V
        check("ADD 5 + 12",        ALU_ADD, x"0005", x"000C", x"0011", '0', '0', '0');
        check("ADD carry out",     ALU_ADD, x"FFFF", x"0001", x"0000", '1', '1', '0');
        check("ADD overflow",      ALU_ADD, x"7FFF", x"0001", x"8000", '0', '0', '1');
        check("ADD 6 + (-2)",      ALU_ADD, x"0006", x"FFFE", x"0004", '0', '1', '0');
        check("SUB 13 - 4",        ALU_SUB, x"000D", x"0004", x"0009", '0', '1', '0');
        check("SUB equal -> zero", ALU_SUB, x"0007", x"0007", x"0000", '1', '1', '0');
        check("SUB overflow",      ALU_SUB, x"8000", x"0001", x"7FFF", '0', '1', '1');
        check("AND",               ALU_AND, x"0005", x"000C", x"0004", '0', '0', '0');
        check("OR",                ALU_OR,  x"0005", x"000C", x"000D", '0', '0', '0');
        check("SLL",               ALU_SLL, x"8005", x"0000", x"000A", '0', '0', '0');
        check("SRL (0 fills)",     ALU_SRL, x"800C", x"0000", x"4006", '0', '0', '0');
        check("SLT 2 < 8",         ALU_SLT, x"0002", x"0008", x"0001", '0', '0', '0');
        check("SLT 8 < 8",         ALU_SLT, x"0008", x"0008", x"0000", '1', '0', '0');
        check("SLT signed -1 < 1", ALU_SLT, x"FFFF", x"0001", x"0001", '0', '0', '0');

        if errors = 0 then
            report "ALU testbench: PASS";
        else
            report "ALU testbench: FAIL (" & integer'image(errors) & " errors)" severity error;
        end if;
        wait;
    end process;

end architecture;
