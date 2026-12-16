--  Shaliah Fricas
--  ENGIN 341 Final Project - shared constants, types and test programs

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

package cpu_pkg is

    subtype word_t is std_logic_vector(15 downto 0);
    type mem_t is array (0 to 127) of word_t;   -- 128 words = 256 bytes

    -- opcodes, bits [15:12] (team encoding from the Week 1 report)
    constant OP_RTYPE : std_logic_vector(3 downto 0) := "0000";
    constant OP_ADDI  : std_logic_vector(3 downto 0) := "0001";
    constant OP_ANDI  : std_logic_vector(3 downto 0) := "0010";
    constant OP_LW    : std_logic_vector(3 downto 0) := "0011";
    constant OP_SW    : std_logic_vector(3 downto 0) := "0100";
    constant OP_J     : std_logic_vector(3 downto 0) := "0101";
    constant OP_BEQ   : std_logic_vector(3 downto 0) := "0110";
    constant OP_HALT  : std_logic_vector(3 downto 0) := "0111";
    -- ORI extension (Valeria)
    constant OP_ORI : std_logic_vector(3 downto 0) := "1001";
    -- extensions: SRA = opcode 1000 (R format), ORI = opcode 1001 (I format), XOR = R-type funct 111
    
    -- SRA extension (Shaliah)
    constant OP_SRA  : std_logic_vector(3 downto 0) := "1000";
    constant ALU_SRA : std_logic_vector(3 downto 0) := "1000";

    -- XOR extension (Jason)
    constant ALU_XOR : std_logic_vector(3 downto 0) := "0111";
    
    -- ALU operation codes (ALUOp). For R-type, ALUOp = '0' & funct
    constant ALU_ADD : std_logic_vector(3 downto 0) := "0000";
    constant ALU_SUB : std_logic_vector(3 downto 0) := "0001";
    constant ALU_AND : std_logic_vector(3 downto 0) := "0010";
    constant ALU_OR  : std_logic_vector(3 downto 0) := "0011";
    constant ALU_SLL : std_logic_vector(3 downto 0) := "0100";
    constant ALU_SRL : std_logic_vector(3 downto 0) := "0101";
    constant ALU_SLT : std_logic_vector(3 downto 0) := "0110";

    -- Program 1: data and ALU operations (22 instructions)
    constant PROGRAM1 : mem_t := (
        0  => x"1045",  -- ADDI r1, r0, 5      A = 5
        1  => x"4040",  -- SW   r1, 0(r0)
        2  => x"108C",  -- ADDI r2, r0, 12     B = 12
        3  => x"4082",  -- SW   r2, 2(r0)
        4  => x"0298",  -- ADD  r3, r1, r2     arr[0] = 17
        5  => x"40C4",  -- SW   r3, 4(r0)
        6  => x"029B",  -- OR   r3, r1, r2     arr[1] = 13
        7  => x"40C6",  -- SW   r3, 6(r0)
        8  => x"029A",  -- AND  r3, r1, r2     arr[2] = 4
        9  => x"40C8",  -- SW   r3, 8(r0)
        10 => x"3106",  -- LW   r4, 6(r0)      reload arr[1]
        11 => x"3148",  -- LW   r5, 8(r0)      reload arr[2]
        12 => x"0959",  -- SUB  r3, r4, r5     arr[3] = 9
        13 => x"40CA",  -- SW   r3, 10(r0)
        14 => x"0224",  -- SLL  r4, r1         A << 1 = 10
        15 => x"042D",  -- SRL  r5, r2         B >> 1 = 6
        16 => x"0958",  -- ADD  r3, r4, r5     arr[4] = 16
        17 => x"40CC",  -- SW   r3, 12(r0)
        18 => x"2507",  -- ANDI r4, r2, 7      B & 7 = 4
        19 => x"18C3",  -- ADDI r3, r4, 3      arr[5] = 7
        20 => x"40CE",  -- SW   r3, 14(r0)
        21 => x"7000",  -- HALT
        others => x"7000");

    -- Program 2: Fibonacci loop, then 13 x 11 by shift and add (28 instructions)
    constant PROGRAM2 : mem_t := (
        0  => x"1048",  -- ADDI r1, r0, 8      range = 8
        1  => x"4040",  -- SW   r1, 0(r0)
        2  => x"4002",  -- SW   r0, 2(r0)      Fib[0] = 0
        3  => x"1081",  -- ADDI r2, r0, 1
        4  => x"4084",  -- SW   r2, 4(r0)      Fib[1] = 1
        5  => x"1082",  -- ADDI r2, r0, 2      i = 2
        6  => x"10C6",  -- ADDI r3, r0, 6      r3 = address of Fib[2]
        7  => x"0466",  -- LOOP1: SLT r4, r2, r1
        8  => x"6807",  -- BEQ  r4, r0, DONE1
        9  => x"377E",  -- LW   r5, -2(r3)     Fib[i-1]
        10 => x"37BC",  -- LW   r6, -4(r3)     Fib[i-2]
        11 => x"0BA8",  -- ADD  r5, r5, r6
        12 => x"4740",  -- SW   r5, 0(r3)      Fib[i]
        13 => x"1481",  -- ADDI r2, r2, 1      i++
        14 => x"16C2",  -- ADDI r3, r3, 2
        15 => x"5FF7",  -- J    LOOP1
        16 => x"3050",  -- DONE1: LW r1, 16(r0)  a = Fib[7]
        17 => x"108B",  -- ADDI r2, r0, 11     b = 11
        18 => x"0018",  -- ADD  r3, r0, r0     p = 0
        19 => x"6406",  -- LOOP2: BEQ r2, r0, DONE2
        20 => x"2501",  -- ANDI r4, r2, 1
        21 => x"6801",  -- BEQ  r4, r0, SKIP
        22 => x"0658",  -- ADD  r3, r3, r1     p += a
        23 => x"020C",  -- SKIP: SLL r1, r1
        24 => x"0415",  -- SRL  r2, r2
        25 => x"5FF9",  -- J    LOOP2
        26 => x"40D2",  -- DONE2: SW r3, 18(r0) result = 143
        27 => x"7000",  -- HALT
        others => x"7000");

    -- ORI test ROM for the assisted Week 3 extension copy.
    constant PROGRAM_ORI : mem_t := (
        0 => x"1050", -- ADDI r1, r0, 16
        1 => x"9281", -- ORI r2, r1, 1
        2 => x"4080", -- SW r2, 0(r0)
        3 => x"90E0", -- ORI r3, r0, 32
        4 => x"40C2", -- SW r3, 2(r0)
        5 => x"913F", -- ORI r4, r0, 63
        6 => x"4104", -- SW r4, 4(r0)
        7 => x"9140", -- ORI r5, r0, 0
        8 => x"4146", -- SW r5, 6(r0)
        9 => x"11BE", -- ADDI r6, r0, -2
        10 => x"9DC1", -- ORI r7, r6, 1
        11 => x"41C8", -- SW r7, 8(r0)
        12 => x"9240", -- ORI r1, r1, 0
        13 => x"404A", -- SW r1, 10(r0)
        14 => x"9491", -- ORI r2, r2, 17
        15 => x"408C", -- SW r2, 12(r0)
        16 => x"903F", -- ORI r0, r0, 63
        17 => x"90C0", -- ORI r3, r0, 0
        18 => x"40CE", -- SW r3, 14(r0)
        19 => x"9920", -- ORI r4, r4, 32
        20 => x"4110", -- SW r4, 16(r0)
        21 => x"915F", -- ORI r5, r0, 31
        22 => x"4152", -- SW r5, 18(r0)
        23 => x"9B60", -- ORI r5, r5, 32
        24 => x"4154", -- SW r5, 20(r0)
        25 => x"9D80", -- ORI r6, r6, 0
        26 => x"4196", -- SW r6, 22(r0)
        27 => x"7000", -- HALT
        others => x"7000");
    -- SRA test program (program 4)
    constant PROGRAM_SRA : mem_t := (
        0  => x"1078",  -- ADDI r1, r0, -8
        1  => x"8210",  -- SRA  r2, r1
        2  => x"4080",  -- SW   r2, 0(r0)
        3  => x"021D",  -- SRL  r3, r1
        4  => x"40C2",  -- SW   r3, 2(r0)
        5  => x"110C",  -- ADDI r4, r0, 12
        6  => x"8828",  -- SRA  r5, r4
        7  => x"4144",  -- SW   r5, 4(r0)
        8  => x"11BF",  -- ADDI r6, r0, -1
        9  => x"8C38",  -- SRA  r7, r6
        10 => x"41C6",  -- SW   r7, 6(r0)
        11 => x"8410",  -- SRA  r2, r2
        12 => x"4088",  -- SW   r2, 8(r0)
        13 => x"7000",  -- HALT
        others => x"7000");
        
    -- XOR test program (program 5)
    constant PROGRAM_XOR : mem_t :=(
        0  => x"1045",  -- ADDI r1, r0, 5
        1  => x"108C",  -- ADDI r2, r0, 12
        2  => x"10CA",  -- ADDI r3, r0, 10
        3  => x"113F",  -- ADDI r4, r0, -1
        4  => x"02AF",  -- XOR  r5, r1, r2
        5  => x"4140",  -- SW   r5, 0(r0)
        6  => x"026F",  -- XOR  r5, r1, r1
        7  => x"4142",  -- SW   r5, 2(r0)
        8  => x"022F",  -- XOR  r5, r1, r0
        9  => x"4144",  -- SW   r5, 4(r0)
        10 => x"066F",  -- XOR  r5, r3, r1
        11 => x"4146",  -- SW   r5, 6(r0)
        12 => x"08AF",  -- XOR  r5, r4, r2
        13 => x"4148",  -- SW   r5, 8(r0)
        14 => x"7000",  -- HALT
    others => x"7000");
    
    -- Program 6 (bonus): bubble sort of {9, 3, 14, 1, 7, 5}, 28 instructions
    constant PROGRAM_BUBBLE : mem_t := (
        0 => x"1049",
        1 => x"4040",
        2 => x"1043",
        3 => x"4042",
        4 => x"104E",
        5 => x"4044",
        6 => x"1041",
        7 => x"4046",
        8 => x"1047",
        9 => x"4048",
        10 => x"1045",
        11 => x"404A",
        12 => x"118A",
        13 => x"6C0D",
        14 => x"0010",
        15 => x"059E",
        16 => x"6608",
        17 => x"3500",
        18 => x"3542",
        19 => x"0B1E",
        20 => x"6602",
        21 => x"4540",
        22 => x"4502",
        23 => x"1482",
        24 => x"5FF6",
        25 => x"1DBE",
        26 => x"5FF2",
        27 => x"7000",
        others => x"0000");

    function select_program(n : integer) return mem_t;

end package;

package body cpu_pkg is

    function select_program(n : integer) return mem_t is
    begin
        if n = 6 then
            return PROGRAM_BUBBLE;
        elsif n = 5 then
            return PROGRAM_XOR;
        elsif n = 4 then
            return PROGRAM_SRA;
        elsif n = 3 then
            return PROGRAM_ORI;
        elsif n = 2 then
            return PROGRAM2;
        else
            return PROGRAM1;
        end if;
    end function;

end package body;
