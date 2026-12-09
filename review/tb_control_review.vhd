-- Assisted verification supplement for Valeria Lindado. Team RTL is unchanged.
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.cpu_pkg.all;

entity tb_control_review is
    generic (ENABLE_ORI : boolean := true);
end entity;
architecture sim of tb_control_review is
    signal clk : std_logic := '0';
    signal rst : std_logic := '1';
    signal ce : std_logic := '1';
    signal opcode : std_logic_vector(3 downto 0) := OP_RTYPE;
    signal funct : std_logic_vector(2 downto 0) := "000";
    signal ir_write, pc_write, off_sel, branch, alu_src_b, ext_op : std_logic;
    signal reg_dst, mem_to_reg, reg_write, mem_write, halted : std_logic;
    signal pc_src : std_logic_vector(1 downto 0);
    signal alu_op : std_logic_vector(3 downto 0);
    signal state : integer range 0 to 12;
    signal case_number : integer := 0;
    signal done : boolean := false;
    type path_t is array(natural range <>) of integer;
begin
    clk <= not clk after 5 ns when not done else '0';
    dut: entity work.control_unit port map(clk,rst,ce,opcode,funct,
      ir_write,pc_write,pc_src,off_sel,branch,alu_src_b,ext_op,alu_op,
      reg_dst,mem_to_reg,reg_write,mem_write,halted,state);
    process
        variable checks : natural := 0;
        variable op : std_logic_vector(3 downto 0);
        variable steps : natural;
        impure function controls return std_logic_vector is
        begin
            return ir_write & pc_write & branch & alu_src_b & ext_op &
              reg_dst & mem_to_reg & reg_write & mem_write & halted;
        end;
        procedure check_state(st: integer) is
            variable bits : std_logic_vector(9 downto 0) := (others=>'0');
            variable a : std_logic_vector(3 downto 0) := ALU_ADD;
            variable ps : std_logic_vector(1 downto 0) := "00";
            variable os : std_logic := '0';
        begin
            case st is
                when 0 => bits := "1100000000";
                when 2 => if opcode=OP_SRA then a := ALU_SRA; else a := '0' & funct; end if;
                when 3 =>
                    if opcode=OP_ANDI then bits:="0001000000"; a:=ALU_AND;
                    elsif opcode="1001" and ENABLE_ORI then bits:="0001000000"; a:=ALU_OR;
                    else bits:="0001100000"; end if;
                when 4 => bits := "0000010100";
                when 5 => bits := "0000000100";
                when 7 => bits := "0000001100";
                when 8 => bits := "0000000010";
                when 9 => bits := "0010000000"; a:=ALU_SUB; ps:="01";
                when 10 => bits := "0100000000"; ps:="01"; os:='1';
                when 12 => bits := "0000000001";
                when others => null;
            end case;
            assert state=st report "CONTROL state mismatch expected S" & integer'image(st) severity failure;
            assert controls=bits report "CONTROL enables/defaults mismatch at S" & integer'image(st) severity failure;
            assert alu_op=a and pc_src=ps and off_sel=os
              report "CONTROL ALUOp/PCSrc/OffSel mismatch at S" & integer'image(st) severity failure;
            checks:=checks+1;
        end;
        procedure edge is
        begin wait until rising_edge(clk); wait for 1 ns; end;
        procedure reset_check is
        begin
            wait until falling_edge(clk); wait for 1 ns;
            ce<='0'; rst<='1'; wait for 1 ns;
            check_state(0);
            edge; check_state(0);
            wait until falling_edge(clk); rst<='0'; ce<='1'; wait for 1 ns;
        end;
        procedure run_path(code:std_logic_vector(3 downto 0); f:integer; p:path_t) is
        begin
            reset_check;
            opcode<=code; funct<=std_logic_vector(to_unsigned(f,3)); wait for 1 ns;
            for i in p'range loop
                check_state(p(i));
                -- Hold every state, including writeback, with ce=0.
                ce<='0'; edge; check_state(p(i)); edge; check_state(p(i));
                ce<='1'; edge;
            end loop;
            if p(p'high)=12 then check_state(12); else check_state(0); end if;
            report "CONTROL checked opcode=" & integer'image(to_integer(unsigned(code))) &
              " funct=" & integer'image(f) & " path and two-cycle stalls";
            case_number<=case_number+1;
        end;
    begin
        wait for 1 ns; check_state(0);
        for f in 0 to 7 loop run_path(OP_RTYPE,f,(0,1,2,4)); end loop;  -- funct 7 = XOR
        run_path(OP_ADDI,0,(0,1,3,5));
        run_path(OP_ANDI,0,(0,1,3,5));
        run_path(OP_LW,0,(0,1,3,6,7));
        run_path(OP_SW,0,(0,1,3,8));
        run_path(OP_BEQ,0,(0,1,9));
        run_path(OP_J,0,(0,1,10));
        run_path(OP_HALT,0,(0,1,12));
        for n in 8 to 15 loop
            op:=std_logic_vector(to_unsigned(n,4));
            if n=8 then run_path(op,0,(0,1,2,4));                    -- SRA (R-format path)
            elsif n=9 and ENABLE_ORI then run_path(op,0,(0,1,3,5));
            else run_path(op,0,(0,1,12)); end if;
        end loop;
        -- Assert asynchronous reset from every reachable state with ce disabled.
        for target in 0 to 12 loop
            if target/=11 then
                reset_check; op:=OP_RTYPE;
                case target is
                    when 3|5 => op:=OP_ADDI;
                    when 6|7 => op:=OP_LW;
                    when 8 => op:=OP_SW;
                    when 9 => op:=OP_BEQ;
                    when 10 => op:=OP_J;
                    when 12 => op:=OP_HALT;
                    when others => null;
                end case;
                opcode<=op; wait for 1 ns;
                case target is
                    when 0 => steps:=0;
                    when 1 => steps:=1;
                    when 4|5|6|8 => steps:=3;
                    when 7 => steps:=4;
                    when others => steps:=2;
                end case;
                for k in 1 to steps loop edge; end loop;
                check_state(target); reset_check;
                report "CONTROL asynchronous reset from S" & integer'image(target) & " checked";
            end if;
        end loop;
        report "Control review: PASS (" & integer'image(checks) & " full-output checks; 12 reset origins)";
        done<=true; wait;
    end process;
end architecture;
