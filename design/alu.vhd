--  Shaliah Fricas
--  ENGIN 341 Final Project - instruction execution unit (ALU)

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.cpu_pkg.all;

entity alu is
    port (
        a, b     : in  word_t;
        alu_op   : in  std_logic_vector(3 downto 0);
        result   : out word_t;
        zero     : out std_logic;   -- 1 when result = 0 (used by BEQ)
        carry    : out std_logic;   -- carry out of bit 15 (ADD) / no-borrow (SUB)
        overflow : out std_logic);  -- signed overflow for ADD and SUB
end entity;

architecture rtl of alu is
    signal res : word_t;
begin

    process (a, b, alu_op)
        variable sum17 : unsigned(16 downto 0);
    begin
        -- defaults so no latch is inferred
        res      <= (others => '0');
        carry    <= '0';
        overflow <= '0';
        sum17    := (others => '0');

        case alu_op is
            when ALU_ADD =>
                sum17 := ('0' & unsigned(a)) + ('0' & unsigned(b));
                res   <= std_logic_vector(sum17(15 downto 0));
                carry <= sum17(16);
                overflow <= (a(15) and b(15) and not sum17(15)) or
                            (not a(15) and not b(15) and sum17(15));
            when ALU_SUB =>
                sum17 := ('0' & unsigned(a)) + ('0' & unsigned(not b)) + 1;
                res   <= std_logic_vector(sum17(15 downto 0));
                carry <= sum17(16);
                overflow <= (a(15) and not b(15) and not sum17(15)) or
                            (not a(15) and b(15) and sum17(15));
            when ALU_AND =>
                res <= a and b;
            when ALU_OR =>
                res <= a or b;
            -- XOR extension (Jason), R-type funct 111
            when ALU_XOR =>
                res <= a xor b;
            when ALU_SLL =>
                res <= a(14 downto 0) & '0';
            when ALU_SRL =>
                res <= '0' & a(15 downto 1);
            -- SRA extension (Shaliah), opcode 1000
            when ALU_SRA =>
                res <= a(15) & a(15 downto 1);
            when ALU_SLT =>
                if signed(a) < signed(b) then
                    res <= x"0001";
                end if;
            when others =>
                res <= (others => '0');
        end case;
    end process;

    result <= res;
    zero   <= '1' when res = x"0000" else '0';

end architecture;
