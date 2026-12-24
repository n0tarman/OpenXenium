-- Design Name: openxenium
-- Module Name: openxenium - Behavioral
-- Project Name: OpenXenium. Open Source Xenius modchip CPLD replacement project
-- Target Devices: XC9572XL-10VQ64
--
-- Revision 0.01 - File Created - Ryan Wendland
--
-- Additional Comments:
--
-- OpenXenium is free software: you can redistribute it and/or modify
-- it under the terms of the GNU General Public License as published by
-- the Free Software Foundation, either version 3 of the License, or
-- (at your option) any later version.
--
-- This program is distributed in the hope that it will be useful,
-- but WITHOUT ANY WARRANTY; without even the implied warranty of
-- MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE. See the
-- GNU General Public License for more details.
--
-- You should have received a copy of the GNU General Public License
-- along with this program. If not, see .
--
----------------------------------------------------------------------------------
--
--
--**BANK SELECTION**
--Bank selection is controlled by the lower nibble of address REG_00EF.
--A21,A20,A19,A18 are byte address lines to the parallel flash memory.
--lines marked X means it is not forced by the CPLD for banking purposes.
--This is how is works:
--
--REGISTER 0xEF Bank Commands:
--BANK NAME                  DATA BYTE    A21|A20|A19|A18 ADDRESS OFFSET
--TSOP                       XXXX 0000     X |X |X |X    N/A.     (This locks up the Xenium to force it to boot from TSOP.)
--XeniumOS(c.well loader)    XXXX 0001     1 |1 |1 |0    0x180000 (This is the default boot state. Contains Cromwell bootloader)
--XeniumOS                   XXXX 0010     1 |1 |0 |X    0x100000 (This is a 512kb bank and contains XeniumOS)
--BANK1 (USER BIOS 256kB)    XXXX 0011     1 |0 |0 |0    0x000000
--BANK2 (USER BIOS 256kB)    XXXX 0100     1 |0 |0 |1    0x040000
--BANK3 (USER BIOS 256kB)    XXXX 0101     1 |0 |1 |0    0x080000
--BANK4 (USER BIOS 256kB)    XXXX 0110     1 |0 |1 |1    0x0C0000
--BANK1 (USER BIOS 512kB)    XXXX 0111     1 |0 |0 |X    0x000000
--BANK2 (USER BIOS 512kB)    XXXX 1000     1 |0 |1 |X    0x080000
--BANK1 (USER BIOS 1MB)      XXXX 1001     1 |0 |X |X    0x000000
--RECOVERY (NOTE 1)          XXXX 1010     1 |1 |1 |1    0x1C0000
--UPPER 1MB (NOTE 2)         XXXX 1100     1 |1 |X |X    0x100000 (only useful with bit 7 set, see below)
--UPPER 256kB A (NOTE 3)      XXXX 1101     1 |1 |0 |0    0x100000 (only useful with bit 7 set, see below)
--UPPER 256kB B (NOTE 3)      XXXX 1110     1 |1 |0 |1    0x140000 (only useful with bit 7 set, see below)
--UPPER 512kB B (NOTE 3)      XXXX 1111     1 |1 |1 |X    0x180000 (only useful with bit 7 set, see below)
--
--A21 above is shown for REG_00EF bit 7 = 0. With bit 7 = 1 every bank drives A21 low instead (NOTE 2).
--Address offsets above are as seen by software (Xenium-Tools). They are relative to the standard 2MB Xenium layout.
--
--NOTE 2: 4MB flash support (e.g. MX29LV320ET, top boot). A21 drives flash pin 10 (A20 in word mode), which is NC on
--2MB chips, so 2MB boards are unaffected. A21 = NOT REG_00EF bit 7. Bit 7 powers up '0', so the standard 2MB layout
--lives in the UPPER half of a 4MB chip, next to the small boot sectors where the settings live.
--Writing a bank code with bit 7 set (0x80 + code) addresses the same offset in the LOWER half of the chip, shown to
--software as +0x200000:
--   0x200000-0x2FFFFF  codes 0x83-0x89  4x256kB / 2x512kB / 1MB, same as the standard user banks
--   0x300000-0x37FFFF  code  0x82       512kB
--   0x380000-0x3BFFFF  code  0x81       256kB
--   0x3C0000-0x3FFFFF  code  0x8A       256kB
--   0x300000-0x3FFFFF  code  0x8C       1MB
--   0x300000-0x33FFFF  code  0x8D       256kB (NOTE 3)
--   0x340000-0x37FFFF  code  0x8E       256kB (NOTE 3)
--   0x380000-0x3FFFFF  code  0x8F       512kB (NOTE 3)
--Bit 7 reads back as written, so software that changes bank with a read-modify-write of 0xEF keeps the selected half.
--Older CPLDs always read bit 7 as '1', so writing bank 0x01 and reading bit 7 back as '0' detects 4MB support.
--
--NOTE 3: Codes 0x0D / 0x0E are 256kB windows at 0x100000 / 0x140000 of the selected half, and 0x0F is a 512kB window
--at 0x180000. The standard layout only had a 512kB window at 0x100000 (XeniumOS / PrometheOS) and two 256kB ones at
--0x180000 / 0x1C0000 (bootloader / recovery), so without them slots 8 and 9 of the extra 2MB (0x300000, 0x340000)
--could not hold a 256kB bios on their own, and slots 10-11 (0x380000) could not hold a 512kB one. In the standard
--half they overlap PrometheOS and its bootloader, so software only uses them with bit 7 set. 0xEF bit 6 reads '1'
--on this CPLD (it is '0' on all older ones), so software can tell the three windows are there.
--
--NOT XENIUMOS COMPATIBLE ON 4MB CHIPS: XeniumOS sets 0xEF bit 7 before it boots a flash bank, which on a 4MB chip
--boots the (empty) lower half. On 2MB chips A21 is NC, so XeniumOS still works there.
--
--
--NOTE 1: The physical recovery switch is not supported. On a genuine Xenium it forces bank ten (0b1010) on power up,
--but this bank can still only be selected by software. PrometheOS uses it for its own data and settings.
--This bank also contains non-volatile storage of settings an EEPROM backup in the smaller sectors at the end of the flash memory.
--The memory map is shown below:
--     (1C0000 to 1DFFFF PROTECTED AREA 128kbyte recovery bios)
--     (1E0000 to 1FBFFF Additional XeniumOS Data)
--     (1FC000 to 1FFFFF Contains eeprom backup, XeniumOS settings)
--
--
--**XENIUM CONTROL WRITE/READ REGISTERS**
--Bits marked 'X' either have no function or an unknown function.
--**0xEF WRITE:**
--LOWER HALF (4MB, NOTE 2),SCK,CS,MOSI,BANK[3:0]
--
--**0xEF READ:**
--LOWER HALF (as written, was the recovery switch on older CPLDs),HAS 0x0D-0x0F (NOTE 3, '1'),MISO(Pin 1),MISO (Pin 4),BANK[3:0]
--
--**0xEE (WRITE)**
--X,X,X,X X,B,G,R (DEFAULT LED ON POWER UP IS RED)
--
--**0xEE (READ)**
--Just returns 0x55 on a real xenium?
--

LIBRARY IEEE;
USE IEEE.STD_LOGIC_1164.ALL;
USE IEEE.STD_LOGIC_UNSIGNED.ALL;
ENTITY openxenium IS
   PORT (
      HEADER_1 : IN STD_LOGIC;
      HEADER_4 : IN STD_LOGIC;
      HEADER_CS : OUT STD_LOGIC;
      HEADER_SCK : OUT STD_LOGIC;
      HEADER_MOSI : OUT STD_LOGIC;
      HEADER_LED_R : OUT STD_LOGIC;
      HEADER_LED_G : OUT STD_LOGIC;
      HEADER_LED_B : OUT STD_LOGIC;

      FLASH_WE : OUT STD_LOGIC;
      FLASH_OE : OUT STD_LOGIC;
      FLASH_ADDRESS : OUT STD_LOGIC_VECTOR (21 DOWNTO 0);
      FLASH_DQ : INOUT STD_LOGIC_VECTOR (7 DOWNTO 0);

      LPC_LAD : INOUT STD_LOGIC_VECTOR (3 DOWNTO 0);
      LPC_CLK : IN STD_LOGIC;
      LPC_RST : IN STD_LOGIC;

      XENIUM_D0 : OUT STD_LOGIC
   );

END openxenium;

ARCHITECTURE Behavioral OF openxenium IS

   TYPE LPC_STATE_MACHINE IS (
   WAIT_START,
   CYCTYPE_DIR,
   ADDRESS,
   WRITE_DATA,
   READ_DATA0,
   READ_DATA1,
   TAR1,
   TAR2,
   SYNCING,
   SYNC_COMPLETE,
   TAR_EXIT
   );

   TYPE CYC_TYPE IS (
   IO_READ, --Default state
   IO_WRITE,
   MEM_READ,
   MEM_WRITE
   );

   SIGNAL LPC_CURRENT_STATE : LPC_STATE_MACHINE;
   SIGNAL CYCLE_TYPE : CYC_TYPE;

   SIGNAL LPC_ADDRESS : STD_LOGIC_VECTOR (21 DOWNTO 0); --LPC Address is actually 32bits for memory IO, but we only need 22 (4MB).

   --XENIUM IO REGISTERS. BITS MARKED 'X' HAVE AN UNKNOWN FUNCTION OR ARE UNUSED. NEEDS MORE RE.
   --Bit masks are all shown upper nibble first.

   --IO WRITE/READ REGISTERS SIGNALS
   CONSTANT REG_00EE_READ : STD_LOGIC_VECTOR (7 DOWNTO 0) := "01010101"; -- Genuine Xenium
   SIGNAL REG_00EE_WRITE : STD_LOGIC_VECTOR (7 DOWNTO 0) := "00000001"; --X,X,X,X X,B,G,R. Red is default LED colour
   SIGNAL REG_00EF_WRITE : STD_LOGIC_VECTOR (7 DOWNTO 0) := "00000001"; --X,SCK,CS,MOSI, BANKCONTROL[3:0]. Bank 1 is default.
   SIGNAL REG_00EF_READ : STD_LOGIC_VECTOR (7 DOWNTO 0) := "01010101"; --Input signal

   --R/W SIGNAL FOR FLASH MEMORY
   --Holds the data byte for memory writes. It is also the read buffer for memory and IO reads, which reduces
   --pin to pin delay in the CPLD. It is only driven onto FLASH_DQ during MEM_WRITE, so it is free during reads.
   --Sharing it saves the 8 macrocells a separate read buffer would need.
   SIGNAL sFLASH_DQ : STD_LOGIC_VECTOR (7 DOWNTO 0) := "ZZZZZZZZ";

   --TSOPBOOT IS SET TO '1' WHEN YOU REQUEST TO BOOT FROM TSOP. THIS PREVENTS THE CPLD FROM DRIVING D0.
   --D0LEVEL is inverted and connected to the D0 output pad. This allows the CPLD to latch/release the D0/LFRAME signal.
   SIGNAL TSOPBOOT : STD_LOGIC := '0';
   SIGNAL D0LEVEL : STD_LOGIC := '0';

   --GENERIC COUNTER USED TO TRACK ADDRESS AND SYNC COUNTERS.
   SIGNAL COUNT : INTEGER RANGE 0 TO 7;

BEGIN
   --ASSIGN THE IO TO SIGNALS BASED ON REQUIRED BEHAVIOUR
   HEADER_CS <= REG_00EF_WRITE(5);   -- Back in: the changes since upstream freed enough macrocells (J fit 68/72).
   HEADER_SCK <= REG_00EF_WRITE(6);
   HEADER_MOSI <= REG_00EF_WRITE(4);

   HEADER_LED_R <= REG_00EE_WRITE(0);
   HEADER_LED_G <= REG_00EE_WRITE(1);
   HEADER_LED_B <= REG_00EE_WRITE(2);

   FLASH_ADDRESS <= LPC_ADDRESS;

   --LAD lines can be either input or output
   --The output values depend on variable states of the LPC transaction
   --Refer to the Intel LPC Specification Rev 1.1
   LPC_LAD <= "0000" WHEN LPC_CURRENT_STATE = SYNC_COMPLETE ELSE
              "0101" WHEN LPC_CURRENT_STATE = SYNCING ELSE
              "1111" WHEN LPC_CURRENT_STATE = TAR2 ELSE
              "1111" WHEN LPC_CURRENT_STATE = TAR_EXIT ELSE
              sFLASH_DQ(3 DOWNTO 0) WHEN LPC_CURRENT_STATE = READ_DATA0 ELSE --This has to be lower nibble first!
              sFLASH_DQ(7 DOWNTO 4) WHEN LPC_CURRENT_STATE = READ_DATA1 ELSE
              "ZZZZ";

   --FLASH_DQ is mapped to the data byte sent by the Xbox in MEM_WRITE mode, else its just an input
   FLASH_DQ <= sFLASH_DQ WHEN CYCLE_TYPE = MEM_WRITE ELSE "ZZZZZZZZ";

   --Write Enable for Flash Memory Write (Active low)
   --Minimum pulse width 90ns.
   --Address is latched on the falling edge of WE.
   --Data is latched on the rising edge of WE.
   FLASH_WE <= '0' WHEN CYCLE_TYPE = MEM_WRITE AND
               (LPC_CURRENT_STATE = TAR1 OR
               LPC_CURRENT_STATE = TAR2 OR
               LPC_CURRENT_STATE = SYNCING) ELSE '1';

   --Output Enable for Flash Memory Read (Active low)
   --Output Enable must be pulled low for 50ns before data is valid for reading
   FLASH_OE <= '0' WHEN CYCLE_TYPE = MEM_READ AND
               (LPC_CURRENT_STATE = TAR1 OR
               LPC_CURRENT_STATE = TAR2 OR
               LPC_CURRENT_STATE = SYNCING OR
               LPC_CURRENT_STATE = SYNC_COMPLETE OR
               LPC_CURRENT_STATE = READ_DATA0 OR
               LPC_CURRENT_STATE = READ_DATA1 OR
               LPC_CURRENT_STATE = TAR_EXIT) ELSE '1';

   --D0 has the following behaviour
   --Held low on boot to ensure it boots from the LPC then released when definitely booting from modchip.
   --When soldered to LFRAME it will simulate LPC transaction aborts for 1.6.
   --Released for TSOP booting.
   --NOTE: XENIUM_D0 is an output to a mosfet driver. '0' turns off the MOSFET releasing D0
   --and a value of '1' turns on the MOSFET forcing it to ground. This is why I invert D0LEVEL before mapping it.
   XENIUM_D0 <= '0' WHEN TSOPBOOT = '1' ELSE
                '1' WHEN CYCLE_TYPE = MEM_READ ELSE
                '1' WHEN CYCLE_TYPE = MEM_WRITE ELSE
                NOT D0LEVEL;

   --Recovery switch is not supported. Bit 7 reads back the 4MB half select instead (NOTE 2).
   --Bit 6 reads '1' to say codes 0x0D-0x0F are decoded (NOTE 3). It was always '0' before.
   REG_00EF_READ <= REG_00EF_WRITE(7) & '1' & HEADER_4 & HEADER_1 & REG_00EF_WRITE(3 DOWNTO 0);

PROCESS (LPC_CLK, LPC_RST, TSOPBOOT) BEGIN

   IF (LPC_RST = '0') THEN
      --LPC_RST goes low during boot up or hard reset.
      --We need to set D0 only if not TSOP booting.
      D0LEVEL <= TSOPBOOT;
      LPC_CURRENT_STATE <= WAIT_START;

   ELSIF (rising_edge(LPC_CLK)) THEN
      CASE LPC_CURRENT_STATE IS
         WHEN WAIT_START =>
            IF LPC_LAD = "0000" AND TSOPBOOT = '0' THEN
               LPC_CURRENT_STATE <= CYCTYPE_DIR;
            END IF;
         WHEN CYCTYPE_DIR =>

            LPC_CURRENT_STATE <= ADDRESS;

            IF LPC_LAD(3 DOWNTO 1) = "000" THEN
               CYCLE_TYPE <= IO_READ;
               COUNT <= 3;
            ELSIF LPC_LAD(3 DOWNTO 1) = "001" THEN
               CYCLE_TYPE <= IO_WRITE;
               COUNT <= 3;
            ELSIF LPC_LAD(3 DOWNTO 1) = "010" THEN
               CYCLE_TYPE <= MEM_READ;
               COUNT <= 7;
            ELSIF LPC_LAD(3 DOWNTO 1) = "011" THEN
               CYCLE_TYPE <= MEM_WRITE;
               COUNT <= 7;
            ELSE
               LPC_CURRENT_STATE <= WAIT_START; -- Unsupported, reset state machine.
            END IF;

         --ADDRESS GATHERING
         WHEN ADDRESS =>

            IF COUNT = 5 THEN
               LPC_ADDRESS(20) <= LPC_LAD(0);
            ELSIF COUNT = 4 THEN
               LPC_ADDRESS(19 DOWNTO 16) <= LPC_LAD;
               --BANK CONTROL
               --A21 is high (upper half of a 4MB chip) unless bit 7 picks the lower half. See NOTE 2.
               LPC_ADDRESS(21) <= NOT REG_00EF_WRITE(7);
               CASE REG_00EF_WRITE(3 DOWNTO 0) IS
                  WHEN "0001" =>
                     LPC_ADDRESS(20 DOWNTO 18) <= "110"; --256kb bank
                  WHEN "0010" =>
                     LPC_ADDRESS(20 DOWNTO 19) <= "10"; --512kb bank
                  WHEN "0011" =>
                     LPC_ADDRESS(20 DOWNTO 18) <= "000"; --256kb bank
                  WHEN "0100" =>
                     LPC_ADDRESS(20 DOWNTO 18) <= "001"; --256kb bank
                  WHEN "0101" =>
                     LPC_ADDRESS(20 DOWNTO 18) <= "010"; --256kb bank
                  WHEN "0110" =>
                     LPC_ADDRESS(20 DOWNTO 18) <= "011"; --256kb bank
                  WHEN "0111" =>
                     LPC_ADDRESS(20 DOWNTO 19) <= "00"; --512kb bank
                  WHEN "1000" =>
                     LPC_ADDRESS(20 DOWNTO 19) <= "01"; --512kb bank
                  WHEN "1001" =>
                     LPC_ADDRESS(20) <= '0'; --1mb bank
                  WHEN "1010" =>
                     LPC_ADDRESS(20 DOWNTO 18) <= "111"; --256kb bank
                  WHEN "1100" =>
                     LPC_ADDRESS(20) <= '1'; --1mb bank, upper 1MB of the selected half
                  WHEN "1101" =>
                     LPC_ADDRESS(20 DOWNTO 18) <= "100"; --256kb bank @0x100000 of the selected half (NOTE 3)
                  WHEN "1110" =>
                     LPC_ADDRESS(20 DOWNTO 18) <= "101"; --256kb bank @0x140000 of the selected half (NOTE 3)
                  WHEN "1111" =>
                     LPC_ADDRESS(20 DOWNTO 19) <= "11"; --512kb bank @0x180000 of the selected half (NOTE 3)
                  WHEN "0000" =>
                     --Bank zero will disable modchip and release D0 and reset state machine.
                     LPC_CURRENT_STATE <= WAIT_START;
                     TSOPBOOT <= '1';
                  WHEN OTHERS =>
               END CASE;
            ELSIF COUNT = 3 THEN
               LPC_ADDRESS(15 DOWNTO 12) <= LPC_LAD;
            ELSIF COUNT = 2 THEN
               LPC_ADDRESS(11 DOWNTO 8) <= LPC_LAD;
            ELSIF COUNT = 1 THEN
               LPC_ADDRESS(7 DOWNTO 4) <= LPC_LAD;
            ELSIF COUNT = 0 THEN
               LPC_ADDRESS(3 DOWNTO 0) <= LPC_LAD;

               LPC_CURRENT_STATE <= WAIT_START;

               -- catch unsupported IO read/writes here before they modify LAD
               IF CYCLE_TYPE = MEM_READ THEN
                  LPC_CURRENT_STATE <= TAR1;
               ELSIF CYCLE_TYPE = MEM_WRITE THEN
                  LPC_CURRENT_STATE <= WRITE_DATA;
               ELSIF LPC_ADDRESS(7 DOWNTO 1) = x"77" THEN   -- check if supported Xenium register (EE or EF), the last bit is irrelevant

                  IF CYCLE_TYPE = IO_READ THEN
                     LPC_CURRENT_STATE <= TAR1;
                  ELSIF CYCLE_TYPE = IO_WRITE THEN
                     LPC_CURRENT_STATE <= WRITE_DATA;
                  END IF;

               END IF;

            END IF;
            COUNT <= COUNT - 1;

         -- MEMORY OR IO WRITES. These all happen lower nibble first. (Refer to Intel LPC spec)
         -- HACK: abuses counter rollover from previous state
         WHEN WRITE_DATA =>

            IF CYCLE_TYPE = MEM_WRITE THEN

               IF COUNT = 7 THEN
                  sFLASH_DQ(3 DOWNTO 0) <= LPC_LAD;
               ELSE
                  sFLASH_DQ(7 DOWNTO 4) <= LPC_LAD;
               END IF;

            ELSE

               -- it's already been confirmed this is a supported Xenium register in a previous state
               -- so only a single bit needs to be checked to differentiate between the two
               IF LPC_ADDRESS(0) = '0' THEN

                  IF COUNT = 7 THEN
                     REG_00EE_WRITE(3 DOWNTO 0) <= LPC_LAD;
                  ELSE
                     REG_00EE_WRITE(7 DOWNTO 4) <= LPC_LAD;
                  END IF;
               ELSE
                  IF COUNT = 7 THEN
                     REG_00EF_WRITE(3 DOWNTO 0) <= LPC_LAD;
                  ELSE
                     REG_00EF_WRITE(7 DOWNTO 4) <= LPC_LAD;
                  END IF;

               END IF;

            END IF;

            IF COUNT = 6 THEN
               LPC_CURRENT_STATE <= TAR1;
            END IF;
            COUNT <= COUNT - 1;

         --MEMORY OR IO READS
         WHEN READ_DATA0 =>
            LPC_CURRENT_STATE <= READ_DATA1;
         WHEN READ_DATA1 =>
            LPC_CURRENT_STATE <= TAR_EXIT;

         --TURN BUS AROUND (HOST TO PERIPHERAL)
         WHEN TAR1 =>
            LPC_CURRENT_STATE <= TAR2;
         WHEN TAR2 =>
            LPC_CURRENT_STATE <= SYNCING;
            COUNT <= 2;

         --SYNCING STAGE
         WHEN SYNCING =>
            COUNT <= COUNT - 1;
            --Buffer IO reads during syncing. Helps output timings
            IF COUNT = 0 THEN
               IF CYCLE_TYPE = MEM_READ THEN
                  sFLASH_DQ <= FLASH_DQ;

               ELSIF CYCLE_TYPE = IO_READ THEN

                  -- it's already been confirmed this is a supported Xenium register in a previous state
                  -- so only a single bit needs to be checked to differentiate between the two
                  IF LPC_ADDRESS(0) = '0' THEN
                     sFLASH_DQ <= REG_00EE_READ;
                  ELSE
                     sFLASH_DQ <= REG_00EF_READ;
                  END IF;
               END IF;
              LPC_CURRENT_STATE <= SYNC_COMPLETE;
           END IF;
         WHEN SYNC_COMPLETE =>
            IF CYCLE_TYPE = MEM_READ OR CYCLE_TYPE = IO_READ THEN
               LPC_CURRENT_STATE <= READ_DATA0;
            ELSE
               LPC_CURRENT_STATE <= TAR_EXIT;
            END IF;

         --TURN BUS AROUND (PERIPHERAL TO HOST)
         WHEN TAR_EXIT =>
            --D0 is held low until a few memory reads
            --This ensures it is booting from the modchip. Genuine Xenium arbitrarily
            --releases after the 5th read. This is always address 0x74
            IF LPC_ADDRESS(7 DOWNTO 0) = x"74" THEN
               D0LEVEL <= '1';
            END IF;

            CYCLE_TYPE <= IO_READ;
            LPC_CURRENT_STATE <= WAIT_START;
      END CASE;
   END IF;
END PROCESS;
END Behavioral;
