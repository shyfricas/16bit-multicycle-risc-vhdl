--  Shaliah Fricas
--  ENGIN 341 Final Project - control unit testbench
--  Steps the FSM through every instruction type and checks the state path
--  and the control signals in each state against the Week 1 control table.

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.cpu_pkg.all;
use work.tb_pkg.all;

entity tb_control is
end entity;

architecture sim of tb_control is
    constant T : time := 10 ns;
    signal clk, rst : std_logic := '0';
    signal opcode : std_logic_vector(3 downto 0) := "0000";
    signal funct  : std_logic_vector(2 downto 0) := "000";
    signal ir_write, pc_write, off_sel, branch, alu_src_b, ext_op : std_logic;
    signal reg_dst, mem_to_reg, reg_write, mem_write, halted : std_logic;
    signal pc_src : std_logic_vector(1 downto 0);
    signal alu_op : std_logic_vector(3 downto 0);
    signal state : integer range 0 to 12;
    signal done : boolean := false;

    type int_arr is array (natural range <>) of integer;
begin

    clk <= not clk after T / 2 when not done else '0';

    dut : entity work.control_unit
        port map (clk => clk, rst => rst, ce => '1', opcode => opcode, funct => funct,
                  ir_write => ir_write, pc_write => pc_write, pc_src => pc_src,
                  off_sel => off_sel, branch => branch, alu_src_b => alu_src_b,
                  ext_op => ext_op, alu_op => alu_op, reg_dst => reg_dst,
                  mem_to_reg => mem_to_reg, reg_write => reg_write,
                  mem_write => mem_write, halted => halted, state_num => state);

    process
        variable errors : integer := 0;

        -- packs the 1-bit outputs into one string so a whole state is checked at once:
        -- IRWrite PCWrite Branch ALUSrcB ExtOp RegDst MemToReg RegWrite MemWrite Halted
        impure function sigs return string is
            function b(s : std_logic) return character is
            begin
                if s = '1' then return '1'; else return '0'; end if;
            end function;
        begin
            return b(ir_write) & b(pc_write) & b(branch) & b(alu_src_b) & b(ext_op) &
                   b(reg_dst) & b(mem_to_reg) & b(reg_write) & b(mem_write) & b(halted);
        end function;

        procedure expect_state(name : string; st : integer; exp_sigs : string;
                               exp_alu : std_logic_vector(3 downto 0)) is
        begin
            if state /= st or sigs /= exp_sigs or alu_op /= exp_alu then
                report name & ": state S" & integer'image(state) & " signals " & sigs &
                       " expected S" & integer'image(st) & " " & exp_sigs & "  MISMATCH" severity error;
                errors := errors + 1;
            end if;
        end procedure;

        -- run one instruction from FETCH and check every state on its path
        procedure run_instr(name : string; op : std_logic_vector(3 downto 0);
                            path : int_arr; sig_list : string; alu_list : string) is
            variable k : integer;
        begin
            opcode <= op;
            for i in path'range loop
                wait for 1 ns;
                k := i - path'low;
                expect_state(name, path(i), sig_list(k * 10 + 1 to k * 10 + 10),
                             std_logic_vector(to_unsigned(character'pos(alu_list(k + 1)) - character'pos('0'), 4)));
                wait until rising_edge(clk);
            end loop;
            wait for 1 ns;
            report name & ": " & integer'image(path'length) & " cycles, state path ok";
        end procedure;
    begin
        rst <= '1'; wait for T; wait until falling_edge(clk); rst <= '0';

        -- signal strings are 10 bits per state, ALU codes are one digit per state
        -- FETCH = 1100000000, DECODE = 0000000000
        funct <= "001";   -- SUB
        run_instr("R-type (SUB)", OP_RTYPE, (0, 1, 2, 4),
                  "1100000000" & "0000000000" & "0000000000" & "0000010100", "0010");
        run_instr("ADDI", OP_ADDI, (0, 1, 3, 5),
                  "1100000000" & "0000000000" & "0001100000" & "0000000100", "0000");
        run_instr("ANDI", OP_ANDI, (0, 1, 3, 5),
                  "1100000000" & "0000000000" & "0001000000" & "0000000100", "0020");
        run_instr("LW", OP_LW, (0, 1, 3, 6, 7),
                  "1100000000" & "0000000000" & "0001100000" & "0000000000" & "0000001100", "00000");
        run_instr("SW", OP_SW, (0, 1, 3, 8),
                  "1100000000" & "0000000000" & "0001100000" & "0000000010", "0000");
        run_instr("BEQ", OP_BEQ, (0, 1, 9),
                  "1100000000" & "0000000000" & "0010000000", "001");
        run_instr("J", OP_J, (0, 1, 10),
                  "1100000000" & "0000000000" & "0100000000", "000");

        -- extra checks on the multi-bit signals in BEQ and J
        opcode <= OP_BEQ; wait until rising_edge(clk); wait until rising_edge(clk); wait for 1 ns;
        if pc_src /= "01" or off_sel /= '0' then
            report "BEQ: PCSrc/OffSel wrong  MISMATCH" severity error; errors := errors + 1;
        end if;
        wait until rising_edge(clk);
        opcode <= OP_J; wait until rising_edge(clk); wait until rising_edge(clk); wait for 1 ns;
        if pc_src /= "01" or off_sel /= '1' then
            report "J: PCSrc/OffSel wrong  MISMATCH" severity error; errors := errors + 1;
        end if;
        report "BEQ uses PCSrc = 01, OffSel = 0; J uses PCSrc = 01, OffSel = 1";
        wait until rising_edge(clk); wait for 1 ns;

        -- HALT: reaches S12 and stays there
        opcode <= OP_HALT;
        wait until rising_edge(clk); wait until rising_edge(clk);
        for i in 1 to 5 loop
            wait until rising_edge(clk);
        end loop;
        wait for 1 ns;
        expect_state("HALT", 12, "0000000001", "0000");
        report "HALT: stays in S12 with Halted = 1";

        -- reset leaves HALT
        rst <= '1'; wait for 1 ns; rst <= '0';
        if state /= 0 then
            report "reset did not return to S0  MISMATCH" severity error; errors := errors + 1;
        else
            report "reset returns the FSM to S0";
        end if;

        if errors = 0 then
            report "Control unit testbench: PASS";
        else
            report "Control unit testbench: FAIL (" & integer'image(errors) & " errors)" severity error;
        end if;
        done <= true;
        wait;
    end process;

end architecture;
