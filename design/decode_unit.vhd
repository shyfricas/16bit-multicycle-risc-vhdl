--  Shaliah Fricas
--  ENGIN 341 Final Project - instruction decode unit
--  Splits the instruction register into its fields and extends the immediate.

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.cpu_pkg.all;

entity decode_unit is
    port (
        ir      : in  word_t;
        ext_op  : in  std_logic;                      -- 1 = sign-extend, 0 = zero-extend
        opcode  : out std_logic_vector(3 downto 0);
        rs, rt  : out std_logic_vector(2 downto 0);
        rd      : out std_logic_vector(2 downto 0);
        funct   : out std_logic_vector(2 downto 0);
        imm6    : out std_logic_vector(5 downto 0);
        off12   : out std_logic_vector(11 downto 0);
        imm_ext : out word_t);
end entity;

architecture rtl of decode_unit is
begin
    opcode <= ir(15 downto 12);
    rs     <= ir(11 downto 9);
    rt     <= ir(8 downto 6);
    rd     <= ir(5 downto 3);
    funct  <= ir(2 downto 0);
    imm6   <= ir(5 downto 0);
    off12  <= ir(11 downto 0);

    imm_ext <= std_logic_vector(resize(signed(ir(5 downto 0)), 16)) when ext_op = '1' else
               std_logic_vector(resize(unsigned(ir(5 downto 0)), 16));
end architecture;
