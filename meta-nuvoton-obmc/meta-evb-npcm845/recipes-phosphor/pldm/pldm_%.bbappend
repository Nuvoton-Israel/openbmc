EXTRA_OEMESON:append = " -Dtransport-implementation=af-mctp"

# require pldm-type1andtype3.inc
require ${@bb.utils.contains('DISTRO_FEATURES', 'PLDM-type1and3', 'pldm-type1andtype3.inc', '', d)}
