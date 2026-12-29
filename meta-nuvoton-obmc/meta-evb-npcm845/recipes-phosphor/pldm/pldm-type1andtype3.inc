# Extended pldm implementation of type 1 and 3.

FILESEXTRAPATHS:prepend := "${THISDIR}/files:"

SRC_URI = "git://github.com/Nuvoton-Israel/pldm.git;branch=master_pldm_type1and3;protocol=https"
SRCREV = "c4b609f1a03956b473a5ade47bd0c1c67a414843"

SRC_URI += " \
    file://bios_attrs.json \
"

do_install:append() {
    install -d ${D}${datadir}/pldm/bios
    install -m 0644 ${UNPACKDIR}/bios_attrs.json ${D}${datadir}/pldm/bios/bios_attrs.json
}
