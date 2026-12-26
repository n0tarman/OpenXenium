# OpenXenium 4MB project
AI disclosure: AI was used for research and some work. Testing was done by a human.

This is something I was interested in tackling, beacuse why not? I thought it would be cool to have 4MB of flash on an OpenXenium. 

The original CPLD code is all done by Ryzee119 - shoutout to him and his great work in reverse engineerign the original Xenium CPLD code. I took his source files and expanded on it to add in 4MB support and managed to re enable the CS line. 

The original OpenXenium project can be found: https://github.com/Ryzee119/OpenXenium

## CPLD and Flash 

Xilinx XC9572XL-10-VQ64 (unchanged)

Flash:  I used MX29LV320ET from AliExpress.
   A21 goes from CPLD pin P8 to flash pin 10, which is not connected on 2MB chips, so 2MB boards keep working. 

Supported 4MB flash chips - take note to order Top Boot chips.
Macronix MX29LV320T / MX29LV320ET
AMD / Spansion AM29LV320DT, S29AL032D
Fujitsu MBM29LV320TE
ST / Numonyx M29W320DT


To compile and create a JED file or SVF, you will need to use ISE 14.7 - you can get a free license and use the webpack edition. You will also need a way to flash the updated VHDL, you can a Xilinx JTAG tool or other altertatives, just search "xenium-programmer" in Google.

ISE 14.7 does not work properly on the Windows 11 PC. I used a VM.


Bit 7 powers up as 0, so A21 is high: the standard 2MB layout is in the upper half of the chip, next to the small boot
sectors with the settings. Stock firmware sees an ordinary 2MB Xenium. On a 2MB chip flash pin 10 is not connected,
so nothing changes there.

Not changed: the LPC state machine, the 0xEE / 0xEF address check, LFRAME (unused), D0 handling.


## Xenium-Tools fork

- Detects and flashes 2MB and 4MB. A 4MB chip on an older CPLD is used as 2MB. 
- Functions the same


## PrometheOS-Tools fork
- Support is added under this repo 
- Detects OpenXenium 4MB - not manually selectable.
- Detects and flashes 2MB and 4MB

Either tool can be used to flash this branch of PrometheOS 1.6.0 for OpenXenium 4MB. 


This CPLD also gives support for XeniumOS 3.0.0 with 4MB support.
