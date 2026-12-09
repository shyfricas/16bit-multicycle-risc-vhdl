--  Shaliah Fricas
--  ENGIN 341 Final Project - control unit (multicycle FSM from the SM chart)
--  State names follow the Week 1 report: S0 FETCH ... S12 HALT.
--  S9 BR, S10 JMP and S12 HALT are used; S11 (JR) is not part of our ISA.

library ieee;
use ieee.std_logic_1164.all;
use work.cpu_pkg.all;

entity control_unit is
    port (
        clk, rst  : in  std_logic;
        ce        : in  std_logic := '1';
        opcode    : in  std_logic_vector(3 downto 0);
        funct     : in  std_logic_vector(2 downto 0);
        ir_write  : out std_logic;
        pc_write  : out std_logic;
        pc_src    : out std_logic_vector(1 downto 0);
        off_sel   : out std_logic;
        branch    : out std_logic;
        alu_src_b : out std_logic;
        ext_op    : out std_logic;
        alu_op    : out std_logic_vector(3 downto 0);
        reg_dst   : out std_logic;
        mem_to_reg: out std_logic;
        reg_write : out std_logic;
        mem_write : out std_logic;
        halted    : out std_logic;
        state_num : out integer range 0 to 12);      -- for waveforms and the board display
end entity;

architecture rtl of control_unit is
    type state_t is (S0_FETCH, S1_DECODE, S2_EX_R, S3_EX_I, S4_WB_R, S5_WB_I,
                     S6_MEM_RD, S7_WB_MEM, S8_MEM_WR, S9_BR, S10_JMP, S12_HALT);
    signal state, next_state : state_t;
begin

    -- state register
    process (clk, rst)
    begin
        if rst = '1' then
            state <= S0_FETCH;
        elsif rising_edge(clk) then
            if ce = '1' then
                state <= next_state;
            end if;
        end if;
    end process;

    -- next-state logic
    process (state, opcode)
    begin
        next_state <= S0_FETCH;
        case state is
            when S0_FETCH =>
                next_state <= S1_DECODE;
            when S1_DECODE =>
                case opcode is
                    when OP_RTYPE | OP_SRA                    => next_state <= S2_EX_R;
                    when OP_ADDI | OP_ANDI | OP_ORI | OP_LW | OP_SW => next_state <= S3_EX_I;
                    when OP_BEQ                      => next_state <= S9_BR;
                    when OP_J                        => next_state <= S10_JMP;
                    when others                      => next_state <= S12_HALT;  -- HALT and unused opcodes
                end case;
            when S2_EX_R   => next_state <= S4_WB_R;
            when S3_EX_I =>
                if opcode = OP_LW then
                    next_state <= S6_MEM_RD;
                elsif opcode = OP_SW then
                    next_state <= S8_MEM_WR;
                else
                    next_state <= S5_WB_I;
                end if;
            when S6_MEM_RD => next_state <= S7_WB_MEM;
            when S12_HALT  => next_state <= S12_HALT;   -- hold until reset
            when others    => next_state <= S0_FETCH;   -- S4, S5, S7, S8, S9, S10
        end case;
    end process;

    -- output logic (Moore). Every output gets a default first, so a state
    -- only lists the signals it turns on and nothing stays high by accident.
    process (state, opcode, funct)
    begin
        ir_write   <= '0';
        pc_write   <= '0';
        pc_src     <= "00";
        off_sel    <= '0';
        branch     <= '0';
        alu_src_b  <= '0';
        ext_op     <= '0';
        alu_op     <= ALU_ADD;
        reg_dst    <= '0';
        mem_to_reg <= '0';
        reg_write  <= '0';
        mem_write  <= '0';
        halted     <= '0';

        case state is
            when S0_FETCH =>
                ir_write <= '1';
                pc_write <= '1';                 -- PC <- PC + 2
            when S1_DECODE =>
                null;                            -- A, B load from the register file
            when S2_EX_R =>
                if opcode = OP_SRA then
                    alu_op <= ALU_SRA;           -- SRA has its own opcode, so pick the shift directly
                else
                    alu_op <= '0' & funct;       -- ALUOut <- A op B
                end if;           
            when S3_EX_I =>
                alu_src_b <= '1';
                if opcode = OP_ANDI then
                    ext_op <= '0';               -- ANDI zero-extends
                    alu_op <= ALU_AND;
                elsif opcode = OP_ORI then
                    ext_op <= '0';               -- ORI uses the existing zero extender
                    alu_op <= ALU_OR;
                else
                    ext_op <= '1';               -- ADDI, LW, SW sign-extend
                    alu_op <= ALU_ADD;
                end if;
            when S4_WB_R =>
                reg_dst   <= '1';                -- R[rd] <- ALUOut
                reg_write <= '1';
            when S5_WB_I =>
                reg_write <= '1';                -- R[rt] <- ALUOut
            when S6_MEM_RD =>
                null;                            -- MDR <- DMEM[ALUOut]
            when S7_WB_MEM =>
                mem_to_reg <= '1';               -- R[rt] <- MDR
                reg_write  <= '1';
            when S8_MEM_WR =>
                mem_write <= '1';                -- DMEM[ALUOut] <- B
            when S9_BR =>
                alu_op <= ALU_SUB;               -- Zero = (A = B)
                branch <= '1';
                pc_src <= "01";
            when S10_JMP =>
                pc_write <= '1';
                pc_src   <= "01";
                off_sel  <= '1';
            when S12_HALT =>
                halted <= '1';
        end case;
    end process;

    with state select
        state_num <= 0  when S0_FETCH,  1  when S1_DECODE, 2 when S2_EX_R,
                     3  when S3_EX_I,   4  when S4_WB_R,   5 when S5_WB_I,
                     6  when S6_MEM_RD, 7  when S7_WB_MEM, 8 when S8_MEM_WR,
                     9  when S9_BR,     10 when S10_JMP,   12 when S12_HALT;

end architecture;
