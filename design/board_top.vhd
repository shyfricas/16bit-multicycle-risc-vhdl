--  Shaliah Fricas
--  ENGIN 341 Final Project - board I/O wrapper for the original Zybo (Section 7)
--
--  BTN0  reset
--  BTN1  single step: one press = one processor clock cycle (when SW3 is off)
--  BTN2  memory viewer bank: words 0-7 or words 8-15 (LED2 on = words 8-15)
--  BTN3  hold to show the high byte of the word instead of the low byte
--  SW3   run mode: on = free-running at RUN_HZ, off = single step
--  SW2-0 memory viewer word select inside the bank
--        byte address = 2 x (8 x bank + SW2..SW0)
--  LED0  HALT reached
--  LED1  run mode on
--  LED2  bank (on = words 8-15)
--  LED3  processor is in FETCH, so each new instruction blinks it when stepping
--  PmodSSD (J1 on JB top row, J2 on JC top row) shows the selected byte in hex

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.cpu_pkg.all;

entity board_top is
    generic (
        PROGRAM       : integer := 2;
        CLK_HZ        : integer := 125_000_000;
        RUN_HZ        : integer := 8;          -- processor cycles per second in run mode
        DEBOUNCE_MS   : integer := 10;
        REFRESH_BITS  : integer := 17;         -- 125 MHz / 2^17 = about 950 Hz digit switching
        SWAP_DIGITS   : boolean := false);     -- set true if the two digits show in reverse order
    port (
        clk  : in  std_logic;                        -- 125 MHz
        btn  : in  std_logic_vector(3 downto 0);
        sw   : in  std_logic_vector(3 downto 0);
        led  : out std_logic_vector(3 downto 0);
        ssd_seg : out std_logic_vector(6 downto 0);  -- segments A..G, active high
        ssd_sel : out std_logic);                    -- digit select (PmodSSD pin C)
end entity;

architecture rtl of board_top is
    constant DB_COUNT  : integer := CLK_HZ / 1000 * DEBOUNCE_MS;
    constant RUN_COUNT : integer := CLK_HZ / RUN_HZ;

    -- button synchronizers and debouncers
    signal btn_s1, btn_s2, btn_db, btn_db_prev : std_logic_vector(3 downto 0) := (others => '0');
    type cnt_arr is array (0 to 3) of integer range 0 to DB_COUNT;
    signal db_cnt : cnt_arr := (others => 0);
    signal sw_s1, sw_s2 : std_logic_vector(3 downto 0) := (others => '0');

    signal rst, step_pulse, bank_pulse : std_logic;
    signal run_cnt  : integer range 0 to RUN_COUNT := 0;
    signal run_tick : std_logic := '0';
    signal ce       : std_logic;
    signal bank     : std_logic := '0';

    -- processor
    signal halted   : std_logic;
    signal pc       : std_logic_vector(7 downto 0);
    signal state    : integer range 0 to 12;
    signal dbg_addr : std_logic_vector(7 downto 0);
    signal dbg_data : word_t;

    -- display
    signal refresh  : unsigned(REFRESH_BITS - 1 downto 0) := (others => '0');
    signal show     : std_logic_vector(7 downto 0);
    signal nibble   : std_logic_vector(3 downto 0);
    signal digit    : std_logic;

    function hex7(n : std_logic_vector(3 downto 0)) return std_logic_vector is
    begin
        -- bit order G F E D C B A
        case n is
            when x"0" => return "0111111";
            when x"1" => return "0000110";
            when x"2" => return "1011011";
            when x"3" => return "1001111";
            when x"4" => return "1100110";
            when x"5" => return "1101101";
            when x"6" => return "1111101";
            when x"7" => return "0000111";
            when x"8" => return "1111111";
            when x"9" => return "1101111";
            when x"A" => return "1110111";
            when x"B" => return "1111100";
            when x"C" => return "0111001";
            when x"D" => return "1011110";
            when x"E" => return "1111001";
            when others => return "1110001";   -- F
        end case;
    end function;
begin

    -- synchronize the buttons and switches to the clock, then debounce the buttons
    -- (a button only changes state after it reads the same value for DEBOUNCE_MS)
    process (clk)
    begin
        if rising_edge(clk) then
            btn_s1 <= btn;  btn_s2 <= btn_s1;
            sw_s1  <= sw;   sw_s2  <= sw_s1;
            btn_db_prev <= btn_db;
            for i in 0 to 3 loop
                if btn_s2(i) = btn_db(i) then
                    db_cnt(i) <= 0;
                elsif db_cnt(i) = DB_COUNT then
                    btn_db(i) <= btn_s2(i);
                    db_cnt(i) <= 0;
                else
                    db_cnt(i) <= db_cnt(i) + 1;
                end if;
            end loop;
        end if;
    end process;

    rst        <= btn_db(0);
    step_pulse <= btn_db(1) and not btn_db_prev(1);   -- one clock wide, on the press
    bank_pulse <= btn_db(2) and not btn_db_prev(2);

    -- slow tick for run mode (one clock wide, RUN_HZ times per second)
    process (clk)
    begin
        if rising_edge(clk) then
            run_tick <= '0';
            if run_cnt = RUN_COUNT - 1 then
                run_cnt  <= 0;
                run_tick <= '1';
            else
                run_cnt <= run_cnt + 1;
            end if;
            if bank_pulse = '1' then
                bank <= not bank;
            end if;
        end if;
    end process;

    -- the processor runs on the 125 MHz clock and only advances when ce = 1
    ce <= run_tick when sw_s2(3) = '1' else step_pulse;

    u_cpu : entity work.cpu_top
        generic map (PROGRAM => PROGRAM, START_PC => x"00")
        port map (clk => clk, rst => rst, ce => ce, halted => halted, pc_out => pc,
                  state_out => state, dbg_addr => dbg_addr, dbg_data => dbg_data);

    -- memory viewer: word index = bank & SW2..SW0, byte address = 2 x word index
    dbg_addr <= "000" & bank & sw_s2(2 downto 0) & '0';
    show     <= dbg_data(15 downto 8) when btn_db(3) = '1' else dbg_data(7 downto 0);

    -- seven-segment multiplexing: alternate the two digits about 950 times a second
    process (clk)
    begin
        if rising_edge(clk) then
            refresh <= refresh + 1;
        end if;
    end process;

    digit   <= refresh(REFRESH_BITS - 1);
    nibble  <= show(7 downto 4) when digit = '1' else show(3 downto 0);
    ssd_seg <= hex7(nibble);
    ssd_sel <= not digit when SWAP_DIGITS else digit;

    led(0) <= halted;
    led(1) <= sw_s2(3);
    led(2) <= bank;
    led(3) <= '1' when state = 0 else '0';

end architecture;
