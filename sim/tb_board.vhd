--  Shaliah Fricas
--  ENGIN 341 Final Project - board wrapper testbench
--  Uses a fake slow clock (CLK_HZ = 1000) so debouncing and run mode finish quickly.
--  Checks reset, single stepping, run mode to HALT, the bank button and the display.

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.cpu_pkg.all;

entity tb_board is
end entity;

architecture sim of tb_board is
    constant T : time := 10 ns;
    signal clk  : std_logic := '0';
    signal btn  : std_logic_vector(3 downto 0) := (others => '0');
    signal sw   : std_logic_vector(3 downto 0) := (others => '0');
    signal led  : std_logic_vector(3 downto 0);
    signal seg  : std_logic_vector(6 downto 0);
    signal sel  : std_logic;
    signal done : boolean := false;
begin

    clk <= not clk after T / 2 when not done else '0';

    dut : entity work.board_top
        generic map (PROGRAM => 2, CLK_HZ => 1000, RUN_HZ => 100, DEBOUNCE_MS => 10,
                     REFRESH_BITS => 4, SWAP_DIGITS => false)
        port map (clk => clk, btn => btn, sw => sw, led => led, ssd_seg => seg, ssd_sel => sel);

    process
        variable errors : integer := 0;

        -- hold a button long enough to pass the debouncer, then release it
        procedure press(i : integer) is
        begin
            btn(i) <= '1';
            for k in 1 to 20 loop wait until rising_edge(clk); end loop;
            btn(i) <= '0';
            for k in 1 to 20 loop wait until rising_edge(clk); end loop;
        end procedure;

        -- read both digits off the multiplexed display
        procedure read_display(hi, lo : out std_logic_vector(6 downto 0)) is
        begin
            wait until sel = '1'; wait for 1 ns; hi := seg;
            wait until sel = '0'; wait for 1 ns; lo := seg;
        end procedure;

        procedure check_display(what : string; exp_hi, exp_lo : std_logic_vector(6 downto 0)) is
            variable hi, lo : std_logic_vector(6 downto 0);
        begin
            read_display(hi, lo);
            if hi = exp_hi and lo = exp_lo then
                report what & ": display ok";
            else
                report what & ": display wrong  MISMATCH" severity error;
                errors := errors + 1;
            end if;
        end procedure;

        constant SEG_0 : std_logic_vector(6 downto 0) := "0111111";
        constant SEG_8 : std_logic_vector(6 downto 0) := "1111111";
        constant SEG_D : std_logic_vector(6 downto 0) := "1011110";
        constant SEG_F : std_logic_vector(6 downto 0) := "1110001";
    begin
        -- reset
        press(0);
        assert led(0) = '0' report "HALT LED on after reset" severity error;

        -- single step: FETCH is state 0, so LED3 is on now and goes off after one step
        if led(3) /= '1' then
            report "LED3 should be on in FETCH after reset  MISMATCH" severity error; errors := errors + 1;
        end if;
        press(1);
        if led(3) /= '0' then
            report "one step did not leave FETCH  MISMATCH" severity error; errors := errors + 1;
        end if;
        press(1); press(1); press(1);   -- finish the first ADDI (4 cycles total)
        if led(3) /= '1' then
            report "after 4 steps the CPU should be back in FETCH  MISMATCH" severity error; errors := errors + 1;
        else
            report "single step: 4 presses = one ADDI, back in FETCH";
        end if;

        -- run mode until HALT
        sw(3) <= '1';
        wait until led(0) = '1' for 2 sec;
        if led(0) /= '1' then
            report "run mode never reached HALT  MISMATCH" severity error; errors := errors + 1;
        else
            report "run mode: HALT LED on";
        end if;
        sw(3) <= '0';

        -- memory viewer: word 8 (address 16) = Fib[7] = 13 = 0x0D
        press(2);            -- bank 1 -> words 8-15
        sw(2 downto 0) <= "000";
        for k in 1 to 5 loop wait until rising_edge(clk); end loop;
        check_display("mem[16] = 0x0D", SEG_0, SEG_D);

        -- word 9 (address 18) = result = 143 = 0x8F
        sw(2 downto 0) <= "001";
        for k in 1 to 5 loop wait until rising_edge(clk); end loop;
        check_display("mem[18] = 0x8F", SEG_8, SEG_F);

        -- holding BTN3 shows the high byte of 0x008F, which is 00
        btn(3) <= '1';
        for k in 1 to 20 loop wait until rising_edge(clk); end loop;
        check_display("mem[18] high byte = 0x00", SEG_0, SEG_0);
        btn(3) <= '0';

        if errors = 0 then
            report "Board wrapper testbench: PASS";
        else
            report "Board wrapper testbench: FAIL (" & integer'image(errors) & " errors)" severity error;
        end if;
        done <= true;
        wait;
    end process;

end architecture;
