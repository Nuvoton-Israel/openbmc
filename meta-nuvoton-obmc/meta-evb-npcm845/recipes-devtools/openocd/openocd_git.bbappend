# Add libgpiod and libnpcm-jtag dependencies
DEPENDS:append = " libgpiod libnpcm-jtag"

SRCREV_openocd = "91bd4313444c5a949ce49d88ab487608df7d6c37"
# Add patches and source files for NPCM JTAG adapter
FILESEXTRAPATHS:prepend := "${THISDIR}/files:"
SRC_URI:append = " \
    file://0001-add-npcm-jtag-adapter.patch \
    file://0002-add-npcm-jtag-configure-option.patch \
    file://0003-svf-suuport-loop-command.patch \
    file://0004-add-support-for-nct6694-flash.patch \
    file://0005-add-support-for-npcm500-flash.patch \
    file://cm4.cfg \
    file://cm7.cfg \
    file://cm7.cfg \
    file://npcm500_evb.cfg \
    file://caliptra_mcu.cfg \
    file://cm7_jtm1.cfg \
    file://cm7_jtm0.cfg \
    file://caliptra_mcu_jtm0.cfg \
    file://caliptra_mcu_jtm1.cfg \
    file://rtc_switch.tcl \
"

# NPCM500 A2 JTAG slave cfgs, one per JEN1#..JEN4# strap (RD table v6)
# <JEN>_jtag1_*.cfg -> /dev/jtag0 (NPCM500 JTAG1), <JEN>_jtag2_*.cfg -> /dev/jtag1 (JTAG2)
NPCM500_JEN_CFGS = " \
    0001_jtag1_clp_mcu_lcc.cfg \
    0001_jtag2_m7.cfg \
    0010_jtag1_clp_mcu_lcc.cfg \
    0010_jtag2_m7.cfg \
    0011_jtag1_clp_mcu_lcc.cfg \
    0011_jtag2_m7.cfg \
    0100_jtag1_clp.cfg \
    0100_jtag2_mcu.cfg \
    0101_jtag1_mcu.cfg \
    0101_jtag2_lcc.cfg \
    0110_jtag1_clp_mcu_lcc.cfg \
    0110_jtag2_m7.cfg \
    0111_jtag1_clp_mcu_lcc.cfg \
    0111_jtag2_m7.cfg \
    1000_jtag1_clp_mcu_lcc.cfg \
    1000_jtag2_m7.cfg \
    1001_jtag1_m7_clp_mcu_lcc.cfg \
    1010_jtag1_clp_mcu_lcc.cfg \
    1010_jtag2_m7.cfg \
    ctrl_out_check.tcl \
    fc_dai_read.tcl \
    lcc_common.tcl \
    lcc_vol_unlock.tcl \
    lcc_trans.tcl \
    lc_env.sh \
"
SRC_URI:append = " ${@' '.join('file://' + f for f in d.getVar('NPCM500_JEN_CFGS').split())}"

do_install:append() {
    install -d ${D}${datadir}/openocd/scripts
    install -m 0644 ${UNPACKDIR}/cm4.cfg ${D}${datadir}/openocd/scripts/cm4.cfg
    install -m 0644 ${UNPACKDIR}/cm7.cfg ${D}${datadir}/openocd/scripts/cm7.cfg
    install -m 0644 ${UNPACKDIR}/npcm500_evb.cfg ${D}${datadir}/openocd/scripts/npcm500_evb.cfg
    install -m 0644 ${UNPACKDIR}/caliptra_mcu.cfg ${D}${datadir}/openocd/scripts/caliptra_mcu.cfg
    install -m 0644 ${UNPACKDIR}/cm7_jtm1.cfg ${D}${datadir}/openocd/scripts/cm7_jtm1.cfg
    install -m 0644 ${UNPACKDIR}/cm7_jtm0.cfg ${D}${datadir}/openocd/scripts/cm7_jtm0.cfg
    install -m 0644 ${UNPACKDIR}/caliptra_mcu_jtm0.cfg ${D}${datadir}/openocd/scripts/caliptra_mcu_jtm0.cfg
    install -m 0644 ${UNPACKDIR}/caliptra_mcu_jtm1.cfg ${D}${datadir}/openocd/scripts/caliptra_mcu_jtm1.cfg
    install -m 0644 ${UNPACKDIR}/rtc_switch.tcl ${D}${datadir}/openocd/scripts/rtc_switch.tcl
    for f in ${NPCM500_JEN_CFGS}; do
        install -m 0644 ${UNPACKDIR}/$f ${D}${datadir}/openocd/scripts/$f
    done
}

# Override PACKAGECONFIG to only enable linuxgpiod and npcm-jtag
PACKAGECONFIG = "linuxgpiod npcm-jtag"
PACKAGECONFIG[linuxgpiod] = "--enable-linuxgpiod,--disable-linuxgpiod,libgpiod"
PACKAGECONFIG[npcm-jtag] = "--enable-npcm-jtag,--disable-npcm-jtag,libnpcm-jtag"

# Disable unused features to reduce image size
EXTRA_OECONF:append = " \
	--disable-ftdi --disable-xds110 --disable-usb-blaster --disable-usb-blaster_2 \
	--disable-esp-usb-jtag --disable-jtag-vpi --disable-ft232r --disable-presto \
	--disable-usbprog --disable-openjtag --disable-vsllink --disable-rlink --disable-ulink \
	--disable-armjtagew --disable-buspirate --disable-remote-bitbang --disable-stlink \
	--disable-ti-icdi --disable-osbdm --disable-opendous --disable-sysfsgpio \
	--disable-cmsis-dap --disable-cmsis-dap-v2 \
	--disable-dummy --disable-parport --disable-gw16012 \
	--disable-bcm2835gpio --disable-imx_gpio --disable-am335xgpio \
	--disable-ep93xx --disable-at91rm9200 \
	--disable-vdebug --disable-jtag-dpi \
	--disable-verbose --disable-verbose-usb-io --disable-verbose-usb-comms \
"
