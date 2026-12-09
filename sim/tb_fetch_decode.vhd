--  Shaliah Fricas
--  ENGIN 341 Final Project - fetch unit and decode unit testbenches

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.cpu_pkg.all;
use work.tb_pkg.all;

entity tb_fetch is
end entity;

architecture sim of tb_fetch is
    constant T : time := 10 ns;
    signal clk, rst : std_logic := '0';
    signal pc_write, branch, zero, off_sel : std_logic := '0';
    signal pc_src : std_logic_vector(1 downto 0) := "00";
    signal imm6 : std_logic_vector(5 downto 0) := (others => '0');
    signal off12 : std_logic_vector(11 downto 0) := (others => '0');
    signal pc : std_logic_vector(7 downto 0);
    signal done : boolean := false;
begin

    clk <= not clk after T / 2 when not done else '0';

    dut : entity work.fetch_unit
        port map (clk => clk, rst => rst, ce => '1', pc_write => pc_write, branch => branch,
                  zero => zero, pc_src => pc_src, off_sel => off_sel,
                  imm6 => imm6, off12 => off12, pc => pc);

    process
        variable errors : integer := 0;

        procedure step_and_check(what : string; exp : integer) is
        begin
            wait until rising_edge(clk); wait for 1 ns;
            if to_integer(unsigned(pc)) = exp then
                report what & ": PC = " & integer'image(exp) & "  ok";
            else
                report what & ": PC = " & integer'image(to_integer(unsigned(pc))) &
                       " expected " & integer'image(exp) & "  MISMATCH" severity error;
                errors := errors + 1;
            end if;
        end procedure;
    begin
        rst <= '1'; wait for T; rst <= '0';
        assert pc = x"00" report "PC not 0 after reset" severity error;

        pc_write <= '1'; pc_src <= "00";
        step_and_check("PC + 2", 2);
        step_and_check("PC + 2", 4);
        pc_write <= '0';
        step_and_check("PCWrite = 0 holds", 4);

        -- branch taken: PC 4 + 2*3 = 10
        branch <= '1'; zero <= '1'; pc_src <= "01"; off_sel <= '0'; imm6 <= "000011";
        step_and_check("BEQ taken, offset +3", 10);
        -- branch not taken
        zero <= '0';
        step_and_check("BEQ not taken", 10);
        -- negative branch offset: 10 + 2*(-2) = 6
        zero <= '1'; imm6 <= "111110";
        step_and_check("BEQ taken, offset -2", 6);
        branch <= '0';

        -- jump with 12-bit offset: 6 + 2*(-3) = 0, then 0 + 2*20 = 40
        pc_write <= '1'; off_sel <= '1'; off12 <= x"FFD";
        step_and_check("J offset -3", 0);
        off12 <= x"014";
        step_and_check("J offset +20", 40);
        pc_write <= '0';

        if errors = 0 then
            report "Fetch unit testbench: PASS";
        else
            report "Fetch unit testbench: FAIL (" & integer'image(errors) & " errors)" severity error;
        end if;
        done <= true;
        wait;
    end process;

end architecture;


library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.cpu_pkg.all;
use work.tb_pkg.all;

entity tb_decode is
end entity;

architecture sim of tb_decode is
    signal ir, imm_ext : word_t := (others => '0');
    signal ext_op : std_logic := '0';
    signal opcode : std_logic_vector(3 downto 0);
    signal rs, rt, rd, funct : std_logic_vector(2 downto 0);
    signal imm6 : std_logic_vector(5 downto 0);
    signal off12 : std_logic_vector(11 downto 0);
begin

    dut : entity work.decode_unit
        port map (ir => ir, ext_op => ext_op, opcode => opcode, rs => rs, rt => rt,
                  rd => rd, funct => funct, imm6 => imm6, off12 => off12, imm_ext => imm_ext);

    process
        variable errors : integer := 0;
    begin
        -- R-type: SUB r3, r4, r5 = 0x0959
        ir <= x"0959"; wait for 1 ns;
        if opcode /= "0000" or rs /= "100" or rt /= "101" or rd /= "011" or funct /= "001" then
            report "R-type fields wrong for 0x0959  MISMATCH" severity error; errors := errors + 1;
        else
            report "SUB r3, r4, r5 (0x0959): op 0000 rs 4 rt 5 rd 3 funct 001  ok";
        end if;

        -- I-type with negative immediate: LW r5, -2(r3) = 0x377E
        ir <= x"377E"; ext_op <= '1'; wait for 1 ns;
        if opcode /= "0011" or rs /= "011" or rt /= "101" or imm_ext /= x"FFFE" then
            report "LW fields wrong, imm_ext = " & to_hex(imm_ext) & "  MISMATCH" severity error; errors := errors + 1;
        else
            report "LW r5, -2(r3) (0x377E): sign-extended imm = " & to_hex(imm_ext) & "  ok";
        end if;

        -- same bits zero-extended (what ANDI would see)
        ext_op <= '0'; wait for 1 ns;
        if imm_ext /= x"003E" then
            report "zero-extend wrong, imm_ext = " & to_hex(imm_ext) & "  MISMATCH" severity error; errors := errors + 1;
        else
            report "same imm zero-extended = " & to_hex(imm_ext) & "  ok";
        end if;

        -- J-type: J -9 = 0x5FF7
        ir <= x"5FF7"; wait for 1 ns;
        if opcode /= "0101" or off12 /= x"FF7" then
            report "J fields wrong  MISMATCH" severity error; errors := errors + 1;
        else
            report "J LOOP1 (0x5FF7): op 0101 offset 0xFF7 (-9)  ok";
        end if;

        if errors = 0 then
            report "Decode unit testbench: PASS";
        else
            report "Decode unit testbench: FAIL (" & integer'image(errors) & " errors)" severity error;
        end if;
        wait;
    end process;

end architecture;
