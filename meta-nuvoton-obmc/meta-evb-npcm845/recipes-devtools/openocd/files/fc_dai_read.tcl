# NPCM500 A2: read OTP word via fuse_ctrl DAI from the MCU bus (MCU SBA)
#   openocd -f 0101_jtag1_mcu.cfg -c "set FC_ADDR 0x14B0" -f fc_dai_read.tcl
# fuse_ctrl = OTP Controller @ 0x7001_0000 (NPCM500 memory map; 0x7000_0000 is LC Ctrl):
#   STATUS 0x10 (DAI_IDLE bit30), DIRECT_ACCESS_REGWEN 0x7C, CMD 0x80 (bit0 RD),
#   ADDRESS 0x84, RDATA_0/1 0x90/0x94
if {![info exists FC_ADDR]} { set FC_ADDR 0x14B0 }
if {![info exists FC]} { set FC 0x70010000 }
proc rd32 {a} { return [read_memory $a 32 1 phys] }
proc st {} { global FC; return [rd32 [expr {$FC + 0x10}]] }

sleep 2000
targets mcu
catch {mcu arp_examine}
riscv set_mem_access sysbus
if {[catch {st} s0]} {
	echo "FC SBA read failed: $s0"
	echo "FC RESULT: INCONCLUSIVE"
	shutdown
	return
}
echo [format "FC STATUS (0x%08x) before = 0x%08x, DAI_IDLE = %d" [expr {$FC + 0x10}] $s0 [expr {($s0 >> 30) & 1}]]
echo [format "FC DIRECT_ACCESS_REGWEN (0x%08x) = 0x%08x" [expr {$FC + 0x7C}] [rd32 [expr {$FC + 0x7C}]]]
write_memory [expr {$FC + 0x84}] 32 $FC_ADDR phys
write_memory [expr {$FC + 0x80}] 32 0x1 phys
set s1 0
for {set i 0} {$i < 50} {incr i} {
	sleep 10
	set s1 [st]
	if {($s1 >> 30) & 1} break
}
set d0 [rd32 [expr {$FC + 0x90}]]
set d1 [rd32 [expr {$FC + 0x94}]]
echo [format "FC STATUS after = 0x%08x, DAI_IDLE = %d" $s1 [expr {($s1 >> 30) & 1}]]
echo [format "FC DAI READ addr 0x%04x: RDATA_0 = 0x%08x, RDATA_1 = 0x%08x" $FC_ADDR $d0 $d1]
echo [format "FC RESULT: OTP\[0x%04x\] = 0x%08x, DEBUG_DIS (bit0) = %d, SOC_DEBUG_DIS (bit1) = %d" \
	$FC_ADDR $d0 [expr {$d0 & 1}] [expr {($d0 >> 1) & 1}]]
shutdown
