This CPLD simply expands on Ryzee's original work, but it brings 4MB flash support and the CS line has been restored.

AI disclosure: AI was used for research and some work. Testing was done by a human.


Flash: I used MX29LV320ET from AliExpress. A21 goes from CPLD pin P8 to flash pin 10, which is not connected on 2MB chips, so 2MB boards keep working.

Supported 4MB flash chips - take note to order Top Boot chips. Macronix MX29LV320T / MX29LV320ET AMD / Spansion AM29LV320DT, S29AL032D Fujitsu MBM29LV320TE ST / Numonyx M29W320DT

To compile and create a JED file or SVF, you will need to use ISE 14.7 - you can get a free license and use the webpack edition. You will also need a way to flash the updated VHDL, you can a Xilinx JTAG tool or other altertatives, just search "xenium-programmer" in Google.

ISE 14.7 does not work properly on the Windows 11 PC. I used a VM.
