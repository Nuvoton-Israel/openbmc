Nuvoton NPCM845 Evaluation Board
================

This is the Nuvoton NPCM845 evaluation board layer.
The NPCM845 is an ARM based SoC with external DDR RAM and supports a large set of peripherals made by Nuvoton.

# Start Here

New to Arbel? Read this page first. It tells you what the pieces are, what to prepare, and which chapter to read
for what you want to do.

## What is what

| Name | What it is |
|------|------------|
| **Arbel** | Nuvoton's codename for the NPCM8xx BMC SoC family. |
| **NPCM845** | The Arbel SoC on this evaluation board (4× Arm Cortex-A35). |
| **EVB** | The NPCM845 evaluation board ("Arbel EVB"). |
| **OpenBMC** | The Linux-based BMC firmware you build from this repository with Yocto/BitBake. |
| **This layer** | `meta-nuvoton-obmc/meta-evb-npcm845`. Its machine is **`evb-npcm845-stage`**, which builds on `meta-nuvoton/conf/machine/evb-npcm845.conf`. |
| **Chip revision** | EVB samples are **A2** or **A3** silicon. U-Boot prints it at boot (`CPU-0: NPCM845 A3 @ ...`). The build keeps `DEVICE_GEN = "A1"` for both; see [Method 1: IGPS](#method-1-igps-image-generation-and-programming-scripts). |

## What you need

| Item | Used for |
|------|----------|
| NPCM845 EVB with its power supply (on-board regulator, `JP_5V_SEL` = 1-2) | Running the BMC |
| Mini-USB cable to **J_USB_TO_UART** | Serial console (and USB power if you use `JP_5V_SEL` = 2-3) |
| Ethernet cable (**J_RGMII** is the port used by the U-Boot TFTP steps) | Network, TFTP, Web UI, Redfish, IPMI |
| Linux build host (see [Prerequisites](#prerequisites)) | Building the image |
| PC with a serial terminal (PuTTY, minicom, screen) | Console |
| TFTP server on the same network | [U-Boot TFTP flashing](#method-2-u-boot-tftp) and [Boot from RAM](#boot-from-ram-tftp) |
| Windows PC with Python 3 and the [IGPS tools](https://github.com/Nuvoton-Israel/igps-npcm8xx) | Only for flashing a blank or unbootable EVB ([IGPS](#method-1-igps-image-generation-and-programming-scripts)) |

## Which chapter do I need?

| I want to… | Read |
|------------|------|
| Bring the EVB up for the first time (set up, build, flash, log in) | [Getting Started](#getting-started) → [First Boot Check](#first-boot-check) |
| See which boot stage and firmware is running from the console log, or find where the boot stops | [Boot Flow and Console Log](#boot-flow-and-console-log) |
| Check that every interface on the EVB works | [Peripheral Verification Guide](README-PERIPHERALS.md); track results in the [verification spreadsheet](docs/evb-npcm845-peripheral-verification.xlsx) |
| Look up the detailed Linux/U-Boot test of one module | [Module Index](README-PERIPHERALS.md#module-index) in the [Peripheral Verification Guide](README-PERIPHERALS.md) |
| Use Composite EAT attestation, OBMF over USB, or the U-Boot eSPI master emulator | [Additional Features](#additional-features) |
| Try OpenBMC without hardware | [QEMU](#qemu) |

## Words you will see

| Term | Meaning |
|------|---------|
| BitBake, `MACHINE`, `DISTRO` | Yocto build tool; the board to build for (`evb-npcm845-stage`); the software flavour (`arbel-evb-entity` = with Entity Manager) |
| DTS / DTB | Device tree source / binary: tells Linux which controllers are enabled and what is wired to them |
| Kconfig, `CONFIG_*` | Kernel build options; a driver must be enabled here *and* its DTS node must be `okay` |
| TIP, TIP FW | The SoC's security subsystem and its pre-signed firmware, packed into `image-u-boot` |
| KMT, SKMT, TFT | Key manifest checked by the TIP ROM; second key manifest, signed by a KMT key; TIP firmware image (L0, L1) |
| IGPS | Nuvoton's Image Generation and Programming Scripts (flashing a blank EVB through its FTDI USB-to-UART port; EVB only) |
| FIU / PSPI | Flash interface units (boot and data SPI NOR) / general-purpose SPI master |
| SMB / I3C | I2C (SMBus) controllers / I3C controllers |
| SIOX (SGPIO) | Serial GPIO expander link to the on-board CPLD |
| KCS, BPC | Host IPMI channel / BIOS POST code (port 80) capture, over eSPI or LPC |
| PECI | Intel CPU thermal/management interface |
| UDC | USB device controller (Virtual Media, KVM keyboard/mouse, USB network) |
| GMAC | Ethernet MAC |
| JTM | JTAG master (programs the on-board CPLD) |
| TMPS | On-die temperature sensor |

## How commands are shown

| Runs on | Command block | Command in example output |
|---|---|---|
| BMC Linux (serial console or SSH, as `root`) | `bash`, no prompt | `root@evb-npcm845-stage:~# gpiodetect` |
| U-Boot console | plain text, no prompt | `U-Boot> sf probe 0:0` |
| Your PC | `bash`, no prompt; the text says "from your PC" | `pc$ curl ...` |

Command blocks can be pasted as is. Example output is in its own block, after the commands.

# Table of Contents

- [Start Here](#start-here)
  - [What is what](#what-is-what)
  - [What you need](#what-you-need)
  - [Which chapter do I need?](#which-chapter-do-i-need)
  - [Words you will see](#words-you-will-see)
  - [How commands are shown](#how-commands-are-shown)
- [Getting Started](#getting-started)
  - [Quick Start](#quick-start)
  - [Hardware Setup](#hardware-setup)
  - [Building OpenBMC](#building-openbmc)
  - [Flash Programming](#flash-programming)
  - [Boot from eMMC](#boot-from-emmc)
  - [Boot from RAM (TFTP)](#boot-from-ram-tftp)
  - [Boot Flow and Console Log](#boot-flow-and-console-log)
  - [First Boot Check](#first-boot-check)
  - [Troubleshooting](#troubleshooting)
- [Peripheral Verification Guide](#peripheral-verification-guide)
- [Additional Features](#additional-features)
  - [Composite EAT Attestation](#composite-eat-attestation)
  - [OBMF (Open Boot and Management Framework over USB)](#obmf-open-boot-and-management-framework-over-usb)
  - [eSPI Master Emulator (U-Boot)](#espi-master-emulator-u-boot)
- [QEMU](#qemu)
  - [QEMU prerequisites](#qemu-prerequisites)
  - [Running QEMU](#running-qemu)
  - [Optional Features](#optional-features)
  - [QEMU Command Reference](#qemu-command-reference)
- [Contact](#contact)

# Getting Started

This guide will help you set up the NPCM845 EVB hardware and build your first OpenBMC image.

## Quick Start

The whole first-time flow, with what you should see at each step:

| Step | Do | You should see |
|------|----|----------------|
| 1 | [Hardware Setup](#hardware-setup): straps, power jumper, console cable | Boot log on the second FTDI serial port at 115200 |
| 2 | Get the source and build (commands below) | `image-bmc` in `build/evb-npcm845-stage/tmp/deploy/images/evb-npcm845-stage/` |
| 3 | [Flash Programming](#flash-programming) | Flash tool / U-Boot reports success |
| 4 | Reset the board | `evb-npcm845-stage login:` on the console |
| 5 | [First Boot Check](#first-boot-check) | Login works, network is up, no failed services |

If a step does not give the expected result, see [Troubleshooting](#troubleshooting).

```bash
# 2. Get the source and build (on the Linux build host)
git clone https://github.com/Nuvoton-Israel/openbmc.git
cd openbmc
git checkout npcm-master
. setup evb-npcm845-stage                              # creates build/evb-npcm845-stage and cd's into it
DISTRO=arbel-evb-entity bitbake obmc-phosphor-image    # first build takes hours
```

## Hardware Setup

### Overview

Before building and flashing OpenBMC, you need to configure the EVB hardware correctly.

### Strap Configuration

Configure the DIP switches on the EVB:

- **SW_STRAP1_8**: Turn **ON** only strap 5, all others should be **OFF**
- This is the default configuration for normal operation

> [!NOTE]
> The automation header (J2) jumpers should be **disconnected** to allow manual strap control via the DIP switches.

### Power Source Selection

Choose your power source using the **JP_5V_SEL** jumper:

| Configuration | Description | Recommended |
|---------------|-------------|-------------|
| **JP_5V_SEL: 1-2** | On-board voltage regulator (12V → 5V) | ✅ **Yes** |
| **JP_5V_SEL: 2-3** | USB VBUS power | For USB-only setups |

**For USB power (2-3 configuration):**
- Connect two Mini-USB cables:
  - **J_USB_TO_UART** - Console and power
  - **J_USB1_DEV** - Additional power
- Both connectors are located next to the USB host connector

### BMC Serial Console

To access the BMC console:

1. Connect a Mini-USB cable to **J_USB_TO_UART**
2. Open your terminal application (e.g., PuTTY, minicom, screen)
3. Configure the serial port:
   - **Port**: Select the **second** serial port from the 4 available options
   - **Baud Rate**: 115200
   - **Data Bits**: 8
   - **Parity**: None
   - **Stop Bits**: 1

4. Power on the EVB - you should see boot logs in the terminal

### Verifying Secure Boot Status

After powering on, check the boot messages for secure boot status:

```text
Nuvoton Technologies: Arbel BMC NPCM8mnx A3
...
TIP_ROM 0x105 ** Secure boot enabled
...
```

Secure boot is always enabled; the only difference between boards is whether keys are fused into OTP (see
[Build Configuration Options](#build-configuration-options)).

## Building OpenBMC

### Prerequisites

- A Linux host supported by the Yocto release in this tree (core layer series `blacksail`); see the [Yocto system
  requirements](https://docs.yoctoproject.org/ref-manual/system-requirements.html#required-packages-for-the-build-host).
- Host packages (from the top-level OpenBMC `README.md`), for Ubuntu:
  ```bash
  sudo apt install git gcc g++ make file wget \
      gawk diffstat bzip2 cpio chrpath zstd lz4
  ```
- At least 50GB free disk space (more if you keep several builds or distros)
- Internet connection for downloading dependencies
- `. setup` with no argument lists all machines; `. setup evb-npcm845-stage` selects this board.
- This layer depends on `github.com/Nuvoton-Israel/openbmc.git`, branch `npcm-master`.

### Build Configuration Options

> [!CAUTION]
> **First build? Skip this section.** The defaults are correct for the Nuvoton EVB. The TIP and signing-key
> options below change what the secure-boot ROM accepts; a wrong setting makes the board drop into recovery and
> you will need [IGPS](#method-1-igps-image-generation-and-programming-scripts) (EVB) or an external SPI programmer
> (your own board) to recover it.

Before building, you may want to configure these options:

#### TIP Firmware (Enabled by Default)

The TIP firmware is a pre-signed binary that requires a Nuvoton key. It's enabled by default in
[`npcm8xx.inc`](https://github.com/Nuvoton-Israel/openbmc/blob/npcm-master/meta-nuvoton/conf/machine/include/npcm8xx.inc#L52):

```conf
TIP_IMAGE ?= "True"
```

**To disable TIP firmware** (for non-TIP BMC versions), set this in `local.conf`:

```conf
TIP_IMAGE = "False"
```

> [!IMPORTANT]
> Ensure your BMC hardware supports the configuration you choose.

#### TIP Firmware Source (Disabled by Default)

By default the build uses the **pre-built, Nuvoton pre-signed** TIP firmware.
This is what you want on an EVB or any production part, because the chip has
Nuvoton keys fused into OTP and only accepts firmware signed with them.

```conf
TIP_FW_SOURCE = "False"   # default, use the pre-signed binary
```

**To build the TIP firmware from source instead**, set this in `local.conf`, or
above the `require` line in your machine conf:

```conf
TIP_FW_SOURCE = "True"
```

> [!IMPORTANT]
> - Put the line **above** the `require` at the top of the machine conf.
>   `npcm8xx.inc` is pulled in by that `require` and already sets a `?=` default,
>   so a line placed after it has no effect. You can also just set it in
>   `local.conf`, which always wins.
> - With `"True"` the image is signed locally with the **public default keys**
>   that ship inside the IGPS repository. A board with Nuvoton keys in OTP will
>   reject it and drop into recovery. Only use this on a part whose OTP holds a
>   key you can sign with, or on a part with secure boot disabled.

#### Custom Signing Keys (Optional)

Signing keys are supplied through `IGPS_KEYS` in
[`npcm8xx-bootloader_04.04.07.bb`](https://github.com/Nuvoton-Israel/openbmc/blob/npcm-master/meta-nuvoton/recipes-bsp/images/npcm8xx-bootloader_04.04.07.bb).
It is empty by default, which means the public default keys from the IGPS repository are used:

```conf
IGPS_KEYS = ""
```

To use your own, put the key files in the bootloader recipe's files directory
(`meta-nuvoton-obmc/meta-evb-npcm845/recipes-bsp/images/npcm8xx-bootloader/` for this machine) and list them:

```conf
IGPS_KEYS = "otp_ecc_key_1.der otp_ecc_key_1_pub.der otp_ecc_key_1_pub.bin"
```

> [!IMPORTANT]
> - This only has an effect when `TIP_FW_SOURCE = "True"`. With `"False"` the
>   signed TIP firmware is copied in as-is, and changing the keys will make the
>   board fail to boot.
> - Each ECC key needs all three files: `.der`, `_pub.der` and `_pub.bin`. If
>   `_pub.der` is missing, IGPS silently regenerates the key.
> - Keys you do not override keep using the public defaults, without any warning.
> - Your public key must also be fused into the chip's OTP. Contact Nuvoton for
>   the OTP programming tools.

#### Memory ECC (Optional)

ECC is turned on in the bootblock header (`MC_CONFIG` bit 0). See [Setup: EDAC](README-PERIPHERALS.md#setup-edac) for
the steps.

#### FIU Clock Speed (Optional)

The SPI flash clocks are set by the bootblock from `FIU0_CLK_DIVIDER`, `FIU1_CLK_DIVIDER` and `FIU3_CLK_DIVIDER`
in `settings.json`. See [FIU flash clock](README-PERIPHERALS.md#fiu-flash-clock) for the values and steps.

### Build Steps

#### Setup Build Environment

```bash
. setup evb-npcm845-stage
```

This initializes the build environment for the NPCM845 EVB.

#### Choose Distribution and Build

OpenBMC supports two inventory management systems:

**Option A: Entity Manager** (Recommended for new projects)

```bash
DISTRO=arbel-evb-entity bitbake obmc-phosphor-image
```

- Uses [Entity Manager](https://github.com/openbmc/entity-manager) for dynamic hardware configuration
- Better support for hot-pluggable components
- Configuration via JSON files

**Option B: Inventory Manager** (Legacy)

```bash
bitbake obmc-phosphor-image
```

- Uses [Phosphor Inventory Manager](https://github.com/openbmc/phosphor-inventory-manager)
- Static hardware configuration

**Option C: Composite EAT Attestation**

```bash
DISTRO=arbel-evb-composite-eat bitbake obmc-phosphor-image
```

- Enables BMC-mediated Composite EAT (Entity Attestation Token) attestation over SPDM
- See [README-COMPOSITE-EAT.md](README-COMPOSITE-EAT.md) for details

**Option D: OBMF (Open Boot and Management Framework) over USB**

```bash
DISTRO=arbel-evb-obmf bitbake obmc-phosphor-image
```

- Builds the OBMF kernel branch with the USB OBMF class drivers
- Uses `nuvoton-npcm845-evb-obmf.dtb` (evb dtb + `nuvoton-npcm845-evb-obmf.dtso` overlay), which describes the OBMF
  SMC on ehci1 port 1
- See [README-OBMF.md](README-OBMF.md) for details

### Build Output

After a successful build, images will be located in:

```text
build/evb-npcm845-stage/tmp/deploy/images/evb-npcm845-stage/
```

| Image | Description | Components |
|-------|-------------|------------|
| **image-bmc** | Complete BMC firmware | U-Boot + Kernel + Root filesystem |
| **image-u-boot** | Bootloader only | TIP FW + BootBlock + OP-TEE + ATF + U-Boot |
| **image-kernel** | Kernel image | FIT Image (Linux kernel + DTB + initramfs) |
| **image-rofs** | Root filesystem | OpenBMC root filesystem (read-only) |
| **image-rwfs** | Read-write filesystem | Empty `rwfs` partition (settings and logs) |
| **image-ramboot** | RAM boot image | Kernel + DTB + initramfs with `image-rofs`, for [Boot from RAM](#boot-from-ram-tftp) |

**For most use cases, you only need `image-bmc` for a complete flash.**

## Flash Programming

There are multiple methods to program the BMC flash. Choose the one that best fits your setup.

| Situation | Use |
|-----------|-----|
| EVB is blank, or does not reach the `U-Boot>` prompt | [Method 1: IGPS](#method-1-igps-image-generation-and-programming-scripts) (EVB only) |
| Board already boots to U-Boot, and you have a TFTP server | [Method 2: U-Boot TFTP](#method-2-u-boot-tftp) |
| You want to try an image without writing flash | [Boot from RAM (TFTP)](#boot-from-ram-tftp) |

### Method 1: IGPS (Image Generation and Programming Scripts)

IGPS writes the **boot chain** (KMT, TIP firmware, bootblock, BL31, OP-TEE, U-Boot) to the start of the SPI0 CS0
flash over the EVB's USB-to-UART port. It does not write Linux: once the board reaches `U-Boot>`, program the full
OpenBMC image with [Method 2: U-Boot TFTP](#method-2-u-boot-tftp).

> [!IMPORTANT]
> **EVB only.** IGPS works through the EVB's FTDI USB-to-UART chip. The Arbel ROM code does not support UART
> programming, so IGPS cannot be used on your own board: program its SPI flash with an external SPI programmer.

**Prerequisites:**
- Windows PC with **Python 3** (the IGPS README asks for Python 3.7) on `%PATH%`
- IGPS from the [Nuvoton IGPS repository](https://github.com/Nuvoton-Israel/igps-npcm8xx). This layer builds with
  **IGPS 4.4.7** (commit `e821867`, set in `meta-nuvoton/recipes-bsp/images/npcm8xx-bootloader_04.04.07.bb`); use
  the same version on the PC.
- Mini-USB cable to **J_USB_TO_UART**

#### Chip revision and board

EVB samples are **A2** or **A3** silicon. Check which one you have on the U-Boot console banner, or read the PDID
register. The banner looks like this:

```text
CPU-0: NPCM845 A3 @ Model: Nuvoton npcm845 Development Board (Device Tree)
```

To read PDID, run this at the U-Boot console (`0x08a35850` = A2, `0x0ca35850` = A3):

```text
md.l f0800000 1
```
(Linux: `devmem 0xf0800000 32`.)

Pick the IGPS scripts for your revision (board type **EB** = evaluation board):

| Chip | Board | 1. Reset IGPS inputs | 3a. Program, TIP image (default build) | 3b. Program, no-TIP image |
|------|-------|----------------------|-----------------------------------------|---------------------------|
| A2 | EB | `UpdateInputsBinaries_A2_EB.bat` | `ProgramAll_Secure_EVB.bat` | `Program_NO_TIP_A2_EVB.bat` |
| A3 | EB | `UpdateInputsBinaries_A3_EB.bat` | `ProgramAll_Secure_EVB.bat` | no A3 script in IGPS 4.4.7 |

- A2 and A3 inputs differ only in the fuse map: A2 uses `arbel_fuse_map_A1.xml`, A3 uses `arbel_fuse_map_A3.xml`.
  Both use `UbootHeader_A2.xml` (IGPS has no A3 version).
- `ProgramAll_Secure_EVB.bat` programs `output_binaries\Secure\Kmt_TipFwL0_Skmt_TipFwL1_BootBlock_BL31_Tee_uboot.bin`;
  `Program_NO_TIP_A2_EVB.bat` programs `output_binaries\Basic\image_no_tip.bin`. The default build of this layer
  uses TIP ([TIP Firmware](#tip-firmware-enabled-by-default)), so use the *Secure* script unless you built without TIP.
- SVB and DediProg variants also exist (`UpdateInputsBinaries_A3_SVB.bat`, `*_DediProg.bat`); they are not for the EVB.

**`DEVICE_GEN` in the Yocto build stays `"A1"` for A2 and A3 EVBs.** In this layer it only selects the prebuilt
TIP firmware folder `output_binaries_${DEVICE_GEN}_${IGPS_MACHINE}` of the `npcm8xx-tip-fw` recipe
(`meta-nuvoton/recipes-bsp/images/npcm8xx-tip-fw_0.9.1.0.8.0.bb`). For the EVB that release ships only
`A1_EB` (**no `A2_EB` or `A3_EB`**), so setting `DEVICE_GEN = "A2"` or
`"A3"` with `IGPS_MACHINE = "EB"` breaks the TIP firmware deploy step. The value is set in
`meta-nuvoton/conf/machine/evb-npcm845.conf`:

```conf
IGPS_MACHINE = "EB"
DEVICE_GEN = "A1"
```

#### IGPS programming steps

**Step 1: Prepare the IGPS inputs** (on the Windows PC, in the IGPS folder)

```bat
UpdateInputsBinaries_A3_EB.bat        :: or UpdateInputsBinaries_A2_EB.bat
```
This resets `py_scripts\ImageGeneration\inputs` to the IGPS defaults. To program your own build instead, copy these
files from `tmp/deploy/images/evb-npcm845-stage/` over the ones in `inputs` (the same files the Yocto recipe feeds
to IGPS): `u-boot.bin`, `tee.bin`, `trusted-firmware-a/bl31.bin`, and `arbel_a35_bootblock.bin`
(`arbel_a35_bootblock_no_tip.bin` for a no-TIP image). Then generate the images:

```bat
GenerateAll.bat
```

**Step 2: Put the BMC in programming mode**

The `*_EVB.bat` scripts drive the straps through the EVB's FTDI chip when the **J2 automation jumpers** are fitted:
J2.3–J2.4 (STRAP7, PCB X01 only), J2.7–J2.8 (STRAP5), J2.15–J2.16 (PORST_N). With the jumpers, leave those DIP
switches **OFF** and go to Step 3. Without them, do it by hand:

1. Turn **ON** STRAP7 on the DIP switch
2. Press **PORST_N** (Power-On-Reset)

In both cases close your terminal application first (the script also closes Tera Term).

**Step 3: Program**

```bat
ProgramAll_Secure_EVB.bat             :: TIP image (default build)
Program_NO_TIP_A2_EVB.bat             :: no-TIP image, A2 only
```
The script ends with `Flash Programming Passed :-)`. Programming takes about 1 to 6 minutes.

**Step 4: Return to normal boot**

Turn STRAP7 back **OFF** (normal setting: only strap 5 ON, see [Strap Configuration](#strap-configuration)) and
press **PORST_N**. The console should stop at `U-Boot>`; now flash `image-bmc` with
[Method 2](#method-2-u-boot-tftp).

### Method 2: U-Boot TFTP

**Prerequisites:**
- TFTP server on your network
- Ethernet cable connected to **J_RGMII**
- Working U-Boot on the BMC

#### TFTP programming steps

**Step 1: Set the network**

Power on the EVB and stop at the `U-Boot>` prompt. Each block below can be copied and pasted into the U-Boot
console as is. Set your own addresses (`ipaddr` = the BMC, `serverip` = the TFTP server):

```text
setenv ipaddr 192.168.0.12
setenv serverip 192.168.0.128
setenv netmask 255.255.255.0
setenv gatewayip 192.168.0.254
setenv ethact eth@f0804000
```

`ethact` selects the Ethernet port. U-Boot names the ports after their device tree nodes and lists them at boot
(`Net:   eth0: eth@f0802000, eth1: eth@f0804000, eth3: eth@f0808000`):

| Connector | `ethact` |
|---|---|
| J_SGMII | `eth@f0802000` |
| J_RGMII | `eth@f0804000` |
| J_RMII | `eth@f0808000` |

J_EMC is not enabled in U-Boot. `dhcp` can replace the address lines when the network has a DHCP server.

The default U-Boot environment already boots OpenBMC from flash, so nothing else needs to be set. You do not need
`saveenv`: programming `image-bmc` also erases the saved environment (`u-boot-env` at `0x7c0000`), and U-Boot
starts again with its defaults.

**Step 2: Program Images via TFTP**

**Program complete BMC image:**

```text
tftp 10000000 image-bmc
sf probe 0:0
sf update 0x10000000 0x0 ${filesize}
```

**Program kernel only:**

```text
tftp 10000000 image-kernel
sf probe 0:0
sf update 0x10000000 0x800000 ${filesize}
```

**Program bootloader only:**

```text
tftp 10000000 image-u-boot
sf probe 0:0
sf update 0x10000000 0x0 ${filesize}
```

**Success:** `tftp` ends with `Bytes transferred = ...` and `sf update` prints `... bytes written, ... bytes
skipped`. Then press **PORST_N** and go to [First Boot Check](#first-boot-check).

## Boot from eMMC

The OpenBMC system can be configured to boot from the onboard eMMC storage instead of SPI flash. This provides more
storage capacity and flexibility for the root filesystem.

### eMMC prerequisites

**U-Boot Configuration:** U-Boot needs these options. This layer already adds them
(`recipes-bsp/u-boot/u-boot-nuvoton/emmc.cfg`); check them only if you use your own U-Boot config:

```conf
CONFIG_CMD_UNZIP=y
CONFIG_CMD_EXT4=y
CONFIG_PARTITION_UUIDS=y
CONFIG_EFI_PARTITION=y
```

### Build eMMC Image

Build the OpenBMC image with eMMC support:

```bash
DISTRO=arbel-evb-emmc bitbake obmc-phosphor-image
```

**Output:** The build generates `image-emmc.gz` in the deployment directory:
```text
build/evb-npcm845-stage/tmp/deploy/images/evb-npcm845-stage/image-emmc.gz
```

This image contains:
- FIT image (kernel + DTB + initramfs)
- Root filesystem (rofs)
- Partition layout for dual-bank updates

It does not contain U-Boot. U-Boot stays in SPI flash, and the eMMC build makes its own `image-u-boot`: its default
environment boots from the eMMC (`bootcmd` = `run mmc_bootargs; run mmcboot`, kernel from partition 2, root
`rofs-a`).

### Flash eMMC Image

**Step 0: Program the eMMC build's U-Boot** to SPI flash, as in
[Method 2: U-Boot TFTP](#method-2-u-boot-tftp) ("Program bootloader only"), using `image-u-boot` from the eMMC build.
If the board has a saved environment, load the eMMC boot variables from the new defaults (this keeps the other
variables, such as the MAC addresses):

```text
env default -f bootcmd mmc_bootargs mmcboot
saveenv
```

**Step 1: Transfer Image to BMC**

Using TFTP in U-Boot:

```text
tftp 10000000 image-emmc.gz
```

**Step 2: Write to eMMC**

```text
gzwrite mmc 0 10000000 ${filesize}
```

This command:
- Decompresses the `.gz` image
- Writes it directly to eMMC device 0
- Creates the partition layout automatically

### Configure Boot from eMMC

With the eMMC build's U-Boot, the default environment already boots side A. Set the variables below only if you
want the A/B fallback (try `bootside` first, then the other side). The block can be copied and pasted into the
U-Boot console as is:

- `bootargs`: basic kernel arguments (early console and serial console)
- `setmmcargs`: appends the eMMC root file system to `bootargs`
- `boota` / `bootb`: boot from partition A (primary, `rofs-a`) or partition B (backup, `rofs-b`)
- `mmcboot`: tries the side in `bootside` first, then falls back to the other side
- `bootside`: default boot side; `loadaddr`: kernel load address; `bootcmd`: runs `mmcboot` at power-on
- `saveenv`: saves the settings to flash

```text
setenv bootargs earlycon=uart8250,mmio32,0xf0000000 console=ttyS0,115200n8
setenv setmmcargs 'setenv bootargs ${bootargs} rootwait root=PARTLABEL=${rootfs}'
setenv boota 'setenv bootpart 2; setenv rootfs rofs-a; run setmmcargs; ext4load mmc 0:${bootpart} ${loadaddr} fitImage && bootm; echo Error loading kernel FIT image'
setenv bootb 'setenv bootpart 3; setenv rootfs rofs-b; run setmmcargs; ext4load mmc 0:${bootpart} ${loadaddr} fitImage && bootm; echo Error loading kernel FIT image'
setenv mmcboot 'if test "${bootside}" = "b"; then run bootb; run boota; else run boota; run bootb; fi'
setenv bootside a
setenv loadaddr 0x10000000
setenv bootcmd run mmcboot
saveenv
```

### Boot Process

The boot process follows this sequence:

1. **Primary Boot**: Attempts to boot from the partition specified by `bootside` (default: A)
2. **Fallback**: If primary fails, automatically tries the alternate partition
3. **Dual-Bank Support**: Enables safe firmware updates with rollback capability

### Partition Layout

The eMMC image uses the following partition structure:

| Number | Label | Size | Purpose |
|--------|-------|------|---------|
| 1 | - | 1 MB | Reserved |
| 2 | boot-a | 64 MB | Kernel FIT image (`fitImage`), side A |
| 3 | boot-b | 64 MB | Kernel FIT image (`fitImage`), side B |
| 4 | rofs-a | 256 MB | Root filesystem, side A |
| 5 | rofs-b | 256 MB | Root filesystem, side B |
| 6 | rwfs | 256 MB | Read-write filesystem (settings and logs) |

The layout is defined in `meta-nuvoton/files/wic/emmc-nuvoton.wks.in`.

### eMMC Troubleshooting

**Image fails to write:**
- Verify eMMC is detected: `mmc list`
- Check available space: `mmc dev 0; mmc info`

**Boot fails:**
- Verify partition layout: `mmc part`
- Check boot variables: `printenv bootcmd`
- Manually load kernel: `ext4load mmc 0:2 ${loadaddr} fitImage`

## Boot from RAM (TFTP)

Boots OpenBMC entirely from RAM: U-Boot loads one file, `image-ramboot`, over TFTP and boots it. The kernel and the
root filesystem are not read from the SPI flash or the eMMC, so this works before the flash is programmed, or to try
an image without writing it anywhere. U-Boot itself still starts as usual.

`image-ramboot` is built by every SPI-NOR flash distro (`openbmc-phosphor`, `arbel-evb-entity`,
`arbel-evb-composite-eat`, `arbel-evb-obmf`, `arbel-evb-satellite`), next to `image-bmc`, in
`build/evb-npcm845-stage/tmp/deploy/images/evb-npcm845-stage/`. It is a FIT image with the kernel, the device tree,
and an initramfs that carries `image-rofs`. The eMMC distros do not build it.

Copy `image-ramboot` to your TFTP server, stop U-Boot at its prompt (Ethernet on **J_RGMII**, as for [Method 2: U-Boot
TFTP](#method-2-u-boot-tftp)) and type the following (`ipaddr` is the BMC's address, `serverip` the TFTP server; the
block can be pasted as is):

```text
setenv ipaddr 192.168.0.12
setenv serverip 192.168.0.128
tftp 0x10000000 image-ramboot
setenv bootargs earlycon=${earlycon} console=${console} overlay-filesystem-in-ram
bootm 0x10000000
```

- Load it at `0x10000000`, not at the default `${loadaddr}` (`0x06208000`): the kernel is unpacked to `0x06200000`, so
  a 50 MB file at `${loadaddr}` would be overwritten while booting.
- Use the `bootargs` above, not the default ones: `overlay-filesystem-in-ram` keeps the read-write layer in RAM
  instead of the `rwfs` flash partition.
- `dhcp` can replace the two `setenv ...ip` lines when the network has a DHCP server.

**Success:** after `Starting kernel ...` the console shows `Flash images found, will use but deferring flash update.`
and `Running with read-write overlay in RAM for this boot.`, then the login prompt. After login, `mount` shows
`/run/image-rofs on /run/initramfs/ro type squashfs` and `/` as an overlay.

How it works: the OpenBMC initramfs moves the `/image-rofs` file it carries to `/run/image-rofs` and loop-mounts it as
the read-only root instead of the `rofs` flash partition. The build step is
`meta-nuvoton-obmc/meta-common/classes/obmc-ramboot.bbclass`, enabled in `conf/machine/evb-npcm845-stage.conf`.

Nothing is saved: settings and logs are lost on every reboot, and the root filesystem (about 40 MB) stays in RAM while
Linux runs.

## Boot Flow and Console Log

Several firmware images run one after another between reset and the login prompt, and they all print to the same
serial console (115200). Use this section to tell from the log **which stage the BMC is in** and **which firmware is
running**.

```text
 TIP core (security)               A35 cores (main CPU)
 -------------------               --------------------
 1. TIP ROM
 2. TIP FW L0
 3. TIP FW L1 ---- starts -------> 4. BootBlock (clocks, DDR training)
 5. TIP FW L1 <--- DDR is ready ---
    loads BL31, OP-TEE, U-Boot
              ---- jump ---------> 6. BL31 (TF-A)
                                   7. OP-TEE
                                   8. U-Boot
                                   9. Linux kernel
                                  10. initramfs
                                  11. systemd, OpenBMC services -> login:
```

### Which stage am I in?

Find the **last** of these lines in your log.

| # | Firmware running | The stage starts with this line | What it does |
|---|---|---|---|
| 1 | **TIP ROM** (in the chip, cannot be changed) | `Nuvoton Technologies: Arbel BMC NPCM8mnx` | Finds the image in SPI flash, checks the KMT and TIP FW L0 signatures |
| 2 | **TIP FW L0** | `>  Arbel TIP FW L0 Version` | Prints the chip revision and reset cause, checks SKMT and TIP FW L1 |
| 3 | **TIP FW L1** | `>  Arbel TIP FW L1 Version` | Checks the bootblock, then releases the A35 |
| 4 | **BootBlock** | `> Arbel A35 BootBlock by Nuvoton Technology Corp.` | Sets the PLLs and flash clocks, trains and tests the DDR |
| 5 | **TIP FW L1** again | `Bootblock notify to TIP that DDR is ready` | Copies BL31, OP-TEE and U-Boot to DDR and checks them; checks the recovery flash (FIU0 CS1), where the TIP FW keeps a backup of the boot chain automatically |
| 6 | **BL31** (Trusted Firmware-A) | `NOTICE:  BL31:` | Secure monitor; stays resident to serve PSCI calls such as starting CPU cores |
| 7 | **OP-TEE** | `I/TC: OP-TEE version:` | Secure OS; stays resident |
| 8 | **U-Boot** | `U-Boot 2026.07` | Loads and checks the kernel FIT image |
| 9 | **Linux kernel** | `Booting Linux on physical CPU` | Starts the drivers |
| 10 | **initramfs** (OpenBMC init script) | `Run /init as init process` | Mounts `rofs` (read-only) and `rwfs` (your settings) as one root filesystem |
| 11 | **systemd** and OpenBMC services | `Welcome to Nuvoton OpenBMC` | Starts the services |
| – | Boot finished | `evb-npcm845-stage login:` | Log in (see [First Boot Check](#first-boot-check)) |

The line prefix also shows who is printing:

| Prefix | Printed by |
|---|---|
| `TIP_ROM` | TIP ROM |
| `NOTICE:  BL31:` | BL31 |
| `I/TC:` | OP-TEE. These lines also appear inside the U-Boot and Linux logs, because OP-TEE stays resident |
| `systemd[1]:`, `[  OK  ]`, `[FAILED]` | systemd |

The console is quiet for a while in these places. **This is normal; do not reset the board:**

| Last line on the console | Quiet time |
|---|---|
| `Uncompressing Kernel Image to 6200000` | about 9 s |
| `copy-base-filesystem-to-ram` | about 22 s |

### Boot log, stage by stage

Shortened (`...`): power-on reset (**PORST_N**) on an NPCM845 A2 EVB that boots a TIP image from SPI
flash. The image is the OBMF flavour of `npcm-v26q3`; versions and addresses differ with your build.

**1. TIP ROM.** `SIG pass` appears twice: for the KMT (key manifest) and for TIP FW L0.
```text
Nuvoton Technologies: Arbel BMC NPCM8mnx A3
TIP_ROM 0x105 ** Secure boot enabled
...
TIP_ROM Try boot from SPI device #0
TIP_ROM 0x204 Found KMT tag 0x80000000
TIP_ROM 0x212 SIG pass
TIP_ROM 0x218 Found TFT tag 0x80001000
TIP_ROM 0x212 SIG pass
TIP_ROM 0x20c Image search passed
...
TIP_ROM 0x116 Jump to TIP FW 0x00020100
```

**2. TIP FW L0.** `Last reset was` gives the reason for this boot.
```text
>  Arbel TIP FW L0 Version 0.8.8
...
Arbel A2
...
Last reset was PORST
...
SKMT          key 1 ECC SIG PASS
Load TIP_FW L1
TFT_L1        key 0 ECC SIG PASS
Jump to L1 image at 0x00020000
```

**3. TIP FW L1 loads the bootblock** and starts the A35.
```text
>  Arbel TIP FW L1 Version 0.7.7
...
Start BOOTBLOCK
BOOTBLOCK     found addr 0x80200000 dst 0xfffb0000 size 0x0001fdf0
BOOTBLOCK     key 1 ECC SIG PASS
...
Release A35, TIP_CTL_STS = 0x00001900 A35_MODE = 0xfffb0230
Wait for bootblock.
```

**4. BootBlock.** Clocks first, then DDR training and a memory test.
```text
> Arbel A35 BootBlock by Nuvoton Technology Corp. Ver 0.5.6
...
>EB
>Last reset was PORST
...
Set FIU0 divider to 5 (50.0 MHz)
CPU CLK = 1000.0 MHz
MC CLK = 1000.0 MHz
...
 ****** DDR4 Init mc_config = 0x00000004
Memory: DDR4-2133
MC Vref training
Bit leveling
...
MC: DRAM active size 0x40000000, ECC disabled
DDR training pass, do mem tests:
Test pass
A35 Bootblock: configure DDR done
Bootblock notify to TIP that DDR is ready
```

**5. TIP FW L1 loads the rest of the boot chain.** Each image must show `SIG PASS`.
```text
Start BL31
BL31          key 1 ECC SIG PASS
Start OPTEE
OPTEE         key 1 ECC SIG PASS
Start UBOOT
UBOOT         key 1 ECC SIG PASS
...
TIP say to A35 to jump to BL31 at addr 0x02000000
```

**6–7. BL31 and OP-TEE.**
```text
NOTICE:  BL31: v2.15.0(release):v2.15.0
NOTICE:  BL31: Built : 16:29:49, May 28 2026
I/TC: OP-TEE version: 4.10.0 (gcc version 16.1.0 (GCC)) #1 Fri Apr 17 09:49:20 UTC 2026 aarch64
I/TC: Primary CPU switching to normal world boot
```

**8. U-Boot.** Press a key during the countdown to stop at `U-Boot>`.
```text
U-Boot 2026.07-g3e3eed89232d-dirty (Oct 01 2026 - 02:57:22 +0000)
CPU-0: NPCM845 A2 @ Model: Nuvoton npcm845 Development Board (Device Tree)
DRAM:  1 GiB
...
Net:   eth0: eth@f0802000, eth1: eth@f0804000, eth3: eth@f0808000
Hit any key to stop autoboot: 0
Booting Kernel from flash at 0x80800000
   Using 'conf-nuvoton-npcm845-evb-obmf.dtb' configuration
   Verifying Hash Integrity ... sha256 using BMC HW accelerator
 + OK
...
   Uncompressing Kernel Image to 6200000
...
Starting kernel ...
```
With [Boot from eMMC](#boot-from-emmc) or [Boot from RAM](#boot-from-ram-tftp), stages 1–7 are the same. U-Boot then
loads the kernel from the eMMC or over TFTP instead of `0x80800000`.

**9. Linux kernel.**
```text
Booting Linux on physical CPU 0x0000000000 [0x411fd040]
Linux version 6.12.63-959a9d7-patch-cc02f84 ...
Machine model: Nuvoton npcm845 Development Board (Device Tree)
...
smp: Brought up 1 node, 4 CPUs
...
optee: initialized driver
Freeing unused kernel memory: 1152K
```

**10. initramfs.**
```text
Run /init as init process
rofs = mtd4 squashfs   rwfs = mtd5 jffs2
copy-base-filesystem-to-ram
```
The layer sets the U-Boot variable `openbmcinit=copy-base-filesystem-to-ram`, so `/init` copies the `rofs` partition
to RAM and mounts it from there; the flash can then be updated while the BMC runs. The image still comes from flash
(unlike [Boot from RAM](#boot-from-ram-tftp), which loads everything over TFTP).

**11. systemd and OpenBMC services.**
```text
Welcome to Nuvoton OpenBMC (OBMF) npcm-v26q3!
systemd[1]: Queued start job for default target Multi-User System.
...
[  OK  ] Reached target Local File Systems.
[  OK  ] Reached target Network.
[  OK  ] Reached target Login Prompts.
[  OK  ] Started Phosphor IPMI KCS DBus Bridge.

evb-npcm845-stage login:
```
Some services are still starting when the login prompt appears. `systemctl list-jobs` shows what is left.

### Where each firmware is stored

Addresses are from the same capture: SPI0 CS0 is mapped at `0x80000000`, so flash offset = address − `0x80000000`.
To update one stage, see [Build Output](#build-output) and [Flash Programming](#flash-programming).

| Firmware | Address | Flash image |
|---|---|---|
| KMT, TIP FW L0, SKMT, TIP FW L1 | `0x80000000`, `0x80001000`, `0x80013000`, `0x80014000` | `image-u-boot` |
| BootBlock, BL31, OP-TEE, U-Boot | `0x80200000`, `0x80220000`, `0x8022a000`, `0x802c4000` | `image-u-boot` |
| Linux kernel, DTB, initramfs (FIT image) | `0x80800000` | `image-kernel` |
| OpenBMC root filesystem | `0x81000000` | `image-rofs` |

`image-bmc` contains all of them.

In DRAM:

| DRAM address | Used by |
|---|---|
| `0x00000000`–`0x061FFFFF` | Reserved (`tip@0x0` in the Linux DTS): TIP, BL31 at `0x02000000`, OP-TEE at `0x02100000`–`0x05FFFFFF` |
| `0x06200000` | Linux kernel, unpacked by U-Boot |
| `0x06208000` | U-Boot load address (`${loadaddr}`); U-Boot then relocates itself to the top of DRAM |

### The boot stops: what to check

| The log stops at, or shows | Check |
|---|---|
| Nothing at all | Power, the [serial port](#bmc-serial-console) (second FTDI port, 115200) and the [straps](#strap-configuration) |
| Stage 1, no `Image search passed` | The ROM found no valid image in SPI flash. Program the boot chain with [IGPS](#method-1-igps-image-generation-and-programming-scripts) (EVB) or an external SPI programmer (your own board) |
| `SIG FAIL` | That image is damaged or signed with the wrong key. Check the signing options in [Build Configuration Options](#build-configuration-options) and program the boot chain again |
| `WARNING!  RECOVERY BOOT!` | The TIP started from the recovery flash (FIU0 CS1) instead of the main flash. Program the main flash again |
| Stage 4, between `DDR4 Init` and `configure DDR done`; `DDR is NOT ready` or `bootblock failed 3 times` | DDR training: check the DDR parts and settings, and use the [DDR debug sweeps](README-PERIPHERALS.md#bootblock-ddr-debug-sweeps) |
| Stages 6–7, no `U-Boot` banner | BL31, OP-TEE or U-Boot does not match the board. Go back to a known good `image-u-boot` |
| Stops at `U-Boot>` | A key was pressed during the countdown (type `boot`), or the kernel image at `0x80800000` is missing or damaged: program `image-kernel` or `image-bmc` |
| `Starting kernel ...`, then nothing | `console=` and `earlycon=` in the `Using bootargs:` line, and the DTB named in the `Using 'conf-...'` line |
| Stage 10, no `Welcome to` after about a minute | `rofs` or `rwfs` is missing or damaged: program `image-bmc` |
| `[FAILED] Failed to start ...` | The boot continues. After login run `systemctl status <service>` and `journalctl -u <service>` |
| The log starts again from `TIP_ROM` | The BMC was reset. Look at the next `Last reset was` line (below) |

`Last reset was` values: `PORST` = power-on reset, `CORST` = core reset, `WD0`–`WD2` = watchdog 0–2,
`SW1`–`SW3` = software reset, `TIP reset`, `TIP SW ERR reset` and `TIP WD reset` = reset by the TIP.

**No-TIP image:** the bootblock banner ends with `NO TIP MODE`. Stage 5 does not happen: the bootblock loads
BL31, OP-TEE and U-Boot itself and prints `A35 BOOTBLOCK succeeded to load images`.

**Record your own log:** start logging in the terminal program first, then press **PORST_N**. The first stages take only
a few seconds, so they are easy to miss.

## First Boot Check

Use these checks whichever way you booted: from SPI flash ([Flash Programming](#flash-programming)), from
[eMMC](#boot-from-emmc) or from [RAM](#boot-from-ram-tftp). After flashing, press **PORST_N** (or power-cycle) and
watch the serial console.

**1. Boot reaches the login prompt.** You should see U-Boot, then `Starting kernel ...`, then:
```text
evb-npcm845-stage login:
```
Log in as **`root`** / **`0penBmc`** (zero, not the letter O; the default set by `meta-phosphor`).

**2. Basic health (on the BMC console).**
```bash
cat /etc/os-release                 # OpenBMC build information
uname -r                            # kernel version
systemctl --failed                  # ideally "0 loaded units listed"
ip -4 addr                          # eth0 = J_SGMII, eth1 = J_RGMII, eth2 = J_EMC, eth3 = J_RMII
```

Reference output (the default `arbel-evb-entity` image; your build ID, date and addresses will differ):
```text
evb-npcm845-stage login: root
Password:
root@evb-npcm845-stage:~# cat /etc/os-release
ID=arbel-evb-entity
NAME="Nuvoton OpenBMC (Entity Manager)"
VERSION="npcm-v26q3"
...
OPENBMC_TARGET_MACHINE="evb-npcm845-stage"
root@evb-npcm845-stage:~# uname -r
6.12.63-4a85dbd-patch-1b4e684
root@evb-npcm845-stage:~# systemctl --failed
  UNIT LOAD ACTIVE SUB DESCRIPTION

0 loaded units listed.
root@evb-npcm845-stage:~# ip -4 addr
1: lo: <LOOPBACK,UP,LOWER_UP> mtu 65536 qdisc noqueue qlen 1000
    inet 127.0.0.1/8 scope host lo
2: eth0: <BROADCAST,MULTICAST,UP,LOWER_UP> mtu 1500 qdisc mq qlen 1000
    inet 192.168.0.12/24 brd 192.168.0.255 scope global dynamic eth0
3: eth1: <BROADCAST,MULTICAST,UP,LOWER_UP> mtu 1500 qdisc mq qlen 1000
    inet 169.254.217.89/16 brd 169.254.255.255 scope link eth1
```
`systemctl --failed` lists `systemd-networkd-wait-online.service` when some Ethernet ports have no cable (it waits for
all of them); this does not affect the BMC. `ip -br` does not work: `ip` is the BusyBox applet. An interface with link
but no DHCP answer gets a `169.254.x.x` link-local address; that is normal, and you can still reach it from a PC on
the same cable.

What the end of a good boot looks like on the console:
```text
U-Boot 2026.07 (...)
CPU-0: NPCM845 A3 @ Model: Nuvoton npcm845 Development Board (Device Tree)     <- A2 or A3, depending on your EVB
DRAM:  1 GiB
...
Booting Kernel from flash at 0x80800000
   Using 'conf-nuvoton-npcm845-evb.dtb' configuration
...
Starting kernel ...

Booting Linux on physical CPU 0x0000000000 [0x411fd040]
Linux version 6.12.63-4a85dbd-patch-1b4e684 ...
Machine model: Nuvoton npcm845 Development Board (Device Tree)
...
[  OK  ] Started Phosphor IPMI KCS DBus Bridge.
[  OK  ] Started OpenBMC Fan Control Daemon.

Nuvoton OpenBMC (Entity Manager) nodistro.0 evb-npcm845-stage ttyS0

evb-npcm845-stage login:
```

**3. Network.** If your network has a DHCP server, an address shows up in `ip -4 addr`. Otherwise set one for
this boot only, for example on J_RGMII:
```bash
ip addr add 192.168.0.12/24 dev eth1
ping -c 3 192.168.0.128             # your PC / TFTP server
```

**4. Remote access (from your PC).**
```bash
ssh root@<bmc-ip>                                       # shell
curl -k -u root:0penBmc https://<bmc-ip>/redfish/v1/    # Redfish service root
ipmitool -I lanplus -H <bmc-ip> -U root -P 0penBmc -C 17 mc info
```
Reference output (Redfish and IPMI from the host PC):
```text
pc$ curl -k -u root:0penBmc https://<bmc-ip>/redfish/v1/
{
  "@odata.id": "/redfish/v1",
  "@odata.type": "#ServiceRoot.v1_15_0.ServiceRoot",
  ...
  "RedfishVersion": "1.17.0",
  ...
}
pc$ ipmitool -I lanplus -H <bmc-ip> -U root -P 0penBmc -C 17 mc info
Device ID                 : 0
Device Revision           : 1
Firmware Revision         : 0.00
IPMI Version              : 2.0
...
```
Web UI: open `https://<bmc-ip>` in a browser and log in with the same account.

**5. Next.** Run the per-interface checks in the [Peripheral Verification Guide](README-PERIPHERALS.md), and
record results in the verification spreadsheet
[`docs/evb-npcm845-peripheral-verification.xlsx`](docs/evb-npcm845-peripheral-verification.xlsx).

## Troubleshooting

### Build fails with disk space error
- Ensure you have at least 50GB free space
- Clean old builds: `bitbake -c cleanall obmc-phosphor-image`

### Cannot access serial console
- Verify you selected the **second** serial port (not the first)
- Check baud rate is set to 115200
- Try a different USB cable

### Flash programming fails
- Verify strap settings match the programming method
- Ensure terminal application is closed during programming
- Check power supply is stable (use on-board VR if possible)

### Boot hangs or fails
- Find the last stage in the console log: see [The boot stops: what to check](#the-boot-stops-what-to-check)
- Check that flash offsets match your configuration
- Try reflashing with `image-bmc` for a complete firmware update
- Check the straps: only strap 5 ON for normal boot (STRAP7 ON is the IGPS programming mode)
- Board drops into recovery after changing TIP or key options: see [Build Configuration
  Options](#build-configuration-options) and reflash with IGPS (EVB) or an external SPI programmer (your own board)

### Cannot log in
- User `root`, password `0penBmc` (digit zero). A password set in your own `local.conf` overrides it.

### No network
- Use `ip link` (`LOWER_UP` = link) and `ip -4 addr` to see which `ethN` has link and an address; match it to the
  connector (eth0 = J_SGMII, eth1 = J_RGMII, eth2 = J_EMC, eth3 = J_RMII). See
  [Network](README-PERIPHERALS.md#network-linux-test-sgmii).

# Peripheral Verification Guide

How to enable and check each NPCM845 interface (GPIO, I2C, I3C, UART, SPI, ADC, fans, Ethernet, USB, eSPI, PCIe and
more) is in [README-PERIPHERALS.md](README-PERIPHERALS.md).

# Additional Features

Optional features, each built with its own distro or U-Boot option and described in its own guide.

## Composite EAT Attestation

The BMC can collect SPDM evidence from the devices behind it and return it as
one signed Composite EAT Bundle through Redfish. Build it with
`DISTRO=arbel-evb-composite-eat`.

The full guide (build, distro changes, collection plan, bundle generation) is
in [README-COMPOSITE-EAT.md](README-COMPOSITE-EAT.md).

## OBMF (Open Boot and Management Framework over USB)

OBMF lets the BMC use a USB-attached SMC (OpenBIC / OBMF device) as a bridge
to remote GPIO, UART, IPMI, SPI, eSPI flash, I2C and I3C. Build it with
`DISTRO=arbel-evb-obmf`.

The full guide (build, kernel config, USB topology and DTS, MCTP link
configuration, channel tests) is in [README-OBMF.md](README-OBMF.md).

## eSPI Master Emulator (U-Boot)

A U-Boot test command (`espi`) that drives the BMC's eSPI pins as GPIOs and bit-bangs the eSPI master protocol, so
one EVB can act as the host and test the eSPI slave of another BMC (KCS, shared memory, virtual wires, OOB, flash
channel). It is not part of the default U-Boot: enable `CONFIG_CMD_ESPI` first.

The full guide (build, wiring, command reference, per-channel tests) is in
[README-ESPI-MASTER.md](README-ESPI-MASTER.md).

# QEMU

This section describes how to build and run the NPCM845 EVB in QEMU emulation.

## QEMU prerequisites

### Build BMC Image

Build the OpenBMC image for the evb-npcm845-stage target:

```bash
. setup evb-npcm845-stage
DISTRO=arbel-evb-entity bitbake obmc-phosphor-image
```

The build will generate the following images in `build/evb-npcm845-stage/tmp/deploy/images/evb-npcm845-stage/`:
- `image-bmc` - Complete BMC firmware image (for MTD flash boot)
- `image-u-boot` - U-Boot bootloader only
- `trusted-firmware-a/bl31.bin` - ARM Trusted Firmware (ATF) binary

For the [eMMC Boot](#emmc-boot) below, build with `DISTRO=arbel-evb-emmc` instead; that build makes
`image-emmc.gz`.

### Build QEMU

Clone and build the Nuvoton QEMU fork with NPCM845 support:

```bash
sudo apt install nettle-dev libusb-1.0-0-dev
git clone https://github.com/Nuvoton-Israel/qemu.git
cd qemu
./configure --target-list=aarch64-softmmu --enable-nettle --disable-gnutls --enable-libusb
make -j $(nproc)
```

This will generate the `qemu-system-aarch64` binary in the `build/` folder.

## Running QEMU

### Standard Boot (MTD Flash)

Run QEMU with the complete BMC image from MTD flash:

```bash
# Set image directory for convenience
export IMG_DIR=${HOME}/openbmc/build/evb-npcm845-stage/tmp/deploy/images/evb-npcm845-stage

# Navigate to QEMU build directory
cd build

# Launch QEMU
./qemu-system-aarch64 -machine npcm845-evb -nographic \
    -drive file=${IMG_DIR}/image-bmc,if=mtd,bus=0,unit=0,format=raw \
    -device loader,force-raw=on,addr=0x2000000,file=${IMG_DIR}/trusted-firmware-a/bl31.bin \
    -device loader,cpu-num=3,addr=0x2000000 \
    -device loader,cpu-num=2,addr=0x2000000 \
    -device loader,cpu-num=1,addr=0x2000000
```

> [!NOTE]
> The `image-bmc` contains U-Boot, kernel, and root filesystem in a single MTD flash image. QEMU does not
> emulate the TIP or the bootblock, so BL31 is loaded straight into DRAM at `0x2000000` and all four CPUs start there.

**Networking (optional).** The command above has no network: QEMU prints `nic npcm-gmac.0 has no peer`. A plain
`-nic user` is **not** picked up by this machine (`requested NIC ... was not created`); name the model, and the first
`-nic` becomes eth0 (`gmac0`). This forwards SSH, Redfish/Web UI and IPMI to your PC:

```text
    -nic user,model=npcm-gmac,hostfwd=tcp:127.0.0.1:2222-:22,hostfwd=tcp:127.0.0.1:2443-:443,hostfwd=udp:127.0.0.1:2623-:623
```

The BMC gets `10.0.2.15` by DHCP from QEMU. From the PC: `ssh -p 2222 root@127.0.0.1`,
`curl -k -u root:0penBmc https://127.0.0.1:2443/redfish/v1/`, and
`ipmitool -I lanplus -H 127.0.0.1 -p 2623 -U root -P 0penBmc -C 17 mc info` (the Redfish forward was tested for this
README; the SSH and IPMI forwards use the same mechanism but were not tried from the PC).

### eMMC Boot

Run QEMU with eMMC storage (requires eMMC-enabled build):

1. **Prepare the eMMC image**

   ```bash
   # Set image directory
   export IMG_DIR=${HOME}/openbmc/build/evb-npcm845-stage/tmp/deploy/images/evb-npcm845-stage

   # Decompress the eMMC image
   gunzip -c ${IMG_DIR}/image-emmc.gz > ${IMG_DIR}/image-emmc.wic

   # Resize to 1GB (optional, adjust as needed)
   qemu-img resize ${IMG_DIR}/image-emmc.wic 1G
   ```

2. **Launch QEMU with eMMC**

   ```bash
   # Navigate to QEMU build directory
   cd build

   # Launch QEMU with eMMC support
   ./qemu-system-aarch64 -machine npcm845-evb -nographic \
       -drive file=${IMG_DIR}/image-u-boot,if=mtd,bus=0,unit=0,format=raw \
       -device loader,force-raw=on,addr=0x2000000,file=${IMG_DIR}/trusted-firmware-a/bl31.bin \
       -device loader,cpu-num=3,addr=0x2000000 \
       -device loader,cpu-num=2,addr=0x2000000 \
       -device loader,cpu-num=1,addr=0x2000000 \
       -drive file=${IMG_DIR}/image-emmc.wic,format=raw,if=sd
   ```

> [!NOTE]
> - The MTD flash contains only U-Boot (`image-u-boot`)
> - The kernel and root filesystem are loaded from the eMMC device (`image-emmc.wic`)
> - The eMMC is attached as an SD card device (`if=sd`)

## Optional Features

### USB Device Passthrough

To pass through a USB device from the host to QEMU:

1. **Identify the USB device**

   ```bash
   lsusb
   ```

   Example output:
   ```text
   pc$ lsusb
   Bus 001 Device 003: ID 1d6b:0104 Linux Foundation Multifunction Composite Gadget
   ```

2. **Set permissions (choose one method)**

   ```bash
   # Method 1: Run QEMU with sudo
   sudo ./qemu-system-aarch64 ...

   # Method 2: Change device permissions
   sudo chmod 666 /dev/bus/usb/001/003
   ```

3. **Add USB passthrough parameter**

   Add the following to your QEMU command (replace vendor/product IDs with your device's):

   ```text
   -device usb-host,vendorid=0x1d6b,productid=0x0104,bus=usb-bus.0
   ```

### SPI Flash on PSPI Bus

To attach a SPI flash device to the Peripheral SPI (PSPI) bus:

```text
-device mx66l1g45g,bus=pspi
```

This emulates a Macronix MX66L1G45G 1Gbit SPI flash on the PSPI bus.

## QEMU Command Reference

### Common Parameters

| Parameter | Description |
|-----------|-------------|
| `-machine npcm845-evb` | Specify NPCM845 EVB machine type |
| `-nographic` | Disable graphical output, use serial console only |
| `-drive file=...,if=mtd` | Attach MTD flash device |
| `-drive file=...,if=sd` | Attach SD/eMMC device |
| `-device loader,...` | Load binary files to specific memory addresses |
| `-device usb-host,...` | USB device passthrough |
| `-device mx66l1g45g,bus=pspi` | Attach SPI flash to PSPI bus |

### Exit QEMU

To exit QEMU, press: `Ctrl-A` then `X`

# Contact

For more product questions, please contact us at:
* bmc_marketing@nuvoton.com
