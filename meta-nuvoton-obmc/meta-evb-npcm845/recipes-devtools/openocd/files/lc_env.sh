# NPCM500 LCC manual LC transition test, Arbel side.  Load after each login:
#   . /usr/share/openocd/scripts/lc_env.sh
# Copies in another directory (older BMC image):  LC_DIR=/home/root; . /home/root/lc_env.sh
LC_DIR=${LC_DIR:-/usr/share/openocd/scripts}

# 128-bit tokens (test_unlock_token.hjson) as 4 x 32-bit words, TOKEN_0 = lowest word first
RAW_UNLOCK="0xa651fd5b 0x7b23de0d 0x5404e149 0x5ba2b2b0"
RAW_UNLOCK_HASH="0xf90fd5b2 0x49914e2d 0x89aa42e6 0x4423165e"
TEST_UNLOCK_1="0x72f04808 0x05f493b4 0x7790628a 0x318372c8"
TEST_UNLOCK_2="0x17c78a78 0xc7b443ef 0xd6931045 0x55e74f3c"
TEST_EXIT="0x2f533ae9 0x341d2478 0x5f066362 0xb5fe1577"
MANUF_TO_PROD="0xf622abb6 0x5d8318f4 0xc721179d 0x51c001f2"
PROD_TO_PROD_END="0x25b8649d 0xe7818e5b 0x826d5ba4 0xd6b633a0"
RMA_TOKEN="$TEST_UNLOCK_1"

# lc "<lcc_trans.tcl settings>"   e.g.  lc "set TARGET -1"
# full output is appended to /home/root/lc_manual.log, only the key lines are shown
# the JTAG1 chain is the same for straps 0010 / 0011 / 0110, so the 0110 cfg serves all three
lc() {
	cd /home/root || return 1
	echo "### $(date '+%F %T') lc \"$1\"" >> /home/root/lc_manual.log
	timeout 150 openocd -f $LC_DIR/0110_jtag1_clp_mcu_lcc.cfg -c "$1" -f $LC_DIR/lcc_trans.tcl 2>&1 | tee -a /home/root/lc_manual.log |
		grep -E 'HW_FLOW|WRAP|STRPST word|LCC STATUS|NOT READY|LC state reg|LC counter reg|CLAIM|TRANSITION_CTRL|Writing tokens|transition_state error|re-read|WARN|Failed to open|LC RESULT'
	kill -9 $(pidof openocd) 2>/dev/null
	return 0
}

# optional UART capture: uart_start <name> before POR, uart_stop <name> after reading
uart_start() {
	stty -F /dev/ttyUSB0 115200 raw -cstopb -echo clocal -hupcl min 1 time 0
	cat /dev/ttyUSB0 > /home/root/uart_$1.log 2>/dev/null &
	UART_PID=$!
}
uart_stop() {
	kill $UART_PID 2>/dev/null
	echo "uart bytes: $(wc -c < /home/root/uart_$1.log)"
	grep -a -E 'Hello|Lifecycle state|CPTRA_WRAP_IN_STS=|STRPST1' /home/root/uart_$1.log | head -8
}
