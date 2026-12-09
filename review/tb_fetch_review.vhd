-- Assisted verification supplement. Includes every signed 6-bit and 12-bit offset.
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
entity tb_fetch_review is end;
architecture sim of tb_fetch_review is
    signal clk,rst : std_logic := '0';
    signal ce,pc_write,branch,zero,off_sel : std_logic := '0';
    signal pc_src : std_logic_vector(1 downto 0) := "00";
    signal imm6 : std_logic_vector(5 downto 0) := (others=>'0');
    signal off12 : std_logic_vector(11 downto 0) := (others=>'0');
    signal pc,pc80 : std_logic_vector(7 downto 0);
    signal phase,case_number,signed_offset : integer := 0;
    signal done : boolean := false;
begin
    dut: entity work.fetch_unit generic map(START_PC=>x"00")
      port map(clk,rst,ce,pc_write,branch,zero,pc_src,off_sel,imm6,off12,pc);
    dut80: entity work.fetch_unit generic map(START_PC=>x"80")
      port map(clk,rst,ce,pc_write,branch,zero,pc_src,off_sel,imm6,off12,pc80);
    process
        variable checks:natural:=0;
        procedure check(expected:integer; label_text:string) is
        begin
            assert pc=std_logic_vector(to_unsigned(expected mod 256,8))
              report "FETCH " & label_text & " wrong PC" severity failure;
            assert pc80=std_logic_vector(to_unsigned((expected+128) mod 256,8))
              report "FETCH " & label_text & " wrong START_PC=80 result" severity failure;
            checks:=checks+2;
        end;
        procedure tick(expected:integer; label_text:string) is
        begin
            clk<='0'; wait for 4 ns; clk<='1'; wait for 1 ns;
            check(expected,label_text); clk<='0'; wait for 5 ns;
            case_number<=case_number+1;
        end;
        procedure reset_pc is
        begin rst<='1'; wait for 1 ns; check(0,"async reset"); rst<='0'; wait for 1 ns; end;
    begin
        reset_pc; ce<='1'; pc_write<='1';
        tick(2,"PC+2"); tick(4,"PC+2");
        pc_write<='0'; tick(4,"PC hold");
        ce<='0'; pc_write<='1'; tick(4,"ce blocks unconditional write");
        ce<='1'; pc_write<='0'; branch<='1'; zero<='1'; pc_src<="01"; imm6<="000011";
        tick(10,"BEQ +3"); zero<='0'; tick(10,"BEQ not taken");
        zero<='1'; imm6<="111110"; tick(6,"BEQ -2");
        branch<='0'; tick(6,"zero alone does not write");
        pc_write<='1'; off_sel<='1'; off12<=x"FFD"; tick(0,"J -3");
        off12<=x"014"; tick(40,"J +20");
        ce<='0'; off12<=x"001"; tick(40,"ce blocks jump");
        reset_pc; tick(0,"ce remains disabled after reset");
        ce<='1'; off12<=x"07F"; tick(254,"J +127");
        pc_src<="00"; tick(0,"PC+2 wraps 254 to 0");
        pc_src<="01"; pc_write<='0'; branch<='1'; zero<='1'; off_sel<='0'; imm6<="111111";
        tick(254,"BEQ -1 wraps below zero");
        imm6<="011111"; tick(60,"BEQ +31 wraps above 255");
        ce<='0'; tick(60,"ce blocks taken branch");
        ce<='1'; branch<='0'; pc_write<='1'; pc_src<="10"; tick(62,"reserved PCSrc falls back to +2");
        phase<=1; pc_src<="01"; pc_write<='0'; branch<='1'; zero<='1'; off_sel<='0';
        for n in integer range -32 to 31 loop
            reset_pc; imm6<=std_logic_vector(to_signed(n,6)); signed_offset<=n;
            tick((2*n) mod 256,"all imm6 offsets");
        end loop;
        report "FETCH all 64 signed branch offsets checked at START_PC 00 and 80";
        phase<=2; branch<='0'; pc_write<='1'; off_sel<='1';
        for n in integer range -2048 to 2047 loop
            reset_pc; off12<=std_logic_vector(to_signed(n,12)); signed_offset<=n;
            tick((2*n) mod 256,"all off12 offsets");
        end loop;
        report "FETCH all 4096 signed jump offsets checked modulo 256 at START_PC 00 and 80";
        report "Fetch review: PASS (" & integer'image(checks) & " PC assertions)";
        done<=true; wait;
    end process;
end architecture;
