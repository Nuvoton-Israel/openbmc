# NPCM500 generic LC transition over JTAG1 LCC TAP
#   openocd -f 0110_jtag1_clp_mcu_lcc.cfg -c "set TARGET 16; set EXP 1; set TOK {0x.. 0x.. 0x.. 0x..}" -f lcc_trans.tcl
# TARGET -1 : read only (LC state / count / STATUS)
# EXP n     : start state guard, no transition if LC_STATE != n
# TOK       : 4 x 32-bit words written to TOKEN_0..3 (empty = unconditional, no token)
# QUAL -1   : do not touch CPTRA_WRAP_CTRL; 0/1: write RMA_SCRAP_QUAL via MCU SBA first (RMA/SCRAP)
# QFORCE 1  : send the transition even if MCU SBA cannot write QUAL
# STRP 1    : read STRPST word (0x400C3000) + WRAP_IN_STS via MCU SBA (no write)
# CTRL n    : TRANSITION_CTRL value (2 = volatile raw unlock)
source [find lcc_common.tcl]
# RD poll loop is while{1} and ignores TRANSITION_COUNT_ERROR (0x10) -> hangs at count 24; bound it and add CNT_ERR exit
set _o1 "while {1} {"
set _n1 "for {set _pi 0} {\$_pi < 3000} {incr _pi} {"
set _o2 "\} elseif {\$TRANSITION_ERROR} {"
set _n2 "\} elseif {\$TRANSITION_COUNT_ERROR} {\n puts {  Transition count error}\n break\n \} elseif {\$TRANSITION_ERROR} {"
set _b [string map [list $_o1 $_n1 $_o2 $_n2] [info body sw_transition_req]]
if {[string first "_pi < 3000" $_b] < 0 || [string first "TRANSITION_COUNT_ERROR\} \{" $_b] < 0} { echo "WARN: sw_transition_req patch not applied" }
proc sw_transition_req [info args sw_transition_req] $_b
foreach {v d} {TARGET -1 TOK {} QUAL -1 STRP 0 CTRL 0 EXP -1 QFORCE 0} { if {![info exists $v]} { set $v $d } }
poll off

proc rd32 {a} {
	if {[catch {read_memory $a 32 1 phys} v]} { return -1 }
	return [lindex $v 0]
}

targets mcu
catch {echo [format "MCU HW_FLOW_STATUS (DMI 0x5F) = 0x%08x" [riscv dmi_read 0x5F]]}

if {$QUAL >= 0 || $STRP} {
	if {([riscv dmi_read 0x5F] & 0xF) == 6} { riscv dmi_write 0x75 0x1; sleep 100 }
	targets clp
	if {[catch {riscv dmi_read 0x61} go] == 0 && $go == 0} { riscv dmi_write 0x61 0x1 }
	sleep 2000
	targets mcu
	catch {mcu arp_examine}
	riscv set_mem_access sysbus
	set c [rd32 0x70030004]
	if {$c < 0 && !$QFORCE} { echo "LC RESULT: INCONCLUSIVE (MCU SBA cannot access WRAP_CTRL)"; shutdown error }
	if {$c < 0} {
		echo "QFORCE: MCU SBA cannot access WRAP_CTRL, QUAL not written, sending transition anyway"
	} else {
		echo [format "WRAP_CTRL (0x70030004) read = 0x%08x" $c]
		if {$QUAL >= 0} {
			set n [expr {$QUAL ? ($c | 1) : ($c & ~1)}]
			write_memory 0x70030004 32 [list $n] phys
			echo [format "WRAP_CTRL write 0x%08x -> readback 0x%08x (RMA_SCRAP_QUAL = %d)" $n [rd32 0x70030004] $QUAL]
		}
		if {$STRP} { echo [format "STRPST word (0x400C3000) = 0x%08x" [rd32 0x400C3000]] }
		echo [format "CPTRA_WRAP_IN_STS (0x70030008) = 0x%08x" [rd32 0x70030008]]
	}
}

targets lcc
catch {lcc arp_examine}
set ok 0
for {set i 0} {$i < 200} {incr i} {
	set v [riscv dmi_read $LC_CTRL_STATUS_OFFSET]
	if {($v & 0x3) == 0x3} { set ok 1; break }
	sleep 10
}
if {!$ok} {
	echo [format "LCC NOT READY: STATUS = 0x%08x" $v]
	catch {echo [format "LC state reg = 0x%08x, cnt reg = 0x%08x" [riscv dmi_read $LC_CTRL_LC_STATE_OFFSET] [riscv dmi_read $LC_CTRL_LC_TRANSITION_CNT_OFFSET]]}
	echo "LC RESULT: LCC_NOT_READY"
	shutdown
}
set st0 [read_lc_state]
set cnt0 [read_lc_counter]
echo [format "LCC STATUS = 0x%08x" [riscv dmi_read $LC_CTRL_STATUS_OFFSET]]

if {$TARGET < 0} {
	echo "LC RESULT: READ state $st0 count $cnt0"
	shutdown
}
# v4 5.3 Step 2: 0x69 = MCU FW holds the interface; REGWEN 0 = POST_TRANSITION (POR needed)
if {$EXP >= 0 && $st0 != $EXP} { echo "LC RESULT: START_STATE_MISMATCH expect $EXP, read state $st0 count $cnt0 (no transition)"; shutdown }
riscv dmi_write $LC_CTRL_CLAIM_TRANSITION_IF_OFFSET 0x96
set clm [riscv dmi_read $LC_CTRL_CLAIM_TRANSITION_IF_OFFSET]
set rwen [riscv dmi_read $LC_CTRL_TRANSITION_REGWEN_OFFSET]
echo [format "CLAIM_TRANSITION_IF = 0x%02x, TRANSITION_REGWEN = %d" $clm $rwen]
if {$clm != 0x96} { echo [format "LC RESULT: CLAIM_FAILED 0x%02x (no transition)" $clm]; shutdown }
if {$rwen != 1} { riscv dmi_write $LC_CTRL_CLAIM_TRANSITION_IF_OFFSET 0; echo "LC RESULT: REGWEN_0 (no transition)"; shutdown }
riscv dmi_write $LC_CTRL_TRANSITION_CTRL_OFFSET $CTRL
echo [format "TRANSITION_CTRL = 0x%x" [riscv dmi_read $LC_CTRL_TRANSITION_CTRL_OFFSET]]
if {[llength $TOK] == 4} {
	set terr [catch {transition_state $TARGET {*}$TOK 1} tmsg]
} else {
	set terr [catch {transition_state $TARGET 0 0 0 0 0} tmsg]
}
if {$terr} {
	echo "transition_state error: $tmsg"
	foreach {n o} [list STATUS $LC_CTRL_STATUS_OFFSET LC_STATE $LC_CTRL_LC_STATE_OFFSET LC_CNT $LC_CTRL_LC_TRANSITION_CNT_OFFSET] {
		if {[catch {riscv dmi_read $o} r]} { echo "  re-read $n: DMI error ($r)" } else { echo [format "  re-read %s = 0x%08x" $n $r] }
	}
	echo "LC RESULT: TRANSITION_DMI_ERROR target $TARGET, state $st0 count $cnt0"
	shutdown
}
set s [riscv dmi_read $LC_CTRL_STATUS_OFFSET]
set st1 [read_lc_state]
set cnt1 [read_lc_counter]
set err {}
foreach {m n} {0x10 CNT_ERR 0x20 TRANS_ERR 0x40 TOKEN_ERR 0x80 RMA_ERR 0x100 OTP_ERR 0x200 STATE_ERR 0x400 BUS_ERR 0x800 OTP_PART_ERR} {
	if {$s & $m} { lappend err $n }
}
if {$s & 0x8} {
	echo [format "LC RESULT: TRANSITION_SUCCESSFUL target %d, STATUS 0x%08x, state %d -> %d, count %d -> %d (POR to apply)" $TARGET $s $st0 $st1 $cnt0 $cnt1]
} else {
	echo [format "LC RESULT: TRANSITION_FAILED target %d, STATUS 0x%08x \[%s\], state %d -> %d, count %d -> %d" $TARGET $s [join $err ,] $st0 $st1 $cnt0 $cnt1]
}
shutdown
