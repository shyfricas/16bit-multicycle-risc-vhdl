-- Tests the actual control + decoder + ALU path for every immediate.
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.cpu_pkg.all;
entity tb_ori_datapath is end;
architecture sim of tb_ori_datapath is
    signal clk:std_logic:='0'; signal rst:std_logic:='1';
    signal ir,a,b,imm_ext,result:word_t:=(others=>'0');
    signal opcode,alu_op:std_logic_vector(3 downto 0);
    signal rs,rt,rd,funct:std_logic_vector(2 downto 0);
    signal imm6:std_logic_vector(5 downto 0); signal off12:std_logic_vector(11 downto 0);
    signal ir_write,pc_write,off_sel,branch,alu_src_b,ext_op:std_logic;
    signal reg_dst,mem_to_reg,reg_write,mem_write,halted,zero,carry,overflow:std_logic;
    signal pc_src:std_logic_vector(1 downto 0); signal state:integer range 0 to 12;
    signal case_number:integer:=0; signal done:boolean:=false;
    type words is array(natural range <>) of word_t;
    constant inputs:words:=(x"0000",x"FFFF",x"8000",x"7FFF",x"1234",x"FFE0",x"0020",x"0015");
begin
    clk<=not clk after 5 ns when not done else '0';
    u_dec:entity work.decode_unit port map(ir,ext_op,opcode,rs,rt,rd,funct,imm6,off12,imm_ext);
    u_ctrl:entity work.control_unit port map(clk,rst,'1',opcode,funct,
      ir_write,pc_write,pc_src,off_sel,branch,alu_src_b,ext_op,alu_op,
      reg_dst,mem_to_reg,reg_write,mem_write,halted,state);
    b<=imm_ext when alu_src_b='1' else x"A500";
    u_alu:entity work.alu port map(a,b,alu_op,result,zero,carry,overflow);
    process
        variable count:natural:=0;
        variable encoded,expected:word_t;
    begin
        wait for 1 ns;
        for p in inputs'range loop
            for n in 0 to 63 loop
                wait until falling_edge(clk); rst<='1';
                encoded:=std_logic_vector(to_unsigned(16#9000#+(p mod 8)*512+((p+1) mod 8)*64+n,16));
                ir<=encoded; a<=inputs(p); wait for 1 ns;
                rst<='0';
                wait until rising_edge(clk); wait for 1 ns;
                assert state=1 report "ORI must decode in S1" severity failure;
                wait until rising_edge(clk); wait for 1 ns;
                assert state=3 and alu_op=ALU_OR and ext_op='0' and alu_src_b='1'
                  report "ORI execute controls wrong" severity failure;
                assert rs=std_logic_vector(to_unsigned(p mod 8,3)) and
                       rt=std_logic_vector(to_unsigned((p+1) mod 8,3))
                  report "ORI decoder register fields wrong" severity failure;
                assert imm_ext=std_logic_vector(to_unsigned(n,16)) report "ORI immediate must zero extend" severity failure;
                expected:=inputs(p) or std_logic_vector(to_unsigned(n,16));
                assert result=expected report "ORI result mismatch" severity failure;
                wait until rising_edge(clk); wait for 1 ns;
                assert state=5 and reg_write='1' and reg_dst='0' and mem_write='0'
                  report "ORI writeback controls wrong" severity failure;
                count:=count+1; case_number<=count;
                wait until rising_edge(clk); wait for 1 ns;
                assert state=0 report "ORI did not return to FETCH" severity failure;
            end loop;
        end loop;
        report "ORI control decode ALU: PASS (512 operand/immediate combinations)";
        done<=true; wait;
    end process;
end architecture;
