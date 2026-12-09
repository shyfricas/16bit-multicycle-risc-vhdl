--  Shaliah Fricas
--  ENGIN 341 Final Project - processor top level (integration)
--  Holding registers IR, A, B, ALUOut and MDR carry values between states.

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.cpu_pkg.all;

entity cpu_top is
    generic (
        PROGRAM  : integer := 1;
        START_PC : std_logic_vector(7 downto 0) := x"00");
    port (
        clk, rst  : in  std_logic;
        ce        : in  std_logic := '1';     -- 1 = advance one cycle on this clock edge
        halted    : out std_logic;
        pc_out    : out std_logic_vector(7 downto 0);
        state_out : out integer range 0 to 12;
        dbg_addr  : in  std_logic_vector(7 downto 0);   -- memory viewer / testbench
        dbg_data  : out word_t);
end entity;

architecture structural of cpu_top is
    -- control
    signal ir_write, pc_write, off_sel, branch, alu_src_b, ext_op : std_logic;
    signal reg_dst, mem_to_reg, reg_write, mem_write : std_logic;
    signal halted_i : std_logic; -- freeze temporary registers after HALT
    signal pc_src : std_logic_vector(1 downto 0);
    signal alu_op : std_logic_vector(3 downto 0);

    -- datapath
    signal pc : std_logic_vector(7 downto 0);
    signal instr, ir, a_reg, b_reg, alu_out_reg, mdr : word_t := (others => '0');
    signal opcode : std_logic_vector(3 downto 0);
    signal rs, rt, rd, funct, wa : std_logic_vector(2 downto 0);
    signal imm6 : std_logic_vector(5 downto 0);
    signal off12 : std_logic_vector(11 downto 0);
    signal imm_ext, rd1, rd2, alu_b, alu_res, wd, dmem_out : word_t;
    signal zero, carry, overflow : std_logic;
begin

    u_fetch : entity work.fetch_unit
        generic map (START_PC => START_PC)
        port map (clk => clk, rst => rst, ce => ce, pc_write => pc_write, branch => branch,
                  zero => zero, pc_src => pc_src, off_sel => off_sel,
                  imm6 => imm6, off12 => off12, pc => pc);

    u_imem : entity work.prog_mem
        generic map (PROGRAM => PROGRAM)
        port map (addr => pc, dout => instr);

    u_decode : entity work.decode_unit
        port map (ir => ir, ext_op => ext_op, opcode => opcode, rs => rs, rt => rt,
                  rd => rd, funct => funct, imm6 => imm6, off12 => off12, imm_ext => imm_ext);

    u_ctrl : entity work.control_unit
        port map (clk => clk, rst => rst, ce => ce, opcode => opcode, funct => funct,
                  ir_write => ir_write, pc_write => pc_write, pc_src => pc_src,
                  off_sel => off_sel, branch => branch, alu_src_b => alu_src_b,
                  ext_op => ext_op, alu_op => alu_op, reg_dst => reg_dst,
                  mem_to_reg => mem_to_reg, reg_write => reg_write,
                  mem_write => mem_write, halted => halted_i, state_num => state_out);

    -- RegDst and MemToReg multiplexers
    wa <= rd when reg_dst = '1' else rt;
    wd <= mdr when mem_to_reg = '1' else alu_out_reg;

    u_rf : entity work.regfile
        port map (clk => clk, rst => rst, ce => ce, we => reg_write, ra1 => rs, ra2 => rt,
                  wa => wa, wd => wd, rd1 => rd1, rd2 => rd2);

    -- ALUSrcB multiplexer
    alu_b <= imm_ext when alu_src_b = '1' else b_reg;

    u_alu : entity work.alu
        port map (a => a_reg, b => alu_b, alu_op => alu_op, result => alu_res,
                  zero => zero, carry => carry, overflow => overflow);

    u_dmem : entity work.data_mem
        port map (clk => clk, ce => ce, we => mem_write, addr => alu_out_reg(7 downto 0),
                  din => b_reg, dout => dmem_out, dbg_addr => dbg_addr, dbg_dout => dbg_data);

    -- holding registers. IR loads only in FETCH; A, B, ALUOut and MDR load every
    -- enabled non-HALT clock; each value is used after it is captured.
    process (clk, rst)
    begin
        if rst = '1' then
            ir          <= (others => '0');
            a_reg       <= (others => '0');
            b_reg       <= (others => '0');
            alu_out_reg <= (others => '0');
            mdr         <= (others => '0');
        elsif rising_edge(clk) then
            if ce = '1' and halted_i = '0' then
                if ir_write = '1' then
                    ir <= instr;
                end if;
                a_reg       <= rd1;
                b_reg       <= rd2;
                alu_out_reg <= alu_res;
                mdr         <= dmem_out;
            end if;
        end if;
    end process;

    halted <= halted_i;
    pc_out <= pc;

end architecture;
