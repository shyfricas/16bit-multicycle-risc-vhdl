--  Shaliah Fricas
--  ENGIN 341 Final Project - program memory and data memory
--  Both are byte addressed with 8-bit addresses and hold 128 16-bit words.
--  Word index = addr(7 downto 1), so instructions and data sit at even addresses.

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.cpu_pkg.all;

-- program memory: read-only, loaded from the program chosen by the PROGRAM generic
entity prog_mem is
    generic (PROGRAM : integer := 1);
    port (
        addr : in  std_logic_vector(7 downto 0);
        dout : out word_t);
end entity;

architecture rtl of prog_mem is
    constant ROM : mem_t := select_program(PROGRAM);
begin
    dout <= ROM(to_integer(unsigned(addr(7 downto 1))));
end architecture;


library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.cpu_pkg.all;

-- data memory: combinational read, synchronous write, plus a second read
-- port (dbg) for the testbench checks and the board's memory viewer
entity data_mem is
    port (
        clk      : in  std_logic;
        ce       : in  std_logic := '1';
        we       : in  std_logic;
        addr     : in  std_logic_vector(7 downto 0);
        din      : in  word_t;
        dout     : out word_t;
        dbg_addr : in  std_logic_vector(7 downto 0);
        dbg_dout : out word_t);
end entity;

architecture rtl of data_mem is
    signal ram : mem_t := (others => (others => '0'));
begin

    process (clk)
    begin
        if rising_edge(clk) then
            if ce = '1' and we = '1' then
                ram(to_integer(unsigned(addr(7 downto 1)))) <= din;
            end if;
        end if;
    end process;

    dout     <= ram(to_integer(unsigned(addr(7 downto 1))));
    dbg_dout <= ram(to_integer(unsigned(dbg_addr(7 downto 1))));

end architecture;
