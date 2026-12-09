--  Shaliah Fricas
--  ENGIN 341 Final Project - register file (8 x 16 bits, R0 always 0)

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.cpu_pkg.all;

entity regfile is
    port (
        clk, rst : in  std_logic;
        ce       : in  std_logic := '1';
        we       : in  std_logic;
        ra1, ra2 : in  std_logic_vector(2 downto 0);   -- read addresses (rs, rt)
        wa       : in  std_logic_vector(2 downto 0);   -- write address (rt or rd)
        wd       : in  word_t;
        rd1, rd2 : out word_t);
end entity;

architecture rtl of regfile is
    type regs_t is array (0 to 7) of word_t;
    signal regs : regs_t := (others => (others => '0'));
begin

    -- synchronous write, writes to R0 are ignored
    process (clk, rst)
    begin
        if rst = '1' then
            regs <= (others => (others => '0'));
        elsif rising_edge(clk) then
            if ce = '1' and we = '1' and wa /= "000" then
                regs(to_integer(unsigned(wa))) <= wd;
            end if;
        end if;
    end process;

    -- combinational reads
    rd1 <= (others => '0') when ra1 = "000" else regs(to_integer(unsigned(ra1)));
    rd2 <= (others => '0') when ra2 = "000" else regs(to_integer(unsigned(ra2)));

end architecture;
