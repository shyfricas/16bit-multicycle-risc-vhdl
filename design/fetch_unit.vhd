--  Shaliah Fricas
--  ENGIN 341 Final Project - instruction fetch unit (PC and PC update)

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity fetch_unit is
    generic (START_PC : std_logic_vector(7 downto 0) := x"00");
    port (
        clk, rst : in  std_logic;
        ce       : in  std_logic := '1';              -- clock enable (board step/run)
        pc_write : in  std_logic;                     -- unconditional PC load
        branch   : in  std_logic;                     -- conditional PC load (BEQ)
        zero     : in  std_logic;                     -- from the ALU compare
        pc_src   : in  std_logic_vector(1 downto 0);  -- 00 = PC + 2, 01 = target
        off_sel  : in  std_logic;                     -- 0 = imm6 offset, 1 = 12-bit offset
        imm6     : in  std_logic_vector(5 downto 0);
        off12    : in  std_logic_vector(11 downto 0);
        pc       : out std_logic_vector(7 downto 0));
end entity;

architecture rtl of fetch_unit is
    signal pc_reg, pc_plus2, target, pc_next : unsigned(7 downto 0);
    signal offset  : signed(7 downto 0);
    signal pc_load : std_logic;
begin

    -- offset is counted in instructions, so it is doubled (shifted left once).
    -- Only the low 8 bits matter because addresses are 8 bits.
    offset <= resize(signed(imm6), 7) & '0' when off_sel = '0' else
              signed(off12(6 downto 0)) & '0';

    pc_plus2 <= pc_reg + 2;
    -- in BRANCH/JUMP states pc_reg already holds the address of the next instruction
    target   <= unsigned(signed(pc_reg) + offset);

    with pc_src select
        pc_next <= pc_plus2 when "00",
                   target   when "01",
                   pc_plus2 when others;   -- "10" reserved (JR is not in our ISA)

    pc_load <= pc_write or (branch and zero);

    process (clk, rst)
    begin
        if rst = '1' then
            pc_reg <= unsigned(START_PC);
        elsif rising_edge(clk) then
            if ce = '1' and pc_load = '1' then
                pc_reg <= pc_next;
            end if;
        end if;
    end process;

    pc <= std_logic_vector(pc_reg);

end architecture;
