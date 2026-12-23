# Peripheral Verification Guide

Back to the [main README](README.md). For how commands and output are shown, see
[How commands are shown](README.md#how-commands-are-shown).

## Contents

- [1. Peripheral Tests](#1-peripheral-tests)
  - [How to enable a module](#how-to-enable-a-module)
  - [Module Index](#module-index)
  - [1.1 GPIO](#11-gpio)
  - [1.2 SGPIO (Serial GPIO / SIOX)](#12-sgpio-serial-gpio--siox)
  - [1.3 I2C / SMBus](#13-i2c--smbus)
  - [1.4 I3C](#14-i3c)
  - [1.5 UART / Serial](#15-uart--serial)
  - [1.6 SPI — FIU flash](#16-spi--fiu-flash)
  - [1.7 SPI — PSPI (and bit-banged SPI)](#17-spi--pspi-and-bit-banged-spi)
  - [1.8 ADC](#18-adc)
  - [1.9 PWM & fan tach](#19-pwm--fan-tach)
  - [1.10 Ethernet (GMAC)](#110-ethernet-gmac)
  - [1.11 NC-SI](#111-nc-si)
  - [1.12 USB host](#112-usb-host)
  - [1.13 USB device (UDC)](#113-usb-device-udc)
  - [1.14 Watchdog (WDT)](#114-watchdog-wdt)
  - [1.15 eMMC](#115-emmc)
  - [1.16 PECI](#116-peci)
  - [1.17 eSPI / LPC (KCS, BIOS POST snoop)](#117-espi--lpc-kcs-bios-post-snoop)
  - [1.18 JTAG Master (JTM)](#118-jtag-master-jtm)
  - [1.19 RNG / TRNG](#119-rng--trng)
  - [1.20 Crypto (AES / SHA)](#120-crypto-aes--sha)
  - [1.21 OTP](#121-otp)
  - [1.22 Thermal (TMPS)](#122-thermal-tmps)
  - [1.23 VGA / KVM (VCD, ECE)](#123-vga--kvm-vcd-ece)
  - [1.24 PCIe Root Complex](#124-pcie-root-complex)
  - [1.25 Memory ECC (EDAC) and DDR test](#125-memory-ecc-edac-and-ddr-test)
  - [1.26 PCIe VDM](#126-pcie-vdm)
  - [1.27 PCI mailbox](#127-pci-mailbox)
  - [1.28 PCIe MMBI](#128-pcie-mmbi)
- [2. OpenBMC User-Space Sanity Check](#2-openbmc-user-space-sanity-check)

## 1. Peripheral Tests

### How to enable a module

Each module section has a **Setup** step with the DTS nodes and kernel options the module needs. Apply them like
this (paths are relative to `meta-nuvoton-obmc/meta-evb-npcm845/`):

| Change | Edit this file (source tree) | Add it to the build with |
|---|---|---|
| Linux DTS | `arch/arm64/boot/dts/nuvoton/nuvoton-npcm845-evb.dts` (SoC nodes: `nuvoton-common-npcm8xx.dtsi`) | A patch in the kernel patch folder `recipes-kernel/linux/linux-nuvoton-<ver>/`, plus `SRC_URI:append = " file://<name>.patch"` in the kernel bbappend `recipes-kernel/linux/linux-nuvoton_<ver>.bbappend` (`<ver>` = the kernel you build) |
| Linux kernel config | — | A fragment `<name>.cfg` with the `CONFIG_*=y` lines in the same folder, plus `SRC_URI:append = " file://<name>.cfg"` |
| U-Boot DTS | `arch/arm/dts/nuvoton-npcm845-evb.dts` | A patch in `recipes-bsp/u-boot/u-boot-nuvoton/`, plus `SRC_URI:append` in `recipes-bsp/u-boot/u-boot-nuvoton_%.bbappend` |
| U-Boot config | base: `configs/arbel_evb_defconfig` | A fragment `<name>.cfg` in `recipes-bsp/u-boot/u-boot-nuvoton/`, plus `SRC_URI:append` |

To try a change quickly, edit the source and rebuild:
```bash
devtool modify linux-nuvoton
bitbake obmc-phosphor-image
```
After the build, check the result in `tmp/work/*/linux-nuvoton/*/linux-*-build/.config`, and in the device tree on
the BMC (`ls /proc/device-tree/ahb/`).

### Module Index

The Linux and U-Boot columns show whether a driver exists (✅) or not (—). Each section's **Setup** lists the DTS
nodes and kernel options to enable.

| Section | Detailed tests | Linux | U-Boot | DTS nodes |
|---------|----------------|:-----:|:------:|-------------|
| [1.1 GPIO](#11-gpio) | [GPIO](#gpio-linux-test) | ✅ | ✅ | `gpio0`–`gpio7`, `&pinctrl`, `leds` |
| [1.2 SGPIO](#12-sgpio-serial-gpio--siox) | [SIOX](#siox-linux-test) | ✅ | ✅ | `sgpio1`, `sgpio2` |
| [1.3 I2C / SMBus](#13-i2c--smbus) | [SMBus](#smbus-linux-test-tmp100-sensor) | ✅ | ✅ | `i2c0`–`i2c26` |
| [1.4 I3C](#14-i3c) | [I3C](#i3c-detailed-tests) | ✅ | — | `i3c0`–`i3c5`, `gdma0` |
| [1.5 UART / Serial](#15-uart--serial) | [UART](#uart-detailed-tests), [Host Serial Port](#host-serial-port-detailed-tests) | console | ✅ | `serial0`–`serial6` |
| [1.6 SPI — FIU](#16-spi--fiu-flash) | [FIU](#fiu-linux-test-fiu3), [SPIX](#spix-detailed-tests), [FLM](#flm-detailed-tests) | ✅ | ✅ | `fiu0`, `fiu1`, `fiu3`, `fiux` |
| [1.7 SPI — PSPI](#17-spi--pspi-and-bit-banged-spi) | [PSPI](#pspi-linux-test) | ✅ | ✅ | `pspi`, `spi-gpio` |
| [1.8 ADC](#18-adc) | [ADC](#adc-detailed-tests) | ✅ | — | `adc`, `voltage-divider`, `iio-hwmon` |
| [1.9 PWM & fan tach](#19-pwm--fan-tach) | [FAN](#fan-linux-test) | ✅ | ✅ | `pwm_fan` |
| [1.10 Ethernet (GMAC)](#110-ethernet-gmac) | [Network](#network-linux-test-sgmii) | ✅ | ✅ | `gmac0`–`gmac3` |
| [1.11 NC-SI](#111-nc-si) | [Quick check](#quick-check-nc-si) | ✅ | ✅ | `gmac2` (`use-ncsi`) |
| [1.12 USB host](#112-usb-host) | [USB](#usb-linux-test-virtual-media) | ✅ | ✅ | `ehci1`/`ohci1`, `ehci2`/`ohci2` |
| [1.13 USB device (UDC)](#113-usb-device-udc) | [USB](#usb-linux-test-virtual-media) | ✅ | ✅ | `udc0`–`udc9` |
| [1.14 Watchdog](#114-watchdog-wdt) | [Watchdog](#watchdog-linux-test), [Software Reset](#software-reset-detailed-tests) | ✅ | ✅ | `watchdog0`–`watchdog2`, `rstc` |
| [1.15 eMMC](#115-emmc) | [EMMC](#emmc-linux-test) | ✅ | ✅ | `sdhci` |
| [1.16 PECI](#116-peci) | [PECI](#peci-linux-test) | ✅ | — | `peci0` |
| [1.17 eSPI / LPC](#117-espi--lpc-kcs-bios-post-snoop) | [ESPI](#espi-detailed-tests), [eSPI slave](#espi-slave-channels-detailed-tests), [VWGPIO](#vwgpio-detailed-tests), [BIOS POST Code](#bios-post-code-detailed-tests), [eSPI MMBI](#espi-mmbi-detailed-tests) | ✅ | ✅ | `kcs1`–`kcs3`, `lpc_bpc`, `espi`, `espi_slave`, `espi_flash`, `vw_gpio` |
| [1.18 JTAG Master](#118-jtag-master-jtm) | [JTAG Master](#jtag-master-linux-test-program-the-onboard-cpld) | ✅ | — | `jtm1`, `jtm2` |
| [1.19 RNG](#119-rng--trng) | [RNG](#rng-detailed-tests) | ✅ | ✅ | `rng`, `rng_tip` |
| [1.20 Crypto](#120-crypto-aes--sha) | [AES](#aes-linux-test), [SHA](#sha-linux-test) | ✅ | ✅ | `aes`, `sha` |
| [1.21 OTP](#121-otp) | [OTP](#quick-check-otp) | — | ✅ | `fuse` (U-Boot: `nuvoton,npcm845-otp`) |
| [1.22 Thermal](#122-thermal-tmps) | [TMPS](#tmps-detailed-tests) | ✅ | — | `tmps`, `thermal-zones` |
| [1.23 VGA / KVM](#123-vga--kvm-vcd-ece) | [VGA](#vga-output) | ✅ (KVM) | — | `vcd`, `ece` |
| [1.24 PCIe RC](#124-pcie-root-complex) | [PCIE RC](#pcie-rc-linux-test-with-a-poleg-evb-as-the-endpoint) | ✅ | ✅ | `pcie` |
| [1.25 Memory ECC and DDR test](#125-memory-ecc-edac-and-ddr-test) | [EDAC](#edac-linux-test-error-injection), [mtest](#edac-u-boot-test-memory-test-mtest), [DDR sweeps](#bootblock-ddr-debug-sweeps) | ✅ | ✅ (`mtest`) | `mc` (needs ECC on in the bootblock) |
| [1.26 PCIe VDM](#126-pcie-vdm) | [Quick check](#quick-check-vdm) | ✅ | — | `vdma` |
| [1.27 PCI mailbox](#127-pci-mailbox) | [Quick check](#quick-check-pci-mailbox) | ✅ | — | `pcimbox1`, `pcimbox2` |
| [1.28 PCIe MMBI](#128-pcie-mmbi) | [Quick check](#quick-check-pcie-mmbi) | ✅ | — | your own `nuvoton,npcm845-pci-mmbi` node |

Not covered: EMC (not in NPCM845) and RTC (no RTC block in the NPCM845M datasheet). Other blocks without their own
section: `&gdma0`–`&gdma2` (`drivers/dma/nuvoton/npcm_gdma.c`, `CONFIG_NPCM_GDMA`; used by [I3C](#14-i3c)) and the TIP
mailbox `&tip_mbox` (`drivers/mailbox/npcm-mailbox.c`, `CONFIG_NPCM_MBOX`) with its client `nuvoton,cerberus`
(`drivers/soc/nuvoton/npcm-cerberus.c`, `CONFIG_NPCM_MBOX_CERBERUS`; used by [Composite
EAT](README.md#composite-eat-attestation)).

### 1.1 GPIO

The NPCM845 has eight GPIO banks of 32 lines (GPIO0–255). Most pins are shared with other functions, so a pin works
as GPIO only when no enabled node claims it.

| Function | DTS node | Kernel config | Test |
|---|---|---|---|
| GPIO banks (GPIO0–255) | `gpio0`–`gpio7` under `&pinctrl` | `CONFIG_PINCTRL_NPCM8XX` | [Quick check](#quick-check-gpio) |
| Pin mux / pin config, default level at boot | `&pinctrl` (`nuvoton,npcm845-pinctrl`), `pinctrl-0` | same | [Quick check](#quick-check-gpio) step 2 |
| GPIO LEDs | `leds` (`gpio-leds`) | `CONFIG_LEDS_GPIO` | [Quick check](#quick-check-gpio) step 4 |
| User-space access | — | `CONFIG_GPIO_CDEV` (libgpiod), `CONFIG_GPIO_SYSFS` | [Detailed tests](#gpio-linux-test) |

- **Linux drivers:**
  - GPIO banks (GPIO0–255): `drivers/pinctrl/nuvoton/pinctrl-npcm8xx.c`
  - Pin mux / pin config, default level at boot: same driver (pinmux and GPIO in one driver)
  - GPIO LEDs: `drivers/leds/leds-gpio.c`
- **U-Boot:** `drivers/pinctrl/nuvoton/pinctrl-npcm8xx.c` and `drivers/gpio/npcm_gpio.c` (command `gpio`).
- **Numbering:** GPIO*n* is line *n* % 32 of `gpiochip`*n* / 32. For example, GPIO0 and GPIO1 are lines 0 and 1 of
  `gpiochip0`, and GPIO70 is line 6 of `gpiochip2`.

#### Setup: GPIO

1. **DTS.** The banks are defined in `nuvoton-common-npcm8xx.dtsi`; nothing is needed to use a pin as GPIO,
   as long as no enabled node muxes it to another function. In the board DTS you can add:
   ```dts
   /* Default output level at boot: define a pin group, then append it to pinctrl-0 */
   &pinctrl {
           pinctrl-names = "default";
           pinctrl-0 = <... &pin96_oh>;

           pin96_oh: pin96_oh {
                   pins = "GPIO96/CP1_GPIO7/TP_GPIO7";
                   bias-disable;
                   output-high;
           };
   };

   /* Line names, shown by gpioinfo (32 per bank) */
   &gpio3 {
           gpio-line-names = "SMC_FORCE_DL", "", "", ...;
   };

   /* LEDs */
   / {
           leds {
                   compatible = "gpio-leds";
                   heartbeat {
                           label = "heartbeat";
                           gpios = <&gpio3 2 GPIO_ACTIVE_HIGH>;    /* GPIO98 */
                   };
           };
   };
   ```
   Append to the existing `pinctrl-0` list; **do not replace it**.
2. **Slew rate and drive strength (DTS).** Both are set in a pin-config node under `&pinctrl`, the same way as
   `pin96_oh` above. Only some pins support them; the driver returns an error for any other pin or value, and the
   whole `pinctrl-0` state then fails to apply.

   | Property | Values | Pins | Register |
   |---|---|---|---|
   | `slew-rate` | `<0>` low (default), `<1>` high | 0–7, 10–25, 32–34, 37–40, 84–86, 96–101, 106–113, 120–127, 136–143, 148–152, 154, 156–160, 178–180, 183–185, 187–189, 194–199, 202, 208–231, 235, 240–247, 250 | `GPnOSRC` (bank base + 0x5c) |
   | `drive-strength` = `<2>` or `<4>` (mA) | low / high | 42, 57, 58, 91, 92, 190 | `GPnODSC` (bank base + 0x60) |
   | `drive-strength` = `<2>` or `<8>` | low / high | 47 | `GPnODSC` |
   | `drive-strength` = `<4>` or `<8>` | low / high | 80–83, 102, 103, 144–147 | `GPnODSC` |
   | `drive-strength` = `<4>` or `<12>` | low / high | 231 | `GPnODSC` |
   | `drive-strength` = `<8>` or `<12>` | low / high | 8, 9, 84–86, 148–152, 154, 156–160, 162, 175–180, 183–186, 188, 189, 203, 210–217, 224–230, 250 | `GPnODSC` |
   | `drive-strength` = `<8>`, `<12>`, `<16>` or `<24>` | one setting shared by all six pins | 110–113, 208, 209 (RGMII2 TX) | GCR `DSCNT` bits 7:6 (0xf0800078) |

   Source: the `pincfg[]` table (`SLEW`, `DSTR(lo, hi)`) in `drivers/pinctrl/nuvoton/pinctrl-npcm8xx.c`. The bank
   base is `0xf0010000 + bank × 0x1000`, where bank = GPIO / 32 and bit = GPIO % 32.

   ```dts
   &pinctrl {
           pinctrl-0 = <... &pin17_slew &pin110_ds &pin80_ds>;

           /* High slew rate on PSPI_DI (GPIO17); the EVB DTS defines pin17_slew this way */
           pin17_slew: pin17-slew {
                   pins = "GPIO17/PSPI_DI/CP1_GPIO5";
                   slew-rate = <1>;
           };

           /* RGMII2 TX: one setting covers GPIO110-113, 208, 209 */
           pin110_ds: pin110-ds {
                   pins = "GPIO110/RG2_TXD0/DDRV0/R3_TXD0";
                   drive-strength = <12>;
           };

           /* Several pins in one node */
           pin80_ds: pin80-ds {
                   pins = "GPIO80/PWM0", "GPIO81/PWM1";
                   drive-strength = <8>;
           };
   };
   ```
   - **Node name** must start with `pin` (binding pattern `^pin`). `pins` takes the full pin name from the
     driver's `npcm8xx_pins[]` table or from `pinctrl/.../pins` in debugfs (`GPIO17/PSPI_DI/CP1_GPIO5`, not
     `GPIO17`).
   - **Pin mux is unchanged.** A pin-config node does not change the function. A pin that `&pspi` or `&gmac1`
     muxes keeps that function and gets the new slew rate or drive strength.
   - **Where to reference it.** Use `&pinctrl`'s `pinctrl-0`, as above, to apply it when the pinctrl driver probes.
     Or add it to the consumer's `pinctrl-0` (for example `pinctrl-0 = <&rg2_pins &pin110_ds>;` in `&gmac1`) to
     apply it when that driver probes.
   - **`drive-strength` 16 / 24.** The binding lists only `0, 1, 2, 4, 8, 12`, so `make dtbs_check` warns about
     16 and 24 on the RGMII pins. The driver accepts them.
   - **U-Boot** (`drivers/pinctrl/nuvoton/pinctrl-npcm8xx.c`) parses the same two properties with the same pin
     table. But every pin-config property except `slew-rate` first muxes the pin to GPIO. In the U-Boot DTS, set
     `drive-strength` only on pins used as GPIO, and leave function pins to the kernel. U-Boot has no `DSCNT`
     handling for pins 110–113, 208 and 209.

   Check after boot:
   ```bash
   D=/sys/kernel/debug/pinctrl/pinctrl@f0010000-npcm8xx-pinctrl
   grep -E "^pin (17|80|110) " $D/pinconf-pins
   devmem 0xf001005c 32
   devmem 0xf0012060 32
   devmem 0xf0800078 32
   ```
   - `devmem 0xf001005c` is bank 0 `GPnOSRC`: bit *n* = 1 means high slew on GPIO*n*.
   - `devmem 0xf0012060` is bank 2 `GPnODSC` (GPIO64–95): bit = 1 means the high value from the table.
   - `devmem 0xf0800078` is `DSCNT`: bits 7:6 = 0/1/2/3 means 8/12/16/24 mA.

   In `pinconf-pins`, `slew rate` shows the raw `GPnOSRC` bit: `0x0` means low, and any non-zero value
   (`0x20000` for GPIO17) means high. Read `slew rate` and `output drive strength` only for pins listed in the
   table above; for other pins the field is not meaningful (for example `16777194 mA`). Example from the EVB:
   ```text
   pin 17 (GPIO17/PSPI_DI/CP1_GPIO5): input bias pull down (0 ohms), output drive push pull, output drive strength (16777194 mA), slew rate (0x20000)
   pin 80 (GPIO80/PWM0): input bias pull up (0 ohms), output drive push pull, output drive strength (4 mA), slew rate (0x0)
   pin 110 (GPIO110/RG2_TXD0/DDRV0/R3_TXD0): input bias disabled, output drive push pull, output drive strength (12 mA)
   0x000E00FF
   0x00000000
   0x00000046
   ```
3. **Kernel config:**
   ```conf
   CONFIG_PINCTRL_NPCM8XX=y
   CONFIG_GPIOLIB=y
   CONFIG_GPIO_CDEV=y
   CONFIG_GPIO_CDEV_V1=y
   CONFIG_GPIO_SYSFS=y
   CONFIG_LEDS_GPIO=y
   ```
4. **U-Boot config:** `CONFIG_DM_GPIO=y`, `CONFIG_NPCM_GPIO=y`, `CONFIG_CMD_GPIO=y` (`CONFIG_GPIO_HOG=y` for hogs).
   U-Boot drives GPIOs directly, so its DTS only needs the pin muxed to GPIO.

<details><summary>Example: EVB DTS (<code>nuvoton-npcm845-evb.dts</code>)</summary>

```dts
&pinctrl {
    pinctrl-names = "default";
    pinctrl-0 = <
            &jtag2_pins
            &lpc_pins
            &spix_pins
            &pin0_slew
            &pin1_slew
            &pin2_slew
            &pin3_slew
            &pin4_slew
            &pin5_slew
            &pin6_slew
            &pin7_slew
            &pin17_slew
            &pin18_slew
            &pin19_slew
            &pin108_slew
            &pin109_slew
            &pin96_oh>;

        pin96_oh: pin96_oh {
            pins = "GPIO96/CP1_GPIO7/TP_GPIO7";
            bias-disable;
            output-high;
        };

        gpio3: gpio@f0013000 {
            /* SMC_FORCE_DL=gpio96 */
            gpio-line-names =
            /*96-127*/
            "SMC_FORCE_DL","","","","","","","",
            "","","","","","","","",
            "","","","","","","","",
            "","","","","","","","";
        };
};

leds {
    compatible = "gpio-leds";
    heartbeat {
        label = "heartbeat";
        gpios = <&gpio3 2 GPIO_ACTIVE_HIGH>; /* gpio98 */
    };
    identify {
        label = "identify";
        gpios = <&gpio1 29 GPIO_ACTIVE_HIGH>; /* gpio61 */
    };
};
```
</details>

#### Quick check: GPIO

**HW setup:** a loopback wire from GPIO0 (J4.3) to GPIO1 (J4.4). In the EVB DTS these pins belong to `&i2c18`
(SMB18): disable `&i2c18` first, or use two unclaimed GPIOs.

```bash
# 1. GPIO controllers: 8 SoC banks of 32 lines, then the SGPIO chip
gpiodetect

# 2. Who owns GPIO0/GPIO1? A driver name means the pin is not free
grep -E '^pin (0|1) ' /sys/kernel/debug/pinctrl/pinctrl@f0010000-npcm8xx-pinctrl/pinmux-pins

# 3. Loopback test (GPIO0 -> GPIO1)
gpioset gpiochip0 0=1 && gpioget gpiochip0 1      # expect 1
gpioset gpiochip0 0=0 && gpioget gpiochip0 1      # expect 0

# 4. LEDs: heartbeat = GPIO98, identify = GPIO61
ls /sys/class/leds/
echo 0 > /sys/class/leds/heartbeat/brightness; sleep 1
echo 1 > /sys/class/leds/heartbeat/brightness
```

Reference output (GPIO0/1 are still owned by SMB18 `fff02000.i2c`; `mmc0::` comes from the SDHCI
driver):
```text
root@evb-npcm845-stage:~# gpiodetect
gpiochip0 [/pinctrl@f0010000/gpio@f0010000] (32 lines)
...
gpiochip7 [/pinctrl@f0010000/gpio@f0017000] (32 lines)
gpiochip8 [f0102000.sgpio] (128 lines)
root@evb-npcm845-stage:~# grep -E '^pin (0|1) ' /sys/kernel/debug/pinctrl/pinctrl@f0010000-npcm8xx-pinctrl/pinmux-pins
pin 0 (GPIO00/IOX1_DI/SMB6C_SDA/SMB18_SDA): fff02000.i2c (GPIO UNCLAIMED) function smb18 group smb18
pin 1 (GPIO01/IOX1_LD/SMB6C_SCL/SMB18_SCL): fff02000.i2c (GPIO UNCLAIMED) function smb18 group smb18
root@evb-npcm845-stage:~# ls /sys/class/leds/
heartbeat  identify   mmc0::
```

**PASS:** `gpioget` returns `1` then `0`, following `gpioset`; the heartbeat LED turns off and on.

**Debug:**
- `Device or resource busy` → the pin is muxed to another function; `pinmux-pins` shows the owner.
- Wrong reading → check the loopback wire, and that no other node drives either pin.

#### GPIO Linux test

Do the [Setup](#setup-gpio) first.

1. **libgpiod** (version 1.6.5, v1 syntax):
   ```bash
   gpioset gpiochip0 0=1         # drive GPIO0 high
   gpioget gpiochip0 1           # read GPIO1 -> 1
   gpioset gpiochip0 0=0
   gpioget gpiochip0 1           # -> 0
   ```

2. **sysfs (optional).** The GPIO numbers are dynamic, so `echo 0 > /sys/class/gpio/export` does not
   mean GPIO0. Find the base of bank 0 first (the 32-line chip with the lowest base, normally 512):
   ```bash
   for c in /sys/class/gpio/gpiochip*; do echo "$c base=$(cat $c/base) ngpio=$(cat $c/ngpio)"; done
   B=512
   echo $((B+0)) > /sys/class/gpio/export
   echo out > /sys/class/gpio/gpio$((B+0))/direction
   echo 1 > /sys/class/gpio/gpio$((B+0))/value
   echo $((B+1)) > /sys/class/gpio/export
   echo in > /sys/class/gpio/gpio$((B+1))/direction
   cat /sys/class/gpio/gpio$((B+1))/value
   ```

3. **Registers (optional).** Bank 0 is at `0xf0010000`; bit *n* is GPIO*n*:

   | Register | Address | Meaning |
   |---|---|---|
   | GPnOE | `0xf0010010` | 1 = output |
   | GPnDOUT | `0xf001000c` | Output value |
   | GPnDIN | `0xf0010004` | Input value |

   ```bash
   devmem 0xf0010010 32          # bit 0 = 1: GPIO0 is an output
   devmem 0xf001000c 32          # bit 0 = 1: GPIO0 drives 1
   devmem 0xf0010004 32          # bit 1 = 1: GPIO1 reads 1
   ```

#### GPIO U-Boot test

```text
gpio set 0
gpio input 1
gpio toggle 0
gpio input 1
```
Expected output (one line per command):
```text
gpio: pin 0 (gpio 0) value is 1
gpio: pin 1 (gpio 1) value is 1
gpio: pin 0 (gpio 0) value is 0
gpio: pin 1 (gpio 1) value is 0
```

### 1.2 SGPIO (Serial GPIO / SIOX)

SGPIO (SIOX) is a serial GPIO expander. Each of the two modules shifts up to 64 outputs and 64 inputs over four pins
to a CPLD or shift registers. On the EVB, SGPIO2 connects to the onboard CPLD, and x86-power-control uses its power,
reset and NMI lines.

| Function | DTS node | Kernel config | Test |
|---|---|---|---|
| SGPIO module | `&sgpio1` (pins `iox1_pins`), `&sgpio2` (pins `iox2_pins`, GPIO4–7); `nuvoton,npcm845-sgpio` | `CONFIG_GPIO_NPCM_SGPIO` | [Quick check](#quick-check-sgpio) |
| Line names for user space | `gpio-line-names` in the SGPIO node | same | [Quick check](#quick-check-sgpio) |

- **Linux drivers:**
  - SGPIO module: `drivers/gpio/gpio-npcm-sgpio.c`
  - Line names for user space: same driver
- **U-Boot:** `drivers/gpio/npcm_sgpio.c` (command `gpio`).
- **Line numbers:** the GPIO chip has outputs first, then inputs. With 64 outputs and 64 inputs, lines 0–63 are
  outputs and 64–127 are inputs.
- **CPLD:** the EVB CPLD must be programmed with the SIOX loopback image first (see
  [JTAG Master](#jtag-master-linux-test-program-the-onboard-cpld)).

#### Setup: SGPIO

1. **DTS.** Enable the module. Set the input and output counts to what your CPLD implements (the SoC dtsi default
   is 64 each), and name the lines that user space looks up by name:
   ```dts
   &sgpio2 {
           status = "okay";
           nuvoton,input-ngpios = <64>;
           nuvoton,output-ngpios = <64>;
           gpio-line-names =
                   "POWER_OUT","RESET_OUT","","","","","","NMI_OUT",   /* outputs 0-7 */
                   ...,
                   "","","PS_PWROK","POST_COMPLETE","POWER_BUTTON","RESET_BUTTON","NMI_BUTTON","",   /* inputs 64-71 */
                   ...;
   };
   ```
   x86-power-control looks up `POWER_OUT`, `RESET_OUT`, `NMI_OUT`, `PS_PWROK`, `POST_COMPLETE`, `POWER_BUTTON`,
   `RESET_BUTTON` and `NMI_BUTTON`. `gpio-line-names` needs one entry per line (128 here).
2. **Kernel config:**
   ```conf
   CONFIG_GPIO_NPCM_SGPIO=y
   CONFIG_GPIO_CDEV=y
   ```
3. **U-Boot config:** `CONFIG_NPCM_SGPIO=y`, `CONFIG_CMD_GPIO=y`.

<details><summary>Example: EVB DTS (<code>nuvoton-npcm845-evb.dts</code>)</summary>

```dts
&sgpio2 {
    status = "okay";
    gpio-line-names =
        "POWER_OUT","RESET_OUT","","","","","","NMI_OUT",
        "g_led","","","","","","","",
        "","","","","","","","",
        "","","","","","","","",
        "","","","","","","","",
        "","","","","","","","",
        "","","","","","","","",
        "","","","","","","","",
        "","","PS_PWROK","POST_COMPLETE","POWER_BUTTON","RESET_BUTTON","NMI_BUTTON","",
        "","","","","","","","",
        "","","","","","","","",
        "","","","","","","","",
        "","","","","","","","",
        "","","","","","","","",
        "","","","","","","","",
        "","","","","","","","";
};
```
</details>

#### Quick check: SGPIO

**HW setup:** CPLD programmed with the SIOX loopback image, which loops output *n* back to input 64 + *n*.

```bash
# 1. Find the SGPIO chip and its named lines
gpiodetect | grep sgpio                    # gpiochip8 [f0102000.sgpio] (128 lines)
gpiofind POWER_OUT                         # -> gpiochip8 0
gpioinfo gpiochip8 | sed -n '66,72p'       # inputs 64-70: PS_PWROK ... NMI_BUTTON

# 2. Toggle the green CPLD LED (output 8, "g_led")
gpioset gpiochip8 8=0; sleep 1
gpioset gpiochip8 8=1

# 3. Interrupt loopback: output 0 -> input 64
gpiomon gpiochip8 64 &
gpioset gpiochip8 0=1
gpioset gpiochip8 0=0
kill %1
```

Reference output:
```text
root@evb-npcm845-stage:~# gpiofind POWER_OUT
gpiochip8 0
root@evb-npcm845-stage:~# gpioinfo gpiochip8
gpiochip8 - 128 lines:
        line   0:  "POWER_OUT"       unused  output  active-high
        line   1:  "RESET_OUT"       unused  output  active-high
        ...
        line   7:      "NMI_OUT" "power-control" output active-high [used]
        line   8:      "g_led"       unused  output  active-high
        ...
        line  66:   "PS_PWROK" "power-control" input active-high [used]
        line  67: "POST_COMPLETE" "power-control" input active-high [used]
        line  68: "POWER_BUTTON" "power-control" input active-high [used]
        line  69: "RESET_BUTTON" "power-control" input active-high [used]
        line  70: "NMI_BUTTON" "power-control" input active-high [used]
root@evb-npcm845-stage:~# gpiomon 8 64 &
root@evb-npcm845-stage:~# gpioset 8 0=1
event:  RISING EDGE offset: 64 timestamp: [   83882.867414528]
root@evb-npcm845-stage:~# gpioset 8 0=0
event: FALLING EDGE offset: 64 timestamp: [   83884.267443984]
```

**PASS:** `gpiochip8` has 128 lines; line 8 toggles the green CPLD LED; the loopback prints a rising and a falling
edge; the power-control lines show `[used]` by `power-control`.

**Debug:**
- No `gpiochip8` → node not enabled or probe failed (`dmesg | grep sgpio`).
- LED or loopback does not change → the CPLD is not programmed with the SIOX image.
- SGPIO outputs (for example host power signals) drop when the BMC resets → the SIOX modules are reset with it.
  The reset controller's WD0RCR/WD1RCR/WD2RCR, SWRSTC1–3, CORSTC and TIPRSTC registers (0xf0801038–0xf080105c)
  select which modules each reset type resets; bits 24–25 are SIOX1/SIOX2 according to the OKS DTS
  (`meta-oks-npcm845/recipes-kernel/linux/linux-nuvoton/nuvoton-npcm845-intel-oks.dts`; check the datasheet).
  Offsets from 0xf0801000: WD0RCR 0x38, WD1RCR 0x3c, WD2RCR 0x40, SWRSTC1 0x44, SWRSTC2 0x48, SWRSTC3 0x4c,
  TIPRSTC 0x50, CORSTC 0x5c; read one with `devmem 0xf0801038 32`, and clear the bits from U-Boot.

#### SIOX Linux test

Do the [Setup](#setup-sgpio) first.

1. **Program the CPLD** (see [JTAG Master](#jtag-master-linux-test-program-the-onboard-cpld)).

2. **Check the chip** with `gpioinfo 8`:

<details><summary>gpioinfo 8 (named lines; full output has 128)</summary>

```text
root@evb-npcm845-stage:~# gpioinfo 8
gpiochip8 - 128 lines:
        line   0:  "POWER_OUT"       unused  output  active-high
        line   1:  "RESET_OUT"       unused  output  active-high
        line   2:      unnamed       unused  output  active-high
        line   3:      unnamed       unused  output  active-high
...
        line   7:      "NMI_OUT" "power-control" output active-high [used]
        line   8:      "g_led"       unused  output  active-high
...
        line  66:   "PS_PWROK" "power-control" input active-high [used]
        line  67: "POST_COMPLETE" "power-control" input active-high [used]
        line  68: "POWER_BUTTON" "power-control" input active-high [used]
        line  69: "RESET_BUTTON" "power-control" input active-high [used]
        line  70: "NMI_BUTTON" "power-control" input active-high [used]
...
        line 126:      unnamed       unused   input  active-high
        line 127:      unnamed       unused   input  active-high
```

</details>

3. **LED and loopback:**
   ```bash
   gpioset 8 8=0          # LED_CPLD_7 off
   gpioset 8 8=1          # LED_CPLD_7 on
   gpiomon 8 64 &
   gpioset 8 0=1          # -> RISING EDGE offset: 64
   gpioset 8 0=0          # -> FALLING EDGE offset: 64
   ```

#### SIOX interrupt stress test

1. On the first console, monitor inputs 64–79 and toggle outputs 0–15 (looped back to 64–79) repeatedly:
   ```bash
   gpiomon 8 64 65 66 67 68 69 70 71 72 73 74 75 76 77 78 79 &
   gpioset 8 0=1 1=1 2=1 3=1 4=1 5=1 6=1 7=1 8=1 9=1 10=1 11=1 12=1 13=1 14=1 15=1
   gpioset 8 0=0 1=0 2=0 3=0 4=0 5=0 6=0 7=0 8=0 9=0 10=0 11=0 12=0 13=0 14=0 15=0
   ```
2. On a second console (SSH), monitor inputs 96–103:
   ```bash
   gpiomon 8 96 97 98 99 100 101 102 103
   ```
3. Connect and disconnect inputs 96–103 to 3.3 V on the J_CPLD header repeatedly:

   | Input | 96 | 97 | 98 | 99 | 100 | 101 | 102 | 103 |
   |---|---|---|---|---|---|---|---|---|
   | J_CPLD pin | 1 | 3 | 5 | 7 | 9 | 10 | 11 | 12 |

**PASS:** the first console shows interrupts on 64–79 every time; the second console shows every edge on 96–103.

### 1.3 I2C / SMBus

The NPCM845 has 27 SMBus modules (SMB0–26), on the J3 and J4 headers of the EVB. SMB24–26 have no pins of their
own: they sit in parallel on the SMB8–10 pins.

| Function | DTS node | Kernel config | Test |
|---|---|---|---|
| SMBus controllers SMB0–26 | `&i2c0`…`&i2c26` (`nuvoton,npcm845-i2c`, 100 kHz default) → buses 0–26 | `CONFIG_I2C_NPCM`, `CONFIG_I2C_CHARDEV` | [Quick check](#quick-check-i2c) |
| TMP100 temperature sensor | `tmp100` child (EVB: bus 6, 0x48) | `CONFIG_SENSORS_LM75` | [TMP100 test](#smbus-linux-test-tmp100-sensor) |
| AT24 EEPROM | `atmel,24c256` child (EVB: bus 1, 0x50) | `CONFIG_EEPROM_AT24` | [Quick check](#quick-check-i2c) |
| IPMB | `ipmb-dev` child (EVB: bus 2 at 0x10, bus 3 at 0x11) | `CONFIG_IPMB_DEVICE_INTERFACE` | — |
| MCTP over I2C | `mctp-controller` and a `mctp-i2c-controller` child (EVB: buses 0 and 4) | `CONFIG_MCTP_TRANSPORT_I2C` | — |
| I2C master selector (mux) | `nuvoton,i2c-mux-npcm` node | `CONFIG_I2C_MUX_NPCM` | — |
| Slave EEPROM (BMC is the target) | `slave-24c02` child (EVB: bus 11, 0x50) | `CONFIG_I2C_SLAVE`, `CONFIG_I2C_SLAVE_EEPROM` | [Slave EEPROM test](#smbus-linux-test-tmp100-sensor) |

- **Linux drivers:**
  - SMBus controllers SMB0–26: `drivers/i2c/busses/i2c-npcm7xx.c`
  - TMP100 temperature sensor: `drivers/hwmon/lm75.c`
  - AT24 EEPROM: `drivers/misc/eeprom/at24.c`
  - IPMB: `drivers/char/ipmi/ipmb_dev_int.c`
  - MCTP over I2C: `drivers/net/mctp/mctp-i2c.c`
  - I2C master selector (mux): `drivers/i2c/muxes/i2c-mux-npcm.c`
  - Slave EEPROM (BMC is the target): `drivers/i2c/i2c-slave-eeprom.c`
- **U-Boot:** `drivers/i2c/npcm_i2c.c` (command `i2c`).
- **Pin sharing:** `i2c15` shares GPIO20 with the PSPI chip select; `i2c18` shares GPIO0/1 with the GPIO test.
  Enable only one function per pin.

#### Setup: I2C

1. **DTS.** Enable each bus you use and add its devices as children. The pins and clock come from the SoC dtsi.
   ```dts
   &i2c6 {
           status = "okay";
           clock-frequency = <400000>;          /* optional, default 100 kHz */
           #address-cells = <1>;
           #size-cells = <0>;
           tmp100@48 {
                   compatible = "tmp100";
                   reg = <0x48>;
           };
   };

   /* MCTP endpoint: the BMC's own address, ORed with I2C_OWN_SLAVE_ADDRESS */
   &i2c0 {
           status = "okay";
           mctp-controller;
           mctp@10 {
                   compatible = "mctp-i2c-controller";
                   reg = <(0x11 | I2C_OWN_SLAVE_ADDRESS)>;
           };
   };

   /* Slave EEPROM: the BMC answers at 0x50 */
   &i2c11 {
           status = "okay";
           slave_eeprom@40000050 {
                   compatible = "slave-24c02";
                   reg = <0x40000050>;
           };
   };
   ```
   `I2C_OWN_SLAVE_ADDRESS` needs `#include <dt-bindings/i2c/i2c.h>`.
2. **Kernel config** (keep the lines for the devices you use):
   ```conf
   CONFIG_I2C=y
   CONFIG_I2C_CHARDEV=y
   CONFIG_I2C_NPCM=y
   CONFIG_I2C_SLAVE=y
   CONFIG_I2C_SLAVE_EEPROM=y
   CONFIG_SENSORS_LM75=y
   CONFIG_EEPROM_AT24=y
   CONFIG_IPMB_DEVICE_INTERFACE=y
   CONFIG_MCTP=y
   CONFIG_MCTP_TRANSPORT_I2C=y
   ```
3. **U-Boot config:** `CONFIG_DM_I2C=y`, `CONFIG_SYS_I2C_NPCM=y`, `CONFIG_CMD_I2C=y`; enable the same buses in the
   U-Boot DTS.

<details><summary>Example: EVB DTS (<code>nuvoton-npcm845-evb.dts</code>)</summary>

```dts
&i2c0 {
    status = "okay";
    mctp-controller;
    mctp@10 {
        compatible = "mctp-i2c-controller";
        reg = <(0x11 | I2C_OWN_SLAVE_ADDRESS)>;
    };
};

&i2c1 {
    status = "okay";
    #address-cells = <1>;
    #size-cells = <0>;
    eeprom@50 {
        compatible = "atmel,24c256";
        reg = <0x50>;
    };
};

&i2c6 {
    status = "okay";
    #address-cells = <1>;
    #size-cells = <0>;
    tmp100@48 {
        compatible = "tmp100";
        reg = <0x48>;
        status = "okay";
    };
};

&i2c11 {
    status = "okay";
    slave_eeprom:slave_eeprom@40000050 {
        compatible = "slave-24c02";
        reg = <0x40000050>;
        status = "okay";
    };

};

/* &i2c2/&i2c3 carry ipmb-dev children; the other buses are just status = "okay" */
```
</details>

#### Quick check: I2C

**HW setup:** none for the onboard TMP100 (bus 6). Buses on J3/J4 need pull-ups to the right I/O voltage if nothing
on the bus provides them.

```bash
# 1. All adapters registered? 27 SMBus (i2c-0..26) + 2 from the I3C controllers (i2c-27, i2c-28):
#    each enabled I3C controller also registers an I2C adapter for I2C devices on its bus
i2cdetect -l | wc -l                         # 29

# 2. Onboard TMP100 on bus 6 (0x48), bound to the lm75 driver -> "UU"
i2cdetect -y 6
H=$(grep -l '^tmp100$' /sys/class/hwmon/hwmon*/name | xargs dirname)
cat $H/temp1_input                           # millidegrees C

# 3. AT24C256 EEPROM on bus 1 (0x50)
hexdump -C -n 32 /sys/bus/i2c/devices/1-0050/eeprom

# 4. Drivers bound
ls /sys/bus/i2c/drivers/lm75/ /sys/bus/i2c/drivers/at24/
```

Reference output:
```text
root@evb-npcm845-stage:~# i2cdetect -l | wc -l
29
root@evb-npcm845-stage:~# i2cdetect -y 6        (row 40: the TMP100 at 0x48 is in use by its driver)
40: -- -- -- -- -- -- -- -- UU -- -- -- -- -- -- --
root@evb-npcm845-stage:~# ls /sys/bus/i2c/drivers/lm75/ /sys/bus/i2c/drivers/at24/
/sys/bus/i2c/drivers/at24/:
1-0050  bind    uevent  unbind

/sys/bus/i2c/drivers/lm75/:
6-0048  bind    uevent  unbind
```

**PASS:** 29 adapters (27 without I3C); `UU` at 6-0048; the temperature is within room range (about 20000–40000); the
EEPROM read returns data without an I/O error.

**Debug:**
- `-110` or timeouts → missing pull-ups, or the bus is held low.
- `NACK` / `-6` → wrong address, or the device is not powered.
- Adapter missing → node disabled, or its pins taken by another function.

#### SMBus Linux test: TMP100 sensor

Do the [Setup](#setup-i2c) first (it uses this TMP100 as the example).

**Test:**
```bash
i2cdetect -y -q 6
for h in /sys/class/hwmon/hwmon*; do [ "$(cat $h/name)" = tmp100 ] && cat $h/temp1_input; done   # m°C
```

#### SMBus Linux test: slave EEPROM

The BMC can act as an I2C target that emulates an EEPROM. Here SMB1 is the EEPROM and SMB0 reads and writes it.

1. **Wiring:** connect SMB0 to SMB1 (SDA to SDA, SCL to SCL).
2. **Kernel config:** `CONFIG_I2C_SLAVE=y`, `CONFIG_I2C_SLAVE_EEPROM=y` (see [Setup](#setup-i2c)).
3. **Create the EEPROM on bus 1** at address 0x64, either at run time:
   ```bash
   echo slave-24c02 0x1064 > /sys/bus/i2c/devices/i2c-1/new_device
   ```
   or in the DTS:
   ```dts
   &i2c1 {
           slave_eeprom: slave_eeprom@40000064 {
                   compatible = "slave-24c02";
                   reg = <0x40000064>;
                   status = "okay";
           };
   };
   ```
   The [Setup](#setup-i2c) example puts one on `&i2c11` at 0x50.
4. **Test from bus 0:**
   ```bash
   i2cdetect -y -q 0                            # 0x64 answers
   i2ctransfer -f -y 0 w2@0x64 0 0 r2           # read 2 bytes at offset 0
   i2ctransfer -f -y 0 w4@0x64 0 0 1 3          # write 0x01 0x03 at offset 0
   i2ctransfer -f -y 0 w2@0x64 0 0 r2           # read back: 0x01 0x03
   echo 0x1064 > /sys/bus/i2c/devices/i2c-1/delete_device
   ```

#### SMBus U-Boot test

The TMP100 (0x48) is on SMB6. To test another bus, wire SMB6 to that bus (0–5, 7–26), then probe the sensor from it:
```text
i2c dev 0                # replace 0 with the bus under test
i2c probe 0x48
```

### 1.4 I3C

The NPCM845 has six I3C controllers (I3C0–5), on the J_I3C header of the EVB. Each can run as a master; I3C
devices, I2C devices and I3C hubs are added as DTS children.

| Function | DTS node | Kernel config | Test |
|---|---|---|---|
| I3C master | `&i3c0`…`&i3c5` (`nuvoton,npcm845-i3c`) | `CONFIG_I3C`, `CONFIG_SVC_I3C_MASTER` | [Quick check](#quick-check-i3c) |
| User-space access | — | `CONFIG_I3CDEV` | [SPD5118 test](#i3c-detailed-tests) |
| DMA (optional) | `dmas` = `&gdma0` channels | `CONFIG_NPCM_GDMA` | — |
| MCTP over I3C | `mctp-controller` | `CONFIG_MCTP_TRANSPORT_I3C` | — |
| I3C hub | `hub@…` child | `CONFIG_I3C_HUB` | [I3C hub test](#i3c-detailed-tests) |
| Alternative NPCM845 master driver | `compatible = "nuvoton,npcm845-i3c-v1"` | `CONFIG_NPCM845_I3C_MASTER` | — |

- **Linux drivers:**
  - I3C master: `drivers/i3c/master/svc-i3c-master.c`
  - User-space access: `/dev/i3c-*`
  - DMA (optional): `drivers/dma/nuvoton/npcm_gdma.c`
  - I3C hub: `drivers/i3c/i3c-hub.c`
  - Alternative NPCM845 master driver: `drivers/i3c/master/npcm845-i3c-master.c`
- **U-Boot:** no I3C driver.
- **Layer patches:** `linux-nuvoton/0005-dts-arm64-evb-npcm845-enable-gdma-on-i3c0.patch` and
  `0007-dts-mctp-i3c-controller.patch` add `dmas` and `mctp-controller`. They were written for `&i3c0`, but on the
  current kernel `do_patch` applies them with reduced context ("Context reduced … to apply fragment" in
  `temp/log.do_patch`), and they land on `&i3c1`. If you need DMA or MCTP on I3C0, fix the patches or set the
  properties yourself.

#### Setup: I3C

1. **DTS.** Enable the controller and set the bus speeds. Add DMA, MCTP and devices as needed:
   ```dts
   &i3c0 {
           status = "okay";
           i3c-scl-hz = <8000000>;
           i2c-scl-hz = <400000>;
           dmas = <&gdma0 0>, <&gdma0 1>;       /* optional */
           dma-names = "tx", "rx";
           mctp-controller;                     /* optional */
   };

   &gdma0 {
           status = "okay";
   };
   ```
   Device children use `reg = <static-address  PID-high  PID-low>`; see the [detailed tests](#i3c-detailed-tests)
   for an SPD5118 and an I3C hub.

   **SCL timing (optional).** By default the driver derives push-pull timing from `i3c-scl-hz` (50% duty cycle)
   and uses 1 MHz open-drain timing. To set the high and low periods yourself (`drivers/i3c/master/svc-i3c-master.c`):

   | Property | Phase | Used when |
   |---|---|---|
   | `i3c-pp-scl-hi-period-ns`, `i3c-pp-scl-lo-period-ns` | Push-pull (I3C SDR) | high ≥ 40 ns and low ≥ high; otherwise `i3c-scl-hz` is used |
   | `i3c-od-scl-hi-period-ns`, `i3c-od-scl-lo-period-ns` | Open-drain (address phase, DAA) | high ≥ the push-pull high period and low ≥ 200 ns; otherwise 1 MHz |

   ```dts
   &i3c3 {
           status = "okay";
           i2c-scl-hz = <400000>;
           i3c-scl-hz = <4000000>;
           i3c-pp-scl-hi-period-ns = <100>;
           i3c-pp-scl-lo-period-ns = <150>;
           i3c-od-scl-hi-period-ns = <300>;
           i3c-od-scl-lo-period-ns = <1000>;
   };
   ```
   - The periods are rounded up to multiples of the I3C clock period, with at most 16 clocks for the push-pull high
     period; the driver prints nothing about them. Check the resulting SCL on a scope.
   - **I3C clock:** the timing is built from the I3C clock. The OKS layer moves it to the 25 MHz reference clock in
     U-Boot (`meta-oks-npcm845/recipes-bsp/u-boot/u-boot-nuvoton/0010-reduce-i3c-mclk-freq-to-25MHz.patch`: CLKSEL
     I3C source, CLKDIV4 bits 15:12 = 0), which gives coarser but longer periods.
   - **Static device properties:** besides `reg` and `assigned-address`, a child can give `dcr` and `bcr`. They are
     read as 8-bit values: `dcr = /bits/ 8 <0xc2>;` (I3C hub).
2. **Kernel config:**
   ```conf
   CONFIG_I3C=y
   CONFIG_SVC_I3C_MASTER=y
   CONFIG_I3CDEV=y
   CONFIG_NPCM_GDMA=y
   CONFIG_MCTP_TRANSPORT_I3C=y
   ```
   For a hub, also add `CONFIG_I3C_HUB=y`. The layer has it as a fragment: add
   `SRC_URI:append = " file://i3c_hub.cfg"` to the kernel bbappend.

<details><summary>Example: EVB DTS (<code>nuvoton-npcm845-evb.dts</code>)</summary>

```dts
&i3c0 {
    status = "okay";
    i3c-scl-hz = <8000000>;
    i2c-scl-hz = <400000>;
};

&i3c1 {
    status = "okay";
    i3c-scl-hz = <8000000>;
    i2c-scl-hz = <400000>;
    dmas = <&gdma0 0>, <&gdma0 1>;
    dma-names = "tx", "rx";
    mctp-controller;
};
```
</details>

#### Quick check: I3C

**HW setup:** an I3C target on J_I3C, for example a JEDEC SPD5118 on I3C0 (J_I3C.1 = SCL, J_I3C.2 = SDA, plus 3.3 V
and GND), added as a child node in the DTS (see [I3C](#i3c-detailed-tests)). I3C I/O voltage is 1.0–1.8 V.

```bash
# 1. Controllers and attached targets
ls /sys/bus/i3c/devices/                     # i3c-0, i3c-1, plus 0-<PID> for each target found
cat /sys/bus/i3c/devices/i3c-0/mode
dmesg | grep -E 'i3c_scl_rate|mconfig'       # one set per controller at probe

# 2. Target details
for d in /sys/bus/i3c/devices/0-*; do echo "$d pid=$(cat $d/pid) da=$(cat $d/dynamic_address)"; done
ls /dev/i3c-*                                # i3cdev node per target

# 3. Read the SPD5118 device type (MR0/MR1)
i3ctransfer -d /dev/i3c-0-4cc51180000 -w "0x00,0x00" -r 2
```

Reference output (probe values for one controller, then the SPD5118 read):
```text
silvaco-i3c-master fff10000.i3c: fclk=100000000, period_ns=10
silvaco-i3c-master fff10000.i3c: mconfig=0x00070671
silvaco-i3c-master fff10000.i3c: i3c_scl_rate=7142857
silvaco-i3c-master fff10000.i3c: pp_high=70, pp_low=70
silvaco-i3c-master fff10000.i3c: od_high=560, od_low=560
root@evb-npcm845-stage:~# ls /dev/i3c-0-*
/dev/i3c-0-4cc51180000
root@evb-npcm845-stage:~# i3ctransfer -d /dev/i3c-0-4cc51180000 -w "0x00,0x00" -r 2
Success on message 0
  received data:
    0x51
    0x18
```

**PASS:** both masters registered; the target gets a dynamic address and a `/dev/i3c-*` node; the device-type read
returns `0x51 0x18`.

**Debug:**
- Probe ends with `failed with error -110` → the controller timed out; `/sys/bus/i3c/devices/` stays empty.
- No target after dynamic address assignment → wrong static address or PID in the DTS, or no pull-up for the
  open-drain phase.
- Transfer timeouts → lower `i3c-scl-hz`. See errata *NPCM8mnx 1.19* (target-mode IBI is only sent when the bus is
  active).

#### I3C: detailed tests

Tests use [i3ctransfer](https://github.com/vitor-soares-snps/i3c-tools) (`i3c-tools`, in the image).

#### I3C Linux test: SPD5118 device

1. **Wiring** (Renesas SPD5118 module on I3C0):

   | EVB | Device |
   |---|---|
   | J_I3C.1 | SCL |
   | J_I3C.2 | SDA |
   | J3.1 (VCC_3.3V) | 3V3 |
   | GND | GND |

2. **DTS.** The SPD hub's static address depends on the DIMM's HSA pin:
   ```dts
   &i3c0 {
           status = "okay";
           i2c-scl-hz = <400000>;
           i3c-scl-hz = <4000000>;
           jedec,jesd403;
           spd@0x57 {
                   reg = <0x57 0x4CC 0x51180000>;
           };
   };
   ```
3. **Kernel config:** as in [Setup](#setup-i3c).
4. **Test:**
   ```bash
   ls /dev/i3c-0-*                                            # /dev/i3c-0-4cc51180000
   i3ctransfer -d /dev/i3c-0-4cc51180000 -w "0x00,0x00" -r 2  # received data: 0x51 0x18
   ```

#### I3C Linux test: I3C hub

1. **Wiring:** a Renesas I3C hub on I3C0 (J_I3C.1 = SCL, J_I3C.2 = SDA, GND), with an SPD5118 on the hub's target
   port 1.
2. **DTS.** The static addresses depend on the design. This example sets the hub's target-port I/O to 1.0 V and gives
   the hub dynamic address 0x10:
   ```dts
   &i3c0 {
           status = "okay";
           i2c-scl-hz = <400000>;
           i3c-scl-hz = <4000000>;
           jedec,jesd403;
           hub@0x70 {
                   reg = <0x70 0x3c0 0x00700000>;
                   assigned-address = <0x10>;
                   cp0-ldo = "1.0V";
                   cp1-ldo = "1.0V";
                   tp0145-ldo = "1.0V";
                   tp2367-ldo = "1.0V";
                   tp0145-pullup = "500R";
                   tp2367-pullup = "500R";
                   target-port@1 {
                           mode = "i3c";
                           pullup = "enabled";
                   };
           };
           spd@0x57 {
                   reg = <0x57 0x4CC 0x51180000>;
           };
   };
   ```
3. **Kernel config:** `CONFIG_I3C_HUB=y`: add `SRC_URI:append = " file://i3c_hub.cfg"` to the
   kernel bbappend.
4. **Test:** the same `i3ctransfer` read as above returns `0x51 0x18`.

### 1.5 UART / Serial

The NPCM845 has seven UARTs (`serial0`–`serial6`). On the EVB, `ttyS0` is the BMC console, and `ttyS1`, `ttyS4`
and `ttyS5` carry host consoles through obmc-console.

| Function | DTS node | Kernel config | Test |
|---|---|---|---|
| UART | `&serial0`…`&serial6` (`nuvoton,npcm845-uart`) → `ttyS0`… | `CONFIG_SERIAL_8250`, `CONFIG_SERIAL_OF_PLATFORM` | [Quick check](#quick-check-uart) |
| Host console (obmc-console) | a UART node, plus a `server.ttySN.conf` | same | [UART tests](#uart-detailed-tests) |
| Host serial port routing (SP1/SP2 ↔ SI1/SI2), SPMOD | U-Boot `mw.l`, or `mmio-mux` under `&gcr` | `CONFIG_MULTIPLEXER`, `CONFIG_MUX_MMIO` | [Host Serial Port](#host-serial-port-detailed-tests) |

- **Linux drivers:**
  - UART: `drivers/tty/serial/8250/8250_of.c` + 8250 core
  - Host console (obmc-console): same driver
  - Host serial port routing (SP1/SP2 ↔ SI1/SI2), SPMOD: `drivers/mux/mmio.c`
- **U-Boot:** `drivers/serial/serial_npcm.c`.
- **Console baud rate:** 115200 by default; see [Baudrate Configuration](#baudrate-configuration) to change it.

#### Setup: UART

1. **DTS.** Enable the UARTs you use. The pins come from the SoC dtsi (for example `bu4_pins` for `serial4`,
   `bu6_pins` for `serial6`):
   ```dts
   &serial4 {
           status = "okay";
   };
   ```
   `ttySN` numbers follow the `serialN` aliases in the DTS. The layer adds `serial1`–`serial5` with
   `linux-nuvoton/0009-arm64-dts-npcm845-evb-enable-more-serial-interfaces.patch`.
2. **Kernel config:** `CONFIG_SERIAL_8250_NR_UARTS` and `CONFIG_SERIAL_8250_RUNTIME_UARTS` must cover every UART you
   enable:
   ```conf
   CONFIG_SERIAL_8250=y
   CONFIG_SERIAL_8250_CONSOLE=y
   CONFIG_SERIAL_OF_PLATFORM=y
   CONFIG_SERIAL_8250_NR_UARTS=7
   CONFIG_SERIAL_8250_RUNTIME_UARTS=7
   ```
3. **Host console:** add `recipes-phosphor/console/obmc-console/server.ttySN.conf` with the baud rate (the EVB uses
   115200 for `ttyS1` and 134400 for `ttyS4` and `ttyS5`).
4. **U-Boot config:** `CONFIG_DM_SERIAL=y`, `CONFIG_NPCM_SERIAL=y`.

<details><summary>Example: EVB DTS (<code>nuvoton-npcm845-evb.dts</code>)</summary>

```dts
&serial0 {
    status = "okay";
};

&serial4 {
    status = "okay";
};

/* &serial1, &serial2, &serial3, &serial5 are the same */
```
</details>

#### Quick check: UART

**HW setup:** the BMC console on J_USB_TO_UART (FTDI, second port, 115200), or on J_SI2_BU0 with SW1 strap 7 on
(see [UART](#uart-detailed-tests)). For the loopback, wire TX to RX on a spare UART.

```bash
# 1. Console settings the kernel booted with
cat /proc/cmdline | tr ' ' '\n' | grep -E 'console|earlycon'

# 2. UARTs registered (one line per port 0..5; serial6 needs CONFIG_SERIAL_8250_NR_UARTS=7)
cat /proc/tty/driver/serial

# 3. Host console servers (obmc-console)
systemctl list-units 'obmc-console@*' --no-pager

# 4. Loopback on a spare UART, e.g. ttyS2
stty -F /dev/ttyS2 115200 raw -echo
cat /dev/ttyS2 & sleep 1
echo "hello-uart" > /dev/ttyS2               # the background cat prints it back
kill %1
```

Reference output:
```text
root@evb-npcm845-stage:~# cat /proc/cmdline
earlycon=uart8250,mmio32,0xf0000000 root=/dev/ram console=ttyS0,115200n8 ramdisk_size=48000
root@evb-npcm845-stage:~# cat /proc/tty/driver/serial
serinfo:1.0 driver revision:
0: uart:Nuvoton 16550 mmio:0xF0000000 irq:24 tx:23601 rx:1189 RTS|CTS|DTR|DSR|CD
1: uart:Nuvoton 16550 mmio:0xF0001000 irq:25 tx:0 rx:0 RTS|CTS|DTR|DSR|CD
...
5: uart:Nuvoton 16550 mmio:0xF0005000 irq:29 tx:0 rx:0 RTS|CTS|DTR|DSR|CD
root@evb-npcm845-stage:~# systemctl list-units 'obmc-console@*' --no-pager
  UNIT                       LOAD   ACTIVE SUB     DESCRIPTION
  obmc-console@ttyS1.service loaded active running ttyS1 Console Server
  obmc-console@ttyS4.service loaded active running ttyS4 Console Server
  obmc-console@ttyS5.service loaded active running ttyS5 Console Server
```

**PASS:** login console on `ttyS0`; ports 0–5 listed; the looped UART echoes what you send.

**Debug:**
- Garbage on a host console → baud mismatch (`ttyS4`/`ttyS5` run at 134400).
- Only `ttyS0` works → check the UART switch mode and strap 5 (see [Host Serial
  Port](#host-serial-port-detailed-tests)).
- Enabling `serial6` also needs `CONFIG_SERIAL_8250_NR_UARTS=7`.

#### UART: detailed tests

The BMC console can come out on two connectors, selected by DIP switches:

| Connector | Setup | Terminal |
|---|---|---|
| J_USB_TO_UART (FTDI, Mini-USB) | Default | The FTDI shows 4 serial ports: use the **second**, 115200 |
| J_SI2_BU0 header (external USB-serial cable) | SW1 strap 7 **on** (isolates the onboard FTDI) | 115200 |

SW_STRAP1_8 strap 5 **on** connects the BMC debug port to the SI2 interface.

#### Host Serial Port: detailed tests

Before you start, check that eSPI/LPC between the EVB and the host is connected, and ask the BIOS team whether the
host serial output is on SP1, SP2 or both.

The host serial routing is set by **SPMOD**, bits 2:0 of the GCR `SPSWC` register (0xf0800038). Set
strap 5 first, then write SPMOD from U-Boot.

| Test | SW_STRAP1_8 strap 5 | BMC console | SPMOD | `SPSWC` value | Host SP1 output |
|---|---|---|---|---|---|
| Host SP1 to SI2 | **off** | BSPTXD/BSPRXD | 0 (UART mode 1) | `0x00000020` | SI2_TXD/SI2_RXD |
| Host SP1 to SI1 | **on** | SI2_TXD/SI2_RXD | 6 (UART mode 7) | `0x00000026` | SI1_TXD/SI1_RXD |

#### Host Serial Port U-Boot test: host SP1 to SI2

1. Turn **off** only strap 5 of SW_STRAP1_8, then press PORST_N. The BMC log now comes out on BSPTXD/BSPRXD.
2. Set SPMOD = 0 (UART mode 1):
   ```text
   mw.l 0xf0800038 0x00000020
   ```
3. Power on the host. Its serial output appears on SI2_TXD/SI2_RXD.

#### Host Serial Port U-Boot test: host SP1 to SI1

1. Turn **on** only strap 5 of SW_STRAP1_8, then press PORST_N. The BMC log now comes out on SI2_TXD/SI2_RXD.
2. Set SPMOD = 6 (UART mode 7):
   ```text
   mw.l 0xf0800038 0x00000026
   ```
3. Power on the host. Its serial output appears on SI1_TXD/SI1_RXD.

Check the setting with `md.l 0xf0800038 1`: bits 2:0 are SPMOD.

#### Linux: set SPMOD with mmio-mux

To set SPMOD at every Linux boot instead of by hand in U-Boot, add an `mmio-mux` controller under `&gcr`. The
`mmio-mux` driver (`drivers/mux/mmio.c`) gets the regmap from its parent `gcr` (a `syscon`). At probe it writes
`idle-states` into the `mux-reg-masks` field.

1. **DTS** (board DTS):
   ```dts
   &gcr {
           serial_port_mux: uart-mux-controller {
                   compatible = "mmio-mux";
                   #mux-control-cells = <1>;
                   mux-reg-masks = <0x38 0x07>;    /* SPSWC (GCR + 0x38), SPMOD = bits 2:0 */
                   idle-states = <6>;              /* SPMOD 6 = UART mode 7 (host SP1 to SI1) */
           };
   };
   ```
   - `mux-reg-masks = <offset mask>`: the offset is from the `gcr` base (0xf0800000), so 0x38 is `SPSWC`.
   - `idle-states`: the SPMOD value, 0–7. For example `<0>` is UART mode 1 (host SP1 to SI2) and `<6>` is UART
     mode 7 (host SP1 to SI1). The driver writes only the masked bits, so the other `SPSWC` bits keep their value.
   - Set strap 5 to match the mode, as in the table above.
   - The kernel value overrides whatever U-Boot wrote, from the moment the mux driver probes.
   - The `mmio-mux` node must be a child of a `syscon` node such as `&gcr`.
   - The same method sets other GCR fields at boot; one `&gcr` child per field, for example:

     | Field | `mux-reg-masks` | `idle-states` | Used for |
     |---|---|---|---|
     | `SPSWC` SPMOD | `<0x38 0x07>` | SPMOD value 0–7 | Host serial routing (this section) |
     | `INTCR3` bits 15:14 | `<0x9c 0xc000>` | `<3>` | Connect `udc8` to USB PHY3 ([1.13](#113-usb-device-udc)) |
2. **Kernel config:**
   ```conf
   CONFIG_MULTIPLEXER=y
   CONFIG_MUX_MMIO=y
   ```
   `CONFIG_MULTIPLEXER` has no prompt. Set it in the machine `.cfg` (as in
   `meta-nuvoton-obmc/meta-evb-npcm845/recipes-kernel/linux/linux-nuvoton/evb-npcm845-stage.cfg`), or let another
   driver select it.
3. **Check** after boot:
   ```bash
   devmem 0xf0800038 32
   dmesg | grep -i mux
   ```
   Bits 2:0 of `devmem 0xf0800038 32` are the `idle-states` value (`0x00000026` for `<6>`). `dmesg` shows no
   `mmio-mux` errors; `failed to get regmap` means the node is not under `&gcr`.

The mux framework has no sysfs interface, so Linux user space cannot change the mode through `mmio-mux`. To try
another mode at run time, write the register directly (for example `devmem 0xf0800038 32 0x00000020` for SPMOD 0).
To make the change permanent, change `idle-states` and rebuild the DTB.

#### Baudrate Configuration

The BMC console runs at **115200** by default. Supported rates: 9600, 14400, 19200, 38400, 57600, 115200, 230400,
380400, 460800, 921600. The rate is set in the bootblock (IGPS), and U-Boot is told to keep it.

1. **IGPS:** set `BAUD_RATE` in
   `meta-nuvoton-obmc/meta-evb-npcm845/recipes-bsp/images/npcm8xx-bootloader/settings.json`, for example 57600 (keep
   the existing fields):
   ```json
   {
       "BootBlockAndHeader.xml": {
           "BAUD_RATE": "57600"
       },
       "BootBlockAndHeader_no_tip.xml": {
           "BAUD_RATE": "57600"
       }
   }
   ```
2. **U-Boot:** add this line to
   `meta-nuvoton-obmc/meta-evb-npcm845/recipes-bsp/u-boot/u-boot-nuvoton/evb-npcm845.cfg`, so U-Boot skips its own
   UART setup and keeps the bootblock's rate:
   ```conf
   CONFIG_SYS_SKIP_UART_INIT=y
   ```
3. **Rebuild and flash:**
   ```bash
   bitbake u-boot-nuvoton -c cleansstate
   bitbake obmc-phosphor-image
   ```
   Program the image with IGPS (EVB only) or U-Boot TFTP (see [Flash Programming](README.md#flash-programming)): the
   bootloader must be reflashed.
4. **Check:** set your terminal to the new rate, power-cycle the BMC, and check that the console text is readable.
   Garbled text means the BMC and the terminal use different rates.

Keep another way into the BMC (for example the network) in case the console is misconfigured. 115200 is the safest
choice for production systems.

### 1.6 SPI — FIU flash

The FIU (Flash Interface Unit) controllers drive SPI NOR flashes: FIU0 (boot flash, CS0–CS3), FIU1, FIU3 and FIUX.
On the EVB, FIU0 CS0 and CS2, FIU1 CS0 and FIU3 CS0 have flashes, and FIUX (SPIX) connects to the CPLD.

| Function | DTS node | Kernel config | Test |
|---|---|---|---|
| FIU controller | `&fiu0`, `&fiu1`, `&fiu3`, `&fiux` (`nuvoton,npcm845-fiu`) | `CONFIG_SPI_NPCM_FIU` | [Quick check](#quick-check-fiu) |
| SPI NOR flash | `jedec,spi-nor` child | `CONFIG_MTD_SPI_NOR` | [FIU tests](#fiu-linux-test-fiu3) |
| Partitions | `fixed-partitions` inside the flash node | `CONFIG_MTD_OF_PARTS`, `CONFIG_MTD_BLOCK` | [Quick check](#quick-check-fiu) |
| SPIX (CPLD) | `&fiux` with `nuvoton,spix-mode` (U-Boot DTS); Linux: a `nuvoton,npcm-fiux` node | `CONFIG_MTD_NPCM_FIUX` | [SPIX](#spix-detailed-tests) (U-Boot) |
| Flash through the TIP | `fiu_tip` (`nuvoton,npcm845-fiu-tip`) | `CONFIG_MTD_NPCM_TIP_FIU` | — |
| Flash monitor (FLM) | — | — | [FLM](#flm-detailed-tests) |

- **Linux drivers:**
  - FIU controller: `drivers/spi/spi-npcm-fiu.c`
  - SPI NOR flash: `drivers/mtd/spi-nor/core.c`
  - Partitions: `drivers/mtd/parsers/ofpart_core.c`
  - SPIX (CPLD): `drivers/mtd/devices/npcm_fiux.c` (CPLD/RAM as an MTD device)
  - Flash through the TIP: `drivers/soc/nuvoton/npcm_fiu_tip.c`
  - Flash monitor (FLM): — (U-Boot test)
- **U-Boot:** `drivers/spi/npcm_fiu_spi.c` (command `sf`).
- **Clock:** the bootblock sets the FIU clocks from the image header. `spi-max-frequency` in the DTS does not change
  them; see [FIU flash clock](#fiu-flash-clock).

> [!CAUTION]
> **Never write the boot flash partitions** (`mtd0`–`mtd5` on the EVB) while the BMC runs from them.

#### Setup: FIU

1. **DTS.** Enable the controller and describe the flash and its partitions. The OpenBMC image expects the
   `u-boot`, `u-boot-env`, `kernel`, `rofs` and `rwfs` partitions on the boot flash; a second flash only needs one
   partition:
   ```dts
   &fiu3 {
           pinctrl-0 = <&spi3_pins>, <&spi3quad_pins>;   /* quad I/O pins */
           status = "okay";
           spi-nor@0 {
                   compatible = "jedec,spi-nor";
                   #address-cells = <1>;
                   #size-cells = <1>;
                   reg = <0>;                         /* chip select */
                   spi-rx-bus-width = <1>;
                   spi-max-frequency = <5000000>;
                   partitions {
                           compatible = "fixed-partitions";
                           #address-cells = <1>;
                           #size-cells = <1>;
                           system1@0 {
                                   label = "spi3-system1";
                                   reg = <0x0 0x0>;   /* size 0 = whole flash */
                           };
                   };
           };
   };
   ```
   The boot flash layout for the EVB comes from
   `linux-nuvoton/0002-dts-nuvoton-evb-npcm845-support-openbmc-partition.patch` and
   `0003-dts-update-flash-layout-for-TIP-2M.patch`; copy them for your board.

2. **Kernel config:**
   ```conf
   CONFIG_SPI=y
   CONFIG_SPI_NPCM_FIU=y
   CONFIG_MTD=y
   CONFIG_MTD_SPI_NOR=y
   CONFIG_MTD_OF_PARTS=y
   CONFIG_MTD_BLOCK=y
   ```
3. **U-Boot config:** `CONFIG_NPCM_FIU_SPI=y`, `CONFIG_DM_SPI_FLASH=y`, the flash vendor
   (`CONFIG_SPI_FLASH_WINBOND=y`, `CONFIG_SPI_FLASH_MACRONIX=y`, …) and `CONFIG_CMD_SF=y`.
4. **Flash clock:** set it in the bootblock header, as below.

#### FIU flash clock

U-Boot and Linux do not set the FIU clock speed:

- U-Boot: `npcm_fiu_spi_set_speed()` in `drivers/spi/npcm_fiu_spi.c` does nothing.
- Linux: the `spi0`, `spi1` and `spix` clock dividers are read-only in `drivers/clk/clk-npcm8xx.c`, so
  `spi-max-frequency` has no effect on FIU0, FIU1 and FIUX.

The clock is set by the **bootblock**, on every reset, from three fields in the bootblock header:

| Header field (offset) | FIU | Divider register | Valid values |
|---|---|---|---|
| `FIU0_CLK_DIVIDER` (`0x14F`) | FIU0 (boot flash) | `CLKDIV3.SPI0CKDIV` | 1–32 |
| `FIU1_CLK_DIVIDER` (`0x150`) | FIU1 | `CLKDIV3.SPI1CKDIV` | 1–256 |
| `FIU3_CLK_DIVIDER` (`0x151`) | FIU3 | `CLKDIV1.AHB3CKDIV` | 1–32 |

FIU clock = CLK4 / divider. With the default 1 GHz CPU clock, CLK4 is 250 MHz. `0` or `0xFF` (the default) selects
50 MHz.

| Divider | FIU clock |
|---|---|
| 4 | 62.5 MHz |
| 5 | 50 MHz (default) |
| 8 | 31.25 MHz |
| 10 | 25 MHz |
| 20 | 12.5 MHz |

Do not exceed the flash's maximum clock for the read command it uses (see the flash datasheet). FIUX has no header
field; it keeps its reset value.

1. **Set the dividers** in `meta-nuvoton-obmc/meta-evb-npcm845/recipes-bsp/images/npcm8xx-bootloader/settings.json`.
   Add them to every header your build uses (`BootBlockAndHeader.xml` for a TIP image, `BootBlockAndHeader_no_tip.xml`
   for a no-TIP image), and keep the existing fields:
   ```json
   {
       "BootBlockAndHeader.xml":
       {
           "MC_CONFIG": "0x04",
           "NoECC_Region_0_End": "0x1000000",
           "FIU0_CLK_DIVIDER": "10",
           "FIU1_CLK_DIVIDER": "10",
           "FIU3_CLK_DIVIDER": "10"
       },
       "BootBlockAndHeader_no_tip.xml":
       {
           "FIU0_CLK_DIVIDER": "10",
           "FIU1_CLK_DIVIDER": "10",
           "FIU3_CLK_DIVIDER": "10"
       }
   }
   ```
   The field definitions are in
   [BootBlockAndHeader_A1_EB.xml](https://github.com/Nuvoton-Israel/igps-npcm8xx/blob/main/py_scripts/ImageGeneration/references/BootBlockAndHeader_A1_EB.xml).
2. **Rebuild and program** the full flash image (the header is part of it):
   ```bash
   bitbake -c cleansstate npcm8xx-bootloader
   bitbake obmc-phosphor-image
   ```
3. **Check the boot log** on the serial console at power-on. The bootblock prints one line per
   divider. The third line is FIU3, although it says `FIU2`:
   ```text
   Set FIU0 divider to 10 (25.0 MHz)
   Set FIU1 divider to 10 (25.0 MHz)
   Set FIU2 divider to 10 (25.0 MHz)
   ```
   In Linux, read the rate back with `cat /sys/kernel/debug/clk/spi0/clk_rate` (also `spi1` and `spi3`).

<details><summary>Example: EVB DTS (<code>nuvoton-npcm845-evb.dts</code>)</summary>

```dts
&fiu0 {
    status = "okay";
    spi-nor@0 {
        compatible = "jedec,spi-nor";
        #address-cells = <1>;
        #size-cells = <1>;
        spi-rx-bus-width = <1>;
        reg = <0>;
        spi-max-frequency = <5000000>;
        partitions@80000000 {
            compatible = "fixed-partitions";
            #address-cells = <1>;
            #size-cells = <1>;
            bmc@0 {
                label = "bmc";
                reg = <0x00000000 0x04000000>;
                };
            u-boot@0 {
                label = "u-boot";
                reg = <0x00000000 0x007C0000>;
                };
            u-boot-env@7c0000 {
                label = "u-boot-env";
                reg = <0x007C0000 0x00040000>;
                };
            kernel@800000 {
                label = "kernel";
                reg = <0x00800000 0x00800000>;
                };
            rofs@1000000 {
                label = "rofs";
                reg = <0x01000000 0x02C00000>;
                };
            rwfs@3c00000 {
                label = "rwfs";
                reg = <0x03C00000 0x00400000>;
                };
        };
    };
};

&fiu3 {
    pinctrl-0 = <&spi3_pins>, <&spi3quad_pins>;
    status = "okay";
    spi-nor@0 {
        compatible = "jedec,spi-nor";
        #address-cells = <1>;
        #size-cells = <1>;
        spi-rx-bus-width = <1>;
        reg = <0>;
        spi-max-frequency = <5000000>;
        partitions@A0000000 {
            compatible = "fixed-partitions";
            #address-cells = <1>;
            #size-cells = <1>;
            system1@0 {
                label = "spi3-system1";
                reg = <0x0 0x0>;
            };
        };
    };
};
```
</details>

#### Quick check: FIU

**HW setup:** none; the test writes the spare FIU3 flash `spi3-system1`.

```bash
# 1. Flash chips detected and partitions created
dmesg | grep -E 'spi-nor|partitions found|Creating .* MTD'
cat /proc/mtd

# 2. Find the spare flash by name
M=$(grep '"spi3-system1"' /proc/mtd | cut -d: -f1); echo $M

# 3. Erase / write / verify 64 KB, then compare
dd if=/dev/urandom of=/tmp/t.bin bs=4k count=16
flashcp -v /tmp/t.bin /dev/$M
dd if=/dev/$M bs=4k count=16 2>/dev/null | cmp - /tmp/t.bin && echo PASS
```

Reference output:
```text
spi-nor spi3.0: w25q256 (32768 kbytes)
1 fixed-partitions partitions found on MTD device spi3.0
Creating 1 MTD partitions on "spi3.0":
0x000000000000-0x000002000000 : "spi3-system1"
root@evb-npcm845-stage:~# cat /proc/mtd
dev:    size   erasesize  name
mtd0: 04000000 00001000 "bmc"
mtd1: 007c0000 00001000 "u-boot"
mtd2: 00040000 00001000 "u-boot-env"
mtd3: 00800000 00001000 "kernel"
mtd4: 02c00000 00001000 "rofs"
mtd5: 00400000 00001000 "rwfs"
mtd6: 00400000 00001000 "spi1-system1"
mtd7: 02000000 00001000 "spi3-system1"
```

**PASS:** each flash's JEDEC ID is recognised in `dmesg`; `flashcp -v` reports erase, write and verify at 100%;
`cmp` prints `PASS`.

**Debug:**
- `unrecognized JEDEC id bytes: 00 00 00 00 00 00` → wrong chip select or bus width, or no flash fitted or powered.
- Verify failures → lower `spi-max-frequency`, or set a fast slew rate on the SPI1/SPI3 pins (datasheet note).

#### FIU Linux test: FIU3

1. **Probe.** With FIU3 set up as in [Setup](#setup-fiu), `/proc/mtd` shows it as `mtd7`
   (`spi3-system1`), see the quick check above.
2. **Erase, write and verify** the whole 32 MB flash:
   ```bash
   dd if=/dev/urandom of=/tmp/t.bin bs=1M count=32
   flashcp -v /tmp/t.bin /dev/mtd7
   ```
   Expected output:
   ```text
   Erasing block: 8192/8192 (100%)
   Writing kb: 32768/32768 (100%)
   Verifying kb: 32768/32768 (100%)
   ```

#### FIU U-Boot test: FIU3

| Step | Command | Expected output |
|---|---|---|
| 1. Probe | `sf probe 3:0` | `SF: Detected w25q256 with page size 256 Bytes, erase size 4 KiB, total 32 MiB` |
| 2. Erase | `sf erase 0 0x1000` | `SF: 4096 bytes @ 0x0 Erased: OK` |
| 3. Write | `sf write 0x8000 0 0x1000` | `SF: 4096 bytes @ 0x0 Written: OK` |
| 4. Read | `md 0xa0000000` | The data written in step 3 |

SPI3 CS0 is memory-mapped at `0xA0000000`–`0xA7FFFFFF`, so `md` reads the flash directly (`sf read` also works).
Expected output of step 4 (start of the data):
```text
a0000000: 1400000a d503201f 00008000 00000000    ..... ..........
a0000010: 00092548 00000000 00092548 00000000    H%......H%......
a0000020: 000986d8 00000000 14000042 10003ea0    ........B....>..
...
```

#### SPIX: detailed tests

SPIX connects to the CPLD. The test reads the CPLD's SRAM and drives LED_CPLD_5, LED_CPLD_6 and LED_CPLD_8.

#### SPIX U-Boot test

1. **Program the CPLD** (see [JTAG Master](#jtag-master-linux-test-program-the-onboard-cpld)).
2. **Configure SPIX:**
   ```text
   mw.l 0xF080026C 0x19a08002
   mw.l 0xF0800274 0x00000000
   md.l 0xF0801008 1
   mw.l 0xF0801058 0x000c9bc8
   mw.l 0xFB001000 0x00002300
   mw.l 0xFB001004 0x03000002
   ```
   `md.l 0xF0801008 1` prints `f0801008: 04139add`.
3. **Read the CPLD SRAM:**
   ```text
   md.b 0xF8000200 80
   ```
   Expected output (ends with the string `NPCM8mnx Arbel EVB`):
   ```text
   f8000200: f0 f0 f0 f0 f0 f0 f0 f0 f0 f0 f0 f0 f0 f0 f0 f0    ................
   f8000210: a5 a5 a5 a5 a5 a5 a5 a5 a5 a5 a5 a5 a5 a5 a5 a5    ................
   f8000220: 0f 0f 0f 0f 0f 0f 0f 0f 0f 0f 0f 0f 0f 0f 0f 0f    ................
   f8000230: 5a 5a 5a 5a 5a 5a 5a 5a 5a 5a 5a 5a 5a 5a 5a 5a    ZZZZZZZZZZZZZZZZ
   f8000240: 4e 50 43 4d 38 6d 6e 78 20 41 72 62 65 6c 20 45    NPCM8mnx Arbel E
   f8000250: 56 42 00 00 00 00 00 00 00 00 00 00 00 00 00 00    VB..............
   ...
   ```
4. **Drive the CPLD LEDs:**

   | LED | On | Off |
   |---|---|---|
   | Red | `mw.b 0xF8000000 0x01` | `mw.b 0xF8000000 0x00` |
   | Yellow | `mw.b 0xF8000001 0x00` | `mw.b 0xF8000001 0x01` |
   | Blue | `mw.b 0xF8000001 0x0` | `mw.b 0xF8000001 0x2` |

#### FLM: detailed tests

The SoC has four SPI flash monitors (FLM). An FLM sits in parallel with a flash interface (only the chip select is
in series) and can block flash commands and addresses that are not on its allow list. On the EVB, SPI3 CS0 goes
through FM1 to XU_SPI3.

#### FLM U-Boot test

Turn **on** SW1.6 to enable FLM. In each test, `md a0000000` returns wrong data while FLM1 blocks the read, and the
real flash data once the read is allowed.

**Test 1: allow by command only (FLM_CMB)**

| Command | Effect | `md` result |
|---|---|---|
| `mw f0800274 20000` | Pin mux for FLM1 (MFSEL6 bit 17) | |
| `mw f0211014 4000a901` | Enable FLM1 | |
| `md a0000000` | | Wrong data (blocked) |
| `mw f0211014 a901` | Disable FLM1 | |
| `mw F0211280 B` | FLM_CMB0: allow the Fast Read command | |
| `mw f0211064 1` | Enable CMB0 | |
| `mw f0211014 4000a901` | Enable FLM1 | |
| `md a0000000` | | Correct data |
| `mw f0211064 0` | Disable CMB0 | |
| `mw f0211014 4000a903` | Apply the change | |
| `md a0000000` | | Wrong data (blocked) |

**Test 2: allow by command and address (FLM_CMD)**

| Command | Effect | `md` result |
|---|---|---|
| `mw f0800274 20000` | Pin mux for FLM1 (MFSEL6 bit 17) | |
| `mw f0211014 4000a901` | Enable FLM1 | |
| `md a0000000` | | Wrong data (blocked) |
| `mw f0211014 a901` | Disable FLM1 | |
| `mw F0211080 0114000B` | FLM_CMD0 | |
| `mw f0211060 1` | Enable CMD0 | |
| `mw f0211014 4000a901` | Enable FLM1 | |
| `md a0000000` | | Correct data |
| `md a0001000` | | Wrong data (outside CMD0's range) |
| `mw f0211014 a901` | Disable FLM1 | |
| `mw F0211084 0214000B` | FLM_CMD1 | |
| `mw f0211024 10001` | CMD1 range: `0x1000`–`0x1fff` | |
| `mw f0211060 3` | Enable CMD0 and CMD1 | |
| `mw f0211014 4000a901` | Enable FLM1 | |
| `md a0000000` | | Correct data |
| `md a0001000` | | Correct data |

### 1.7 SPI — PSPI (and bit-banged SPI)

PSPI is a general-purpose SPI master (on the J4 header of the EVB). Any four free GPIOs can also form a bit-banged
SPI bus; the EVB uses GPIO12–15 for an AT25 EEPROM.

| Function | DTS node | Kernel config | Test |
|---|---|---|---|
| PSPI controller | `&pspi` (`nuvoton,npcm845-pspi`, pins GPIO17–19, CS from `cs-gpios`) | `CONFIG_SPI_NPCM_PSPI` | [Quick check](#quick-check-pspi) |
| SPI NOR on PSPI | `jedec,spi-nor` child | `CONFIG_MTD_SPI_NOR` | [PSPI tests](#pspi-linux-test) |
| Bit-banged SPI | `spi-gpio` node | `CONFIG_SPI_GPIO` | [Quick check](#quick-check-pspi) |
| AT25 EEPROM | `atmel,at25` child | `CONFIG_EEPROM_AT25` | [Quick check](#quick-check-pspi) |
| `spidev` (raw access) | `spidev` child (a vendor compatible such as `rohm,dh2228fv`) | `CONFIG_SPI_SPIDEV` | — |

- **Linux drivers:**
  - PSPI controller: `drivers/spi/spi-npcm-pspi.c`
  - SPI NOR on PSPI: `drivers/mtd/spi-nor/core.c`
  - Bit-banged SPI: `drivers/spi/spi-gpio.c`
  - AT25 EEPROM: `drivers/misc/eeprom/at25.c`
  - `spidev` (raw access): `drivers/spi/spidev.c`
- **U-Boot:** `drivers/spi/npcm_pspi.c`. No bit-banged SPI in U-Boot.
- **CS on GPIO20** is also SMB15 SDA: disable `&i2c15` when PSPI uses that pin.

#### Setup: PSPI

1. **DTS.** Enable PSPI, choose a chip-select GPIO, and add the device:
   ```dts
   &pspi {
           cs-gpios = <&gpio0 20 GPIO_ACTIVE_LOW>;
           status = "okay";
           flash@0 {
                   compatible = "jedec,spi-nor";
                   reg = <0>;
                   spi-max-frequency = <1000000>;
           };
   };

   /* Bit-banged SPI with an AT25 EEPROM */
   / {
           spi_gpio: spi-gpio {
                   compatible = "spi-gpio";
                   #address-cells = <1>;
                   #size-cells = <0>;
                   sck-gpios = <&gpio0 12 GPIO_ACTIVE_HIGH>;
                   mosi-gpios = <&gpio0 13 GPIO_ACTIVE_HIGH>;
                   miso-gpios = <&gpio0 14 GPIO_ACTIVE_HIGH>;
                   cs-gpios = <&gpio0 15 GPIO_ACTIVE_LOW>;
                   num-chipselects = <1>;
                   eeprom@0 {
                           compatible = "atmel,at25";
                           reg = <0>;
                           spi-max-frequency = <5000000>;
                           size = <0x10000>;
                           pagesize = <128>;
                           address-width = <16>;
                   };
           };
   };
   ```
   For reliable signals at higher clocks, set a high slew rate on GPIO17–19 as
   the layer's `0011-dts-arm64-npcm845-evb-Set-high-slew-rate-for-PSPI-pi.patch` does.
2. **Kernel config:**
   ```conf
   CONFIG_SPI_NPCM_PSPI=y
   CONFIG_MTD_SPI_NOR=y
   CONFIG_SPI_GPIO=y
   CONFIG_EEPROM_AT25=y
   ```
   With `CONFIG_SPI_GPIO=m` (the EVB setting), run `modprobe spi-gpio` before the test.
3. **U-Boot config:** `CONFIG_NPCM_PSPI=y`, `CONFIG_CMD_SPI=y`.

<details><summary>Example: EVB DTS (<code>nuvoton-npcm845-evb.dts</code>)</summary>

```dts
&pspi {
    cs-gpios = <&gpio0 20 GPIO_ACTIVE_LOW>;
    status = "okay";
    Flash@0 {
        compatible = "jedec,spi-nor";
        reg = <0x0>;
        #address-cells = <1>;
        #size-cells = <1>;
        spi-max-frequency = <1000000>;
        partition@0 {
            label = "spi1_spare0";
            reg = <0x0 0x0>;
        };
    };
};

spi_gpio: spi-gpio {
    compatible = "spi-gpio";
    #address-cells = <1>;
    #size-cells = <0>;
    sck-gpios = <&gpio0 12 GPIO_ACTIVE_HIGH>;
    mosi-gpios = <&gpio0 13 GPIO_ACTIVE_HIGH>;
    miso-gpios = <&gpio0 14 GPIO_ACTIVE_HIGH>;
    num-chipselects = <1>;
    cs-gpios = <&gpio0 15 GPIO_ACTIVE_LOW>;

    eeprom@0 {
        compatible = "atmel,at25";
        spi-max-frequency = <5000000>;
        size = <0x10000>;
        pagesize = <128>;
        reg = <0>;
        address-width = <16>;
    };
};
```
</details>

#### Quick check: PSPI

**HW setup:** an external SPI NOR on J4:

| J4 pin | Signal |
|---|---|
| 29 | SPI CK |
| 31 | SPI MOSI |
| 33 | SPI MISO |
| GPIO20 | CS |
| 1 | VCC 3.3 V |
| 2 | GND |

```bash
# 1. Flash on PSPI found?
dmesg | grep -i 'spi-nor'
M=$(grep '"spi1_spare0"' /proc/mtd | cut -d: -f1); echo $M

# 2. Erase / write / verify
dd if=/dev/urandom of=/tmp/p.bin bs=4k count=4
flashcp -v /tmp/p.bin /dev/$M
dd if=/dev/$M bs=4k count=4 2>/dev/null | cmp - /tmp/p.bin && echo PASS

# 3. Bit-banged SPI (GPIO12-15) with the AT25 EEPROM
modprobe spi-gpio
ls /sys/bus/spi/devices/                     # spi1.0 = AT25 (alias spi1 = /spi-gpio)
```

Reference output (the MTD number and size depend on the flash you attach):
```text
root@evb-npcm845-stage:~# cat /proc/mtd
dev:    size   erasesize  name
mtd8: 08000000 00001000 "spi1_spare0"
```

**PASS:** `spi1_spare0` is listed and `flashcp -v` verifies; `cmp` prints `PASS`; the AT25 device appears after
`modprobe spi-gpio`.

**Debug:**
- No MTD device → CS not on GPIO20, or `&i2c15` still owns the pin.
- Corrupted data → check that the PSPI slew-rate patch is applied, and lower `spi-max-frequency`.

#### PSPI Linux test

Do the [Setup](#setup-pspi) first.

1. **Test** with the MTD device from `/proc/mtd` (`flashcp -v` erases, writes and verifies):
   ```bash
   dd if=/dev/random of=/tmp/tmp.bin bs=32 count=1
   flashcp -v /tmp/tmp.bin /dev/mtd8
   ```

#### PSPI U-Boot test

1. **DTS.** The U-Boot DTS still uses the older CS on GPIO15 (U-Boot has no bit-banged SPI, so it does not clash
   with `spi-gpio` in Linux); bus 5 is the `spi5 = &pspi` alias:
   ```dts
   pspi: pspi@f0201000 {
           status = "okay";
           #address-cells = <1>;
           #size-cells = <0>;
           spi-max-frequency = <1000000>;
           cs-gpios = <&gpio0 15 GPIO_ACTIVE_HIGH>;
   };
   ```
2. **Read the JEDEC ID** (`0xEF4018` for the flash in this example):
   ```text
   sspi 5:0@10000000 32 9f
   ```
   Expected output:
   ```text
   FFEF4018
   ```

### 1.8 ADC

The NPCM845 has one 12-bit ADC with eight inputs (ADCI0–7). On the EVB a resistor network divides 1.2 V onto the
inputs, so every channel reads a known voltage without extra hardware.

| Function | DTS node | Kernel config | Test |
|---|---|---|---|
| ADC | `&adc` (`nuvoton,npcm845-adc`) | `CONFIG_NPCM_ADC` | [Quick check](#quick-check-adc) |
| Voltage dividers (optional) | `voltage-divider` nodes | `CONFIG_IIO_RESCALE` | [ADC tests](#adc-detailed-tests) |
| hwmon interface (for dbus-sensors) | `iio-hwmon` node | `CONFIG_SENSORS_IIO_HWMON` | [Quick check](#quick-check-adc) |

- **Linux drivers:**
  - ADC: `drivers/iio/adc/npcm_adc.c`
  - Voltage dividers (optional): `drivers/iio/afe/iio-rescale.c`
  - hwmon interface (for dbus-sensors): `drivers/hwmon/iio_hwmon.c`
- **U-Boot:** no ADC driver.
- **hwmon channels:** in the EVB example, `in1`–`in8` are the raw inputs ADCI0–7 and `in9`–`in16` are the same
  inputs scaled by the divider ratios.

#### Setup: ADC

1. **DTS.** Enable the ADC, add a divider for each channel that has one on your board, and list the channels for
   hwmon:
   ```dts
   &adc {
           #io-channel-cells = <1>;
           status = "okay";
   };

   / {
           adc0_div: adc0-voltage-divider {
                   compatible = "voltage-divider";
                   io-channels = <&adc 0>;
                   #io-channel-cells = <0>;
                   output-ohms = <4700>;        /* resistor to ground */
                   full-ohms = <104700>;        /* total */
           };

           iio-hwmon {
                   compatible = "iio-hwmon";
                   io-channels = <&adc 0>, <&adc0_div>;
           };
   };
   ```
   The EVB version is `linux-nuvoton/0014-dts-arm64-evb-npcm845-use-voltage-divider.patch`.
2. **Kernel config** (the layer's `iio_rescale.cfg` adds `CONFIG_IIO_RESCALE`):
   ```conf
   CONFIG_IIO=y
   CONFIG_NPCM_ADC=y
   CONFIG_IIO_RESCALE=y
   CONFIG_SENSORS_IIO_HWMON=y
   ```

<details><summary>Example: EVB DTS (<code>nuvoton-npcm845-evb.dts</code>)</summary>

```dts
&adc {
    #io-channel-cells = <1>;
    status = "okay";
};

adc0_div: adc0-voltage-divider {
    compatible = "voltage-divider";
    io-channels = <&adc 0>;
    io-channel-names = "parent";
    #io-channel-cells = <0>;
    output-ohms = <4700>;
    full-ohms = <104700>;
};

iio-hwmon {
    compatible = "iio-hwmon";
    /* Use voltage-dividers to get real voltage values */
    io-channels = <&adc 0>, <&adc 1>, <&adc 2>, <&adc 3>,
        <&adc 4>, <&adc 5>, <&adc 6>, <&adc 7>,
        <&adc0_div>, <&adc1_div>, <&adc2_div>, <&adc3_div>,
        <&adc4_div>, <&adc5_div>, <&adc6_div>, <&adc7_div>;
};

/* adc1_div ... adc7_div are the same as adc0_div (io-channels = <&adc N>) */
```
</details>

#### Quick check: ADC

**HW setup:** none.

```bash
# 1. The ADC IIO device (named f000c000.adc) and its scale
A=$(grep -l '^f000c000.adc$' /sys/bus/iio/devices/iio:device*/name | xargs dirname)
cat $A/in_voltage_scale                       # mV per LSB
for i in 0 1 2 3 4 5 6 7; do echo "ADCI$i raw=$(cat $A/in_voltage${i}_raw)"; done

# 2. Values in mV through iio-hwmon
H=$(grep -l '^iio_hwmon$' /sys/class/hwmon/hwmon*/name | xargs dirname)
for i in 1 2 3 4 5 6 7 8; do echo "ADCI$((i-1)): $(cat $H/in${i}_input) mV"; done
```

Expected values (EVB resistor network):

| Input | ADCI0 | ADCI1 | ADCI2 | ADCI3 | ADCI4 | ADCI5 | ADCI6 | ADCI7 |
|-------|-------|-------|-------|-------|-------|-------|-------|-------|
| mV | 54 | 110 | 200 | 384 | 816 | 1000 | 1090 | 1146 |

Reference output (device names; `in_voltage_scale` is fixed):
```text
/sys/bus/iio/devices/iio:device0 f000c000.adc
/sys/bus/iio/devices/iio:device1 adc0-voltage-divider
...
/sys/bus/iio/devices/iio:device8 adc7-voltage-divider
root@evb-npcm845-stage:~# cat $A/in_voltage_scale
0.300048828
```

**PASS:** `in1`–`in8` read within ±5 % of the table; `in9`–`in16` are those values scaled by the divider ratios.

**Debug:**
- All zero → check the ADC reference and the `adc` node.
- `iio_hwmon` missing → the `voltage-divider` channels failed; check `CONFIG_IIO_RESCALE`.
- Readings at full scale → the input is above the ADC range.

#### ADC: detailed tests

The quick check above is the full Linux test: read `in1`–`in8` from `iio_hwmon` and compare them with the table
(about ±5 %). There is no ADC driver in U-Boot.

### 1.9 PWM & fan tach

The NPCM845 has 12 PWM outputs and 20 tach inputs (FANIN0–19). One driver handles both; each DTS `fan@N` child ties
a PWM output to its tach inputs. The EVB has four fan connectors:

| Connector | PWM | Tach |
|---|---|---|
| FAN0 | PWM0 | FANIN0 |
| FAN1 | PWM1 | FANIN1 |
| FAN2 | PWM2 | FANIN2 |
| FAN3 | PWM3 | FANIN3 |

| Function | DTS node | Kernel config | Test |
|---|---|---|---|
| PWM and tach | `&pwm_fan` (`nuvoton,npcm845-pwm-fan`), `fan@N` children | `CONFIG_SENSORS_NPCM7XX` | [Quick check](#quick-check-pwm--fan) |

- **Linux driver:** `drivers/hwmon/npcm750-pwm-fan.c`
- **U-Boot:** no PWM/fan driver; the U-Boot test writes registers.
- **hwmon names:** `pwmN` is PWM N−1; `fanN_input` is FANIN N−1.
- FANIN6 (GPIO70) is also used to route JTAG Master 1 to the CPLD on the EVB.
- `phosphor-pid-control` overwrites manual `pwm` values: stop it before a manual test.

#### Setup: PWM and fan

1. **DTS.** Mux the PWM and FANIN pins you use, and add one `fan@N` per PWM output:
   ```dts
   &pwm_fan {
           status = "okay";
           pinctrl-names = "default";
           pinctrl-0 = <&pwm0_pins &fanin0_pins &fanin1_pins>;
           #address-cells = <1>;
           #size-cells = <0>;
           fan@0 {
                   reg = <0x00>;                            /* PWM0 */
                   fan-tach-ch = /bits/ 8 <0x00 0x01>;      /* FANIN0, FANIN1 */
                   cooling-levels = /bits/ 8 <127 255>;
           };
   };
   ```
2. **Kernel config:**
   ```conf
   CONFIG_HWMON=y
   CONFIG_SENSORS_NPCM7XX=y
   ```

<details><summary>Example: EVB DTS (<code>nuvoton-npcm845-evb.dts</code>)</summary>

```dts
&pwm_fan {
    status = "okay";
    pinctrl-names = "default";
    pinctrl-0 = <&pwm0_pins &pwm1_pins
        &pwm2_pins &pwm3_pins
        &pwm4_pins &pwm5_pins
        &pwm6_pins &pwm7_pins
        &fanin0_pins &fanin1_pins
        &fanin2_pins &fanin3_pins
        &fanin4_pins &fanin5_pins
        &fanin6_pins &fanin7_pins>;
    #address-cells = <1>;
    #size-cells = <0>;
    fan@0 {
        reg = <0x00>;
        fan-tach-ch = /bits/ 8 <0x00 0x01>;
        cooling-levels = <127 255>;
    };
    fan@1 {
        reg = <0x01>;
        fan-tach-ch = /bits/ 8 <0x02 0x03>;
        cooling-levels = /bits/ 8 <127 255>;
    };
    fan@2 {
        reg = <0x02>;
        fan-tach-ch = /bits/ 8 <0x04 0x05>;
        cooling-levels = /bits/ 8 <127 255>;
    };
    fan@3 {
        reg = <0x03>;
        fan-tach-ch = /bits/ 8 <0x06 0x07>;
        cooling-levels = /bits/ 8 <127 255>;
    };
    fan@4 {
        reg = <0x04>;
        fan-tach-ch = /bits/ 8 <0x08 0x09>;
        cooling-levels = /bits/ 8 <127 255>;
    };
    fan@5 {
        reg = <0x05>;
        fan-tach-ch = /bits/ 8 <0x0A 0x0B>;
        cooling-levels = /bits/ 8 <127 255>;
    };
    fan@6 {
        reg = <0x06>;
        fan-tach-ch = /bits/ 8 <0x0C 0x0D>;
        cooling-levels = /bits/ 8 <127 255>;
    };
    fan@7 {
        reg = <0x07>;
        fan-tach-ch = /bits/ 8 <0x0E 0x0F>;
        cooling-levels = /bits/ 8 <127 255>;
    };
};
```
</details>

#### Quick check: PWM & fan

**HW setup:** 4-wire fans on FAN0–FAN3.

```bash
# 1. Stop automatic fan control
systemctl stop phosphor-pid-control

# 2. Find the fan controller hwmon device
H=$(grep -l '^npcm7xx_pwm_fan$' /sys/class/hwmon/hwmon*/name | xargs dirname); echo $H
ls $H | grep -E '^(pwm|fan)[0-9]+(_input)?$'

# 3. Sweep PWM on FAN0..FAN3 and read the tach
for n in 1 2 3 4; do
  for d in 64 128 255; do
    echo $d > $H/pwm$n; sleep 5
    echo "FAN$((n-1)) pwm=$d rpm=$(cat $H/fan${n}_input)"
  done
done

# 4. Give control back
systemctl start phosphor-pid-control
```

Reference output (step 2):
```text
/sys/class/hwmon/hwmon1
fan10_input fan11_input ... fan16_input fan1_input ... fan9_input pwm1 pwm2 pwm3 pwm4 pwm5 pwm6 pwm7 pwm8
```
For each connected fan, `rpm` rises with `pwm`. The EVB test fan runs at about 1200–1500 RPM.

**PASS:** `fanN_input` rises with `pwmN` (0–255) for each connected fan; unconnected tach inputs read 0.

**Debug:**
- RPM always 0 → wrong `fan-tach-ch` mapping, a fan without a tach wire, or the pin is taken by another function.
- RPM does not change → PWM pin mux, the fan is not PWM-controlled, or `phosphor-pid-control` is still running.

#### FAN Linux test

Set a different duty on each fan, then read the speeds (a higher PWM gives a higher RPM):
```bash
systemctl stop phosphor-pid-control
H=$(grep -l '^npcm7xx_pwm_fan$' /sys/class/hwmon/hwmon*/name | xargs dirname)
echo 25  > $H/pwm1
echo 50  > $H/pwm2
echo 100 > $H/pwm3
echo 255 > $H/pwm4
cat $H/fan1_input $H/fan2_input $H/fan3_input $H/fan4_input
systemctl start phosphor-pid-control
```

#### FAN U-Boot test

1. **Set up PWM0–3** at full duty:
   ```text
   mw.l 0xf0800264 0x00ff000f 1
   mw.l 0xf0103000 0x00000909 1
   mw.l 0xf0103004 0x00004444 1
   mw.l 0xf0103008 0x00099909 1
   mw.l 0xf010300c 0x000000ff 1
   mw.l 0xf0103010 0x0 1
   mw.l 0xf0103010 0xff 1
   mw.l 0xf0103018 0x000000ff 1
   mw.l 0xf010301c 0x0 1
   mw.l 0xf010301c 0xff 1
   mw.l 0xf0103024 0x000000ff 1
   mw.l 0xf0103028 0x0 1
   mw.l 0xf0103028 0xff 1
   mw.l 0xf0103030 0x000000ff 1
   mw.l 0xf0103034 0x0 1
   mw.l 0xf0103034 0xff 1
   ```
   The first four lines set up the PWM block; each following group of three sets one channel (PWM0, PWM1, PWM2,
   PWM3).
2. **Set up MFT0 and read FANIN0:**
   ```text
   mw.b 0xf0180008 0xff 1
   mw.b 0xf018000a 0x09 1
   mw.b 0xf018000c 0x64 1
   mw.w 0xf0180014 0xafff 1
   mw.w 0xf0180016 0xafff 1
   mw.b 0xf0180018 0x44 1
   mw.w 0xf018001a 0x0 1
   mw.w 0xf018001c 0x0 1
   md.w 0xf0180002 1
   ```
   The last command prints the raw capture value, for example `f0180002: f88c`.
3. **Convert the raw value to RPM.** With a 122070 Hz input clock and 2 pulses per revolution:
   ```text
   fan_cnt = 0xFFFF - raw value
   RPM     = (122070 * 60) / (fan_cnt * 2) = 3662100 / fan_cnt
   ```
   | Raw value | `fan_cnt` | RPM |
   |---|---|---|
   | `0xf65d` | `0x9a2` | 1485 |
   | `0xf42a` | `0xbd5` | 1209 |

### 1.10 Ethernet (GMAC)

The NPCM845 has four GMACs (`gmac0`–`gmac3`). Each one connects to a PHY (SGMII, RGMII or RMII), or over RMII to a
host NIC through NC-SI (see [1.11 NC-SI](#111-nc-si)). There is no EMC (10/100 MAC) on NPCM845.

| Port on the EVB | DTS node | Kernel config | Test |
|---|---|---|---|
| J_SGMII → `eth0` | `&gmac0` (`nuvoton,npcm-dwmac`, SGMII PCS) | `CONFIG_STMMAC_ETH`, `CONFIG_STMMAC_PLATFORM`, `CONFIG_DWMAC_GENERIC` | [Quick check](#quick-check-ethernet), [SGMII test](#network-linux-test-sgmii) |
| J_RGMII → `eth1` | `&gmac1` (`snps,dwmac`, `rgmii-id`) | same | [Quick check](#quick-check-ethernet) |
| J_EMC → `eth2` (RMII PHY) | `&gmac2` (`snps,dwmac`, `rmii`), PHY on GPIO MDIO `mdio0` (GPIO57/58) | same; `CONFIG_MDIO_GPIO` | [Quick check](#quick-check-ethernet) |
| J_RMII → `eth3` | `&gmac3` (`snps,dwmac`, `rmii`), PHY on GPIO MDIO `mdio1` (GPIO91/92) | same as `eth2` | [Quick check](#quick-check-ethernet) |

- **Linux drivers:**
  - J_SGMII → `eth0`: `drivers/net/ethernet/stmicro/stmmac/dwmac-generic.c` + `stmmac_platform.c`
  - J_RGMII → `eth1`: same driver
  - J_EMC → `eth2` (RMII PHY): same driver; `drivers/net/mdio/mdio-gpio.c`
  - J_RMII → `eth3`: same as `eth2`
- **U-Boot:** `drivers/net/designware.c`.
- `ethtool` is not in the image; read link state from `/sys/class/net/ethN/`.

#### Setup: Ethernet

1. **DTS.** Set `phy-mode` to match the board wiring. For an RMII PHY managed over GPIO MDIO:
   ```dts
   &gmac2 {
           phy-mode = "rmii";
           pinctrl-names = "default";
           pinctrl-0 = <&r1_pins &r1oen_pins>;
           phy-handle = <&phy0>;
           status = "okay";
   };

   / {
           mdio0: mdio@0 {
                   compatible = "virtual,mdio-gpio";
                   gpios = <&gpio1 25 GPIO_ACTIVE_HIGH>,    /* MDC  = GPIO57 */
                           <&gpio1 26 GPIO_ACTIVE_HIGH>;    /* MDIO = GPIO58 */
                   #address-cells = <1>;
                   #size-cells = <0>;
                   phy0: ethernet-phy@1 {
                           reg = <1>;
                   };
           };
   };
   ```
   For RGMII use `phy-mode = "rgmii-id"`; for SGMII use `&gmac0`. `&gmac0` also keeps `phy-mode = "rgmii-id"`:
   its `nuvoton,npcm-dwmac` compatible makes the driver set up the SGMII PCS (the second `reg`).
2. **Kernel config:**
   ```conf
   CONFIG_STMMAC_ETH=y
   CONFIG_STMMAC_PLATFORM=y
   CONFIG_DWMAC_GENERIC=y
   CONFIG_MDIO_GPIO=y
   ```
3. **U-Boot config:** `CONFIG_ETH_DESIGNWARE=y`, the PHY driver (`CONFIG_PHY_BROADCOM=y`, …).

<details><summary>Example: EVB DTS (<code>nuvoton-npcm845-evb.dts</code>)</summary>

```dts
&gmac0 {
    phy-mode = "rgmii-id";
    snps,eee-force-disable;
    status = "okay";
};

&gmac2 {
    phy-mode = "rmii";
    pinctrl-names = "default";
    pinctrl-0 = <&r1_pins
            &r1oen_pins>;
    phy-handle = <&phy0>;
    status = "okay";
};

mdio0: mdio@0 {
    compatible = "virtual,mdio-gpio";
    gpios = <&gpio1 25 GPIO_ACTIVE_HIGH>,
        <&gpio1 26 GPIO_ACTIVE_HIGH>;
    #address-cells = <1>;
    #size-cells = <0>;

    phy0: ethernet-phy@1 {
    };
};

/* &gmac1 is RGMII like &gmac0; &gmac3 uses phy1 on mdio1 like &gmac2 */
```
</details>

#### Quick check: Ethernet

**HW setup:** cables on the ports under test, a link partner, and an iperf3 server on the PC (`iperf3 -s`).

```bash
# 1. Link state and speed
for i in eth0 eth1 eth2 eth3; do
  echo "$i $(cat /sys/class/net/$i/operstate) $(cat /sys/class/net/$i/speed 2>/dev/null)Mb/s $(cat /sys/class/net/$i/duplex 2>/dev/null)"
done
dmesg | grep -E 'eth[0-3].*Link is'

# 2. Address and ping (example: J_SGMII = eth0)
ip addr add 192.168.0.12/24 dev eth0
ping -c 3 192.168.0.128

# 3. Throughput
iperf3 -c 192.168.0.128 -t 10                # BMC -> PC
iperf3 -c 192.168.0.128 -t 10 -R             # PC -> BMC
```

Reference output (cables on eth0 and eth1 only; eth2/eth3 have no PHY answering, so they stay down):
```text
eth0 up 1000Mb/s full
eth1 up 1000Mb/s full
eth2 down Mb/s
eth3 down Mb/s
root@evb-npcm845-stage:~# dmesg | grep -E 'eth[0-3].*Link is'
stmmaceth f0804000.eth eth1: Link is Up - 1Gbps/Full - flow control off
stmmaceth f0802000.eth eth0: Link is Up - 1Gbps/Full - flow control off
root@evb-npcm845-stage:~# journalctl -b -p err | grep stmmac
... kernel: stmmaceth f0806000.eth eth2: __stmmac_open: Cannot attach to PHY (error: -22)
... kernel: stmmaceth f0808000.eth eth3: __stmmac_open: Cannot attach to PHY (error: -22)
```
iperf3 on eth0:
```text
[ ID] Interval           Transfer     Bitrate
[  5]   0.00-10.00  sec  1.09 GBytes   934 Mbits/sec                  sender
[  5]   0.00-10.00  sec  1.09 GBytes   934 Mbits/sec                  receiver
```

**PASS:** `Link is Up` at the expected speed; ping with 0 % loss; iperf3 ≥ about 900 Mbit/s on the 1 G ports and ≥
about 90 Mbit/s on RMII.

**Debug:**
- No link → PHY address, `phy-mode` (`rgmii-id` delays) or cable.
- `Cannot attach to PHY` on eth2/eth3 → the RMII PHY did not answer on its GPIO MDIO bus.
- Low throughput → duplex mismatch or EEE (`snps,eee-force-disable` is set on `gmac0`/`gmac1`).

#### Network Linux test: SGMII

1. Connect a cable to J_SGMII and check the link:
   ```bash
   dmesg | grep 'eth0: Link is'       # stmmaceth f0802000.eth eth0: Link is Up - 1Gbps/Full - flow control off
   ```
2. Set a static address (or get one from DHCP), then check it:
   ```bash
   ip addr add 192.168.0.12/24 dev eth0
   ip addr show eth0
   ```
   Expected output:
   ```text
   eth0: <BROADCAST,MULTICAST,UP,LOWER_UP> mtu 1500 qdisc mq qlen 1000
       link/ether 00:00:f7:a0:00:fc brd ff:ff:ff:ff:ff:ff
       inet 192.168.0.12/24 brd 192.168.0.255 scope global dynamic eth0
   ```
3. Run iperf3 against the PC:
   ```bash
   iperf3 -c 192.168.0.128 -R
   ```
   Expected output:
   ```text
   [ ID] Interval           Transfer     Bitrate
   [  5]   0.00-1.00   sec   108 MBytes   909 Mbits/sec
   [  5]   1.00-2.00   sec   112 MBytes   938 Mbits/sec
   ...
   [  5]   9.00-10.00  sec   112 MBytes   940 Mbits/sec
   - - - - - - - - - - - - - - - - - - - - - - - - -
   [  5]   0.00-10.00  sec  1.09 GBytes   934 Mbits/sec                  sender
   [  5]   0.00-10.00  sec  1.09 GBytes   934 Mbits/sec                  receiver
   ```

#### Network U-Boot test

U-Boot finds the PHYs at boot:
```text
Found phy_id=0x600d8595 addr=0x00 eth0: eth@f0802000
Found phy_id=0x600d84a2 addr=0x00 , eth1: eth@f0804000
Found phy_id=0x004061e4 addr=0x00 , eth3: eth@f0808000
```

1. Connect a cable to the port under test.
2. Set the MAC addresses and the active port (`eth@f0802000` = J_SGMII, `eth@f0804000` = J_RGMII,
   `eth@f0808000` = J_RMII):
   ```text
   setenv ethact eth@f0804000
   setenv ethaddr 00:00:F7:A0:00:FC
   setenv eth1addr 00:00:F7:A0:00:FD
   setenv eth2addr 00:00:F7:A0:00:FE
   setenv eth3addr 00:00:F7:A0:00:FF
   ```
3. Set the IP addresses:
   ```text
   setenv gatewayip 192.168.0.254
   setenv serverip 192.168.0.128
   setenv ipaddr 192.168.0.12
   setenv netmask 255.255.255.0
   ```
4. Run a TFTP transfer:
   ```text
   tftp 0x10000000 image-bmc
   ```

<details><summary>Example output</summary>

```text
Using gmac device
TFTP from server 192.168.0.128; our IP address is 192.168.0.12
Filename 'image-bmc'.
Load address: 0x10000000
Loading: #################################################################
         #################################################################
         #################################################################
...
         ###########
         11.9 MiB/s
done
Bytes transferred = 67108864 (4000000 hex)
```

</details>

### 1.11 NC-SI

NC-SI (Network Controller Sideband Interface) lets the BMC share the host's network port: a GMAC connects over RMII
to a host NIC instead of a PHY. On the EVB, NC-SI uses `&gmac2` on J_EMC (`eth2`).

| Function | DTS node | Kernel config | Test |
|---|---|---|---|
| NC-SI to a host NIC (J_EMC → `eth2`) | `&gmac2` (`snps,dwmac`, `rmii`, `use-ncsi`) | `CONFIG_NET_NCSI`, `CONFIG_NCSI_OEM_CMD_GET_MAC` | [Quick check](#quick-check-nc-si) |

- **Linux driver:** `net/ncsi/` + the stmmac driver ([1.10](#110-ethernet-gmac))
- **U-Boot:** `drivers/net/phy/ncsi.c` (command `ncsi`).

#### Setup: NC-SI

1. **DTS.** Use `use-ncsi` instead of a PHY; the stmmac driver then skips the PHY and starts the NC-SI stack. Remove
   `phy-handle` and the MDIO node of this GMAC:
   ```dts
   &gmac2 {
           phy-mode = "rmii";
           use-ncsi;
           pinctrl-names = "default";
           pinctrl-0 = <&r1_pins &r1oen_pins>;
           status = "okay";
   };
   ```
2. **Kernel config:** the Ethernet options from [1.10](#110-ethernet-gmac), plus:
   ```conf
   CONFIG_NET_NCSI=y
   CONFIG_NCSI_OEM_CMD_GET_MAC=y
   ```
   `CONFIG_NCSI_OEM_CMD_GET_MAC` (read the MAC address from the NIC) depends on `CONFIG_NET_NCSI`. The EVB sets both
   in `evb-npcm845-stage.cfg`.
3. **U-Boot config:** enable `&gmac2` in the U-Boot DTS (it is already described with `phy-mode = "NC-SI"` and
   `use-ncsi`, but disabled), and add the layer's `ncsi.cfg` (`CONFIG_PHY_NCSI=y`, `CONFIG_CMD_NCSI=y`) by
   uncommenting `SRC_URI:append = " file://ncsi.cfg"` in `recipes-bsp/u-boot/u-boot-nuvoton_%.bbappend`.

#### Quick check: NC-SI

**HW setup:** a host NIC with NC-SI connected to J_EMC and powered (standby power is enough).

```bash
dmesg | grep -i ncsi
ip link show eth2
```

**PASS:** `NCSI interface up`, and `eth2` gets an address from the host's network. In U-Boot, `ncsi` probes the NIC and
prints its packages and channels.

### 1.12 USB host

The NPCM845 has two USB 2.0 host controllers, each an EHCI (high speed) with an OHCI (full and low speed). On the
EVB, `ehci1`/`ohci1` drive the J_USB2_HOST port (Type A).

| Function | DTS node | Kernel config | Test |
|---|---|---|---|
| EHCI (high speed) | `&ehci1`, `&ehci2` (`nuvoton,npcm750-ehci`) | `CONFIG_USB_EHCI_HCD`, `CONFIG_USB_EHCI_HCD_NPCM7XX` | [Quick check](#quick-check-usb-host) |
| OHCI (full and low speed) | `&ohci1`, `&ohci2` (`nuvoton,npcm750-ohci`, `generic-ohci`) | `CONFIG_USB_OHCI_HCD`, `CONFIG_USB_OHCI_HCD_PLATFORM` | [Quick check](#quick-check-usb-host) |
| USB mass storage | — | `CONFIG_USB_STORAGE` | [Quick check](#quick-check-usb-host) |

- **Linux drivers:**
  - EHCI (high speed): `drivers/usb/host/ehci-npcm7xx.c`
  - OHCI (full and low speed): `drivers/usb/host/ohci-platform.c`
  - USB mass storage: `drivers/usb/storage/`
- **U-Boot:** `drivers/usb/host/ehci-npcm.c`, `drivers/usb/host/ohci-npcm.c`, `drivers/phy/phy-npcm-usb.c`
  (command `usb`).
- A port works as host or as device, not both: on the EVB, J_USB2_HOST is either `ehci1`/`ohci1` or `udc9`.
- The layer's `0015-usb-disable-hub-remote-wakeup.patch` changes the USB reset in
  `drivers/reset/reset-npcm.c`.

#### Setup: USB host

1. **DTS.** Enable the EHCI and OHCI of the port (and disable the UDC that shares it):
   ```dts
   &ehci1 {
           status = "okay";
   };

   &ohci1 {
           status = "okay";
   };
   ```
2. **Kernel config:**
   ```conf
   CONFIG_USB=y
   CONFIG_USB_EHCI_HCD=y
   CONFIG_USB_EHCI_HCD_NPCM7XX=y
   CONFIG_USB_OHCI_HCD=y
   CONFIG_USB_OHCI_HCD_PLATFORM=y
   CONFIG_USB_STORAGE=y
   ```
3. **U-Boot config:** `CONFIG_USB_EHCI_NPCM=y`, `CONFIG_USB_OHCI_NPCM=y`, `CONFIG_PHY_NPCM_USB=y`,
   `CONFIG_USB_STORAGE=y`, `CONFIG_CMD_USB=y`.

<details><summary>Example: EVB DTS (<code>nuvoton-npcm845-evb.dts</code>)</summary>

```dts
&ehci1 {
    status = "okay";
};

&ohci1 {
        status = "okay";
};
```
</details>

#### Quick check: USB host

**HW setup:** a USB flash drive in J_USB2_HOST.

```bash
# 1. Enumeration and speed
dmesg | tail -20 | grep -iE 'usb|sd[a-z]'
for d in /sys/bus/usb/devices/[0-9]*-[0-9]*; do echo "$d speed=$(cat $d/speed)Mb/s $(cat $d/product 2>/dev/null)"; done

# 2. Read test (lsblk is not in the image)
cat /proc/partitions
dd if=/dev/sda of=/dev/null bs=1M count=50
```

Reference output: the drive's line shows `speed=480Mb/s` (high speed, EHCI). `12Mb/s` means it fell back to full
speed (OHCI only).

**PASS:** the drive enumerates at 480 Mb/s; `/dev/sdX` appears and the read succeeds.

**Debug:**
- No enumeration → no VBUS on the port, or `ehci1` disabled.
- Only 12 Mb/s → EHCI is not bound.

### 1.13 USB device (UDC)

The NPCM845 has ten USB device controllers (UDC0–9). OpenBMC uses them for Virtual Media, USB network and USB serial
gadgets. On the EVB they reach three ports:

| Port | Connector | UDCs |
|---|---|---|
| USB port 1 (device) | J_USB1_DEV, Mini-USB B | `udc0`–`udc7`, through the internal hub |
| USB port 2 (host) | J_USB2_HOST, Type A | `udc9`, only when `ehci1`/`ohci1` are disabled |
| USB port 3 (host/device) | J_USB3_HOST_DEV, Micro-USB AB | `udc8` in device mode |

| Function | DTS node | Kernel config | Test |
|---|---|---|---|
| UDC | `&udc0`…`&udc9` (`nuvoton,npcm845-udc`) | `CONFIG_USB_CHIPIDEA`, `CONFIG_USB_CHIPIDEA_UDC`, `CONFIG_USB_CHIPIDEA_NPCM` | [Quick check](#quick-check-usb-device) |
| Gadget functions | — (configfs, set up from user space) | `CONFIG_USB_CONFIGFS_MASS_STORAGE`, `CONFIG_USB_CONFIGFS_ECM`, `CONFIG_USB_CONFIGFS_RNDIS`, `CONFIG_USB_CONFIGFS_F_HID` | [Virtual Media test](#usb-linux-test-virtual-media) |

- **Linux drivers:**
  - UDC: `drivers/usb/chipidea/ci_hdrc_npcm.c`
  - Gadget functions: `drivers/usb/gadget/function/`
- **U-Boot:** `drivers/usb/gadget/ci_udc.c`, used with `drivers/usb/host/ehci-npcm.c`.
- **Gadget services in the image:** `usb-emmc-storage`, `usb-network-ecm`, `usb-network-rndis`, `usb-tty`.

#### Setup: USB device

1. **DTS.** Enable the UDCs your gadgets use (the nodes are in `nuvoton-npcm845.dtsi`):
   ```dts
   &udc0 {
           status = "okay";
   };
   ```
2. **USB PHY routing for `udc8` / `udc9`.** These two UDCs share a USB PHY with a host or another controller;
   `INTCR3` (GCR + 0x9c) selects which one drives the PHY (`udc8`: bits 15:14 = 3, `udc9`: bits 13:12 = 3). If
   U-Boot does not already set the bits, set them at boot with an `mmio-mux` under `&gcr` (see
   [Linux: set SPMOD with mmio-mux](#linux-set-spmod-with-mmio-mux)):
   ```dts
   &gcr {
           usbphy-switch {
                   compatible = "mmio-mux";
                   #mux-control-cells = <1>;
                   mux-reg-masks = <0x9c 0xc000>;   /* INTCR3[15:14] */
                   idle-states = <3>;               /* connect udc8 to USB PHY3 */
           };
   };
   ```
   Check: `devmem 0xf080009c 32`; bits 15:14 (`udc8`) or 13:12 (`udc9`) read `11`. Without it, the UDC is listed in
   `/sys/class/udc/` but the PC never sees the gadget.
3. **Kernel config:**
   ```conf
   CONFIG_USB_GADGET=y
   CONFIG_USB_CHIPIDEA=y
   CONFIG_USB_CHIPIDEA_UDC=y
   CONFIG_USB_CHIPIDEA_NPCM=y
   CONFIG_USB_CONFIGFS=y
   CONFIG_USB_CONFIGFS_MASS_STORAGE=y
   CONFIG_USB_CONFIGFS_ECM=y
   CONFIG_USB_CONFIGFS_RNDIS=y
   CONFIG_USB_CONFIGFS_F_HID=y
   ```
4. **U-Boot config:** `CONFIG_USB_GADGET=y`, `CONFIG_CI_UDC=y`, `CONFIG_CMD_USB_MASS_STORAGE=y`.

<details><summary>Example: EVB DTS (<code>nuvoton-npcm845-evb.dts</code>)</summary>

```dts
&udc0 {
    status = "okay";
};

/* &udc1 ... &udc8 are the same */
```
</details>

#### Quick check: USB device

**HW setup:** a Mini-USB cable from J_USB1_DEV to a host PC.

```bash
# 1. Device controllers (one ci_hdrc.N per enabled UDC)
ls /sys/class/udc/                            # 9 entries

# 2. Gadgets and the UDC each one uses
ls /sys/kernel/config/usb_gadget/
for g in /sys/kernel/config/usb_gadget/*; do echo "$(basename $g) -> $(cat $g/UDC)"; done

# 3. (PC) lsusb   and   dmesg | tail
```

Reference output:
```text
root@evb-npcm845-stage:~# ls /sys/class/udc/
ci_hdrc.0  ci_hdrc.1  ci_hdrc.2  ci_hdrc.3  ci_hdrc.4  ci_hdrc.5  ci_hdrc.6  ci_hdrc.7  ci_hdrc.8
```
Failure example (`/sys/class/udc/` empty, so the gadget has no UDC; `mmc-storage` appears only when an eMMC is
present):
```text
root@evb-npcm845-stage:~# for g in /sys/kernel/config/usb_gadget/*; do echo "$(basename $g) -> $(cat $g/UDC)"; done
obmc_hid ->
```

**PASS:** 9 UDCs listed; every gadget names a `ci_hdrc.N`; the PC enumerates the gadget (disk, ECM/RNDIS network or
ACM serial port).

**Debug:**
- No UDCs → `udc*` nodes disabled, or `ci_hdrc_npcm` not bound.
- The PC sees nothing → cable on the wrong connector (J_USB1_DEV for `udc0`–`udc7`).
- A gadget fails to bind → its UDC is already used by another gadget.

#### USB Linux test: Virtual Media

1. Connect J_USB1_DEV to the host PC.
2. Make an image file from a physical USB drive. On Linux use `dd` (here 100 MB; for a 1 GB drive use
   `count=1024`). On Windows use a tool such as Win32DiskImager. A plain `.iso` file does not work.
   ```bash
   dd if=/dev/sda of=usb.img bs=1M count=100
   ```
3. Open `https://<bmc-ip>/#/control/virtual-media` in a browser and log in.
4. Click **Choose File**, pick the image, then click **Start**. A new USB drive appears on the host. Click **Stop**
   to remove it.

#### USB U-Boot test

**Host:** put a FAT32 USB drive with some files into J_USB2_HOST. The last command lists the files:
```text
usb reset
usb tree
fatls usb 0
```

**Device:** connect J_USB1_DEV to the PC, then export the eMMC as a USB drive:
```text
ums 0 mmc 0
```
The PC offers to format the new drive; format it as FAT32 to continue with the eMMC test.

### 1.14 Watchdog (WDT)

The NPCM845 has three BMC watchdog timers (`watchdog0`–`watchdog2`). Linux opens one as `/dev/watchdog0` and systemd
pets it; U-Boot can use another during boot. The reset controller also provides software resets (SWRST1–3) and a
reset line for each module.

| Function | DTS node | Kernel config | Test |
|---|---|---|---|
| Watchdog | `&watchdog0` (`0xf000801c`), `&watchdog1` (`0xf000901c`), `&watchdog2` (`0xf000a01c`); `nuvoton,npcm845-wdt` | `CONFIG_WATCHDOG`, `CONFIG_NPCM7XX_WATCHDOG` | [Quick check](#quick-check-watchdog) |
| Software resets, module reset lines | `rstc` (`nuvoton,npcm845-reset` @ `0xf0801000`) | `CONFIG_RESET_NPCM` | [Software Reset](#software-reset-detailed-tests) |

- **Linux drivers:**
  - Watchdog: `drivers/watchdog/npcm_wdt.c`
  - Software resets, module reset lines: `drivers/reset/reset-npcm.c`
- **U-Boot:** `drivers/watchdog/npcm_wdt.c` and `drivers/reset/reset-npcm.c` (command `wdt`).

#### Setup: watchdog

1. **DTS.** Enable the timer Linux should use (the EVB uses `watchdog1`):
   ```dts
   &watchdog1 {
           status = "okay";
   };
   ```
2. **Kernel config:**
   ```conf
   CONFIG_WATCHDOG=y
   CONFIG_NPCM7XX_WATCHDOG=y
   CONFIG_WATCHDOG_SYSFS=y
   CONFIG_WATCHDOG_HANDLE_BOOT_ENABLED=y
   CONFIG_RESET_NPCM=y
   ```
3. **systemd** pets `/dev/watchdog0`: `RuntimeWatchdogSec=120s` comes from
   `meta-phosphor/recipes-core/systemd/systemd/40-hardware-watchdog.conf`.
4. **U-Boot config:** the layer's `wdt.cfg` sets `CONFIG_WDT_NPCM=y`, `CONFIG_CMD_WDT=y` and
   `CONFIG_WATCHDOG_AUTOSTART=n`. To run a watchdog in U-Boot, see the [U-Boot test](#watchdog-linux-test).

<details><summary>Example: EVB DTS (<code>nuvoton-npcm845-evb.dts</code>)</summary>

```dts
&watchdog1 {
    status = "okay";
};
```
</details>

#### Quick check: watchdog

**HW setup:** none. The reset test reboots the BMC.

```bash
# 1. Driver and device
dmesg | grep -i 'watchdog'
cat /sys/class/watchdog/watchdog0/identity /sys/class/watchdog/watchdog0/state /sys/class/watchdog/watchdog0/timeout

# 2. Is systemd petting it?
systemctl show -p RuntimeWatchdogUSec -p RebootWatchdogUSec

# 3. Reset test: note the uptime, crash the kernel, then check the uptime after the reboot
uptime
echo c > /proc/sysrq-trigger
```

Reference output:
```text
root@evb-npcm845-stage:~# dmesg | grep -i watchdog
npcm-wdt f000901c.watchdog: NPCM watchdog driver enabled
systemd[1]: Using hardware watchdog /dev/watchdog0: 'npcm_wdt', version 0.
systemd[1]: Watchdog running with a hardware timeout of 2min 52s.
...
root@evb-npcm845-stage:~# cat /sys/class/watchdog/watchdog0/identity /sys/class/watchdog/watchdog0/state /sys/class/watchdog/watchdog0/timeout
npcm_wdt
active
172
root@evb-npcm845-stage:~# systemctl show -p RuntimeWatchdogUSec -p RebootWatchdogUSec
RuntimeWatchdogUSec=2min
RebootWatchdogUSec=1min
```
The driver rounds the timeout up to 1, 2, 5, 10, 21, 43, 86, 172, 687 or 2750 s, so systemd's 120 s becomes 172 s.
`dmesg` may also show `pretimeout_governor` lines; they are harmless (the kernel has no pretimeout governor).

**PASS:** `watchdog0` is `active` with identity `npcm_wdt`; after the crash the BMC resets by itself within the
timeout and boots again.

**Debug:**
- No reset → nothing opened `/dev/watchdog0` (check systemd `RuntimeWatchdogSec`), or the `WD1RCR` reset-control
  settings.
- Resets right after boot → something opens the watchdog and never pets it.

#### Watchdog Linux test

Do the [Setup](#setup-watchdog) first. The driver prints `npcm-wdt f000901c.watchdog: NPCM watchdog driver enabled`.

**Test:** `echo c > /proc/sysrq-trigger`, then check that the BMC resets.

#### Watchdog U-Boot test

1. **DTS:** the watchdog is off in U-Boot by default. Enable `watchdog0` in U-Boot's `nuvoton-npcm845-evb.dts` (the
   timers are defined in U-Boot's `nuvoton-common-npcm8xx.dtsi` with `compatible = "nuvoton,npcm750-wdt"`):
   ```dts
   &watchdog0 {
           status = "okay";
   };
   ```
2. **U-Boot config:**
   ```conf
   CONFIG_WDT=y
   CONFIG_WDT_NPCM=y
   CONFIG_WATCHDOG_TIMEOUT_MSECS=60000
   CONFIG_CMD_WDT=y
   # CONFIG_WATCHDOG is not set
   ```
3. **Test:** U-Boot prints `WDT:   Started without servicing (60s timeout)`; after 60 seconds `watchdog0` triggers a
   power-on reset. To stop it before then:
   ```text
   wdt list
   wdt dev watchdog@801c
   wdt stop
   ```
   `wdt list` prints `watchdog@801c (npcm_wdt)`; the other two commands print nothing.

#### Software Reset: detailed tests

Software resets 1–3 are triggered by writing the SWRST1–3 registers. The reset controller `rstc` also gives each
module its own reset line, which a DTS node uses with `resets = <&rstc offset bit>`:
```dts
rstc: reset-controller@f0801000 {
        compatible = "nuvoton,npcm845-reset";
        reg = <0x0 0xf0801000 0x0 0xC4>;
        nuvoton,sysgcr = <&gcr>;
        #reset-cells = <2>;
        ...
};

pcie: pcie@e1000000 {
        ...
        resets = <&rstc 0x34 0x15>;
};
```
Kernel config: `CONFIG_RESET_NPCM=y`.

### 1.15 eMMC

The NPCM845 has one eMMC controller with an 8-bit bus. The EVB has an 8 GB eMMC on it, which the image
exports to the host as a USB drive.

| Function | DTS node | Kernel config | Test |
|---|---|---|---|
| eMMC controller | `&sdhci` (`nuvoton,npcm845-sdhci`, pins `mmc8_pins` + `mmc_pins`) | `CONFIG_MMC`, `CONFIG_MMC_BLOCK`, `CONFIG_MMC_SDHCI`, `CONFIG_MMC_SDHCI_PLTFM`, `CONFIG_MMC_SDHCI_NPCM` | [Quick check](#quick-check-emmc) |

- **Linux driver:** `drivers/mmc/host/sdhci-npcm.c`
- **U-Boot:** `drivers/mmc/npcm_sdhci.c` (command `mmc`).
- **USB export:** `usb_emmc_storage.service` (`/usr/sbin/usb_emmc_storage.sh`, gadget `mmc-storage`) exports
  `/dev/mmcblk0` at boot.

> [!CAUTION]
> On an eMMC-boot build (`arbel-evb-emmc*` distros, see [Boot from eMMC](README.md#boot-from-emmc)), `/dev/mmcblk0`
> holds the running image: do not write to it.

#### Setup: eMMC

1. **DTS.** The pins and the 8-bit bus come from the SoC dtsi; enable the node:
   ```dts
   &sdhci {
           status = "okay";
   };
   ```
2. **Kernel config:**
   ```conf
   CONFIG_MMC=y
   CONFIG_MMC_BLOCK=y
   CONFIG_MMC_SDHCI=y
   CONFIG_MMC_SDHCI_PLTFM=y
   CONFIG_MMC_SDHCI_NPCM=y
   ```
3. **U-Boot config:** `CONFIG_MMC_SDHCI=y`, `CONFIG_MMC_SDHCI_NPCM=y`, `CONFIG_CMD_MMC=y`.

<details><summary>Example: EVB DTS (<code>nuvoton-npcm845-evb.dts</code>)</summary>

```dts
&sdhci {
    status = "okay";
};
```
</details>

#### Quick check: eMMC

**HW setup:** none.

```bash
# 1. eMMC detected
dmesg | grep -E 'mmc0|mmcblk0'
cat /sys/block/mmcblk0/device/name /sys/block/mmcblk0/device/type
echo "$(( $(cat /sys/block/mmcblk0/size) * 512 / 1000000000 )) GB"

# 2. Read test (non-destructive)
time dd if=/dev/mmcblk0 of=/dev/null bs=1M count=256
```

Reference output (the speed mode depends on the eMMC part and the DTS):
```text
mmc0: SDHCI controller on f0842000.mmc [f0842000.mmc] using ADMA
mmc0: new ... MMC card at address 0001
mmcblk0: mmc0:0001 ...
```
With a dead or missing eMMC only the first line appears, and there is no `mmcblk0`.

**PASS:** `mmcblk0` of about 8 GB; the read completes without I/O errors.

**Debug:**
- eMMC not detected → pin mux (`mmc8_pins`) or power.
- CRC errors → force a lower speed mode (`no-1-8-v` or `max-frequency` in the DTS) to isolate signal problems.

#### EMMC Linux test

> [!CAUTION]
> `mkfs.ext4` erases the whole eMMC. Never run it on an eMMC-boot build. Stop `usb_emmc_storage` first, because
> it exports the eMMC to the host.

1. **Use as internal storage:**
   ```bash
   systemctl stop usb_emmc_storage
   mkfs.ext4 /dev/mmcblk0
   mkdir -p /tmp/emmc
   mount /dev/mmcblk0 /tmp/emmc
   ```
2. **Export as a USB drive by hand** (the default image already does this at boot). After creating the configfs
   gadget, point it at the eMMC:
   ```bash
   echo "/dev/mmcblk0" > /sys/kernel/config/usb_gadget/mmc-storage/functions/mass_storage.usb0/lun.0/file
   ```

#### EMMC U-Boot test

1. Export the eMMC to the PC with `ums 0 mmc 0` and format it as FAT32 (see the [USB](#usb-linux-test-virtual-media)
   U-Boot device test).
2. On the PC, create `test.txt` with some text on the drive, then unplug the cable.
3. Read the file back in U-Boot and check that the memory holds the same text:
   ```text
   fatls mmc 0
   fatload mmc 0 0x12000000 test.txt
   md.l 0x12000000
   ```

### 1.16 PECI

PECI is the single-wire bus the BMC uses to read CPU and DIMM temperatures from the host. The EVB has a J_PECI
header for a PECI client.

| Function | DTS node | Kernel config | Test |
|---|---|---|---|
| PECI controller | `&peci0` (`nuvoton,npcm845-peci`) | `CONFIG_PECI`, `CONFIG_PECI_NPCM` | [Quick check](#quick-check-peci) |
| CPU discovery | — (the PECI core scans for CPUs) | `CONFIG_PECI_CPU` | [Quick check](#quick-check-peci) |
| CPU and DIMM temperatures (hwmon) | — | `CONFIG_SENSORS_PECI_CPUTEMP`, `CONFIG_SENSORS_PECI_DIMMTEMP` | [PECI tests](#peci-linux-test) |

- **Linux drivers:**
  - PECI controller: `drivers/peci/controller/peci-npcm.c`
  - CPU discovery: `drivers/peci/cpu.c`
  - CPU and DIMM temperatures (hwmon): `drivers/hwmon/peci/`
- **U-Boot:** no PECI driver.
- **Tools:** `peci_cmds` is not in the image; add `IMAGE_INSTALL:append = " libpeci"`.
- No client nodes are needed: the PECI core finds the CPUs by itself. An old-style `intel,peci-client` child
  (the EVB DTS still has `intel-peci-dimmtemp@30`) matches no driver and is ignored.

#### Setup: PECI

1. **DTS:**
   ```dts
   &peci0 {
           cmd-timeout-ms = <1000>;
           npcm,pull-down = <0>;
           npcm,host-neg-bit-rate = <15>;
           status = "okay";
   };
   ```
2. **Kernel config:**
   ```conf
   CONFIG_PECI=y
   CONFIG_PECI_NPCM=y
   CONFIG_PECI_CPU=y
   CONFIG_SENSORS_PECI_CPUTEMP=y
   CONFIG_SENSORS_PECI_DIMMTEMP=y
   ```

<details><summary>Example: EVB DTS (<code>nuvoton-npcm845-evb.dts</code>)</summary>

```dts
&peci0 {
    cmd-timeout-ms = <1000>;
    npcm,pull-down = <0>;
    npcm,host-neg-bit-rate = <15>;
    #address-cells = <1>;
    #size-cells = <0>;
    status = "okay";
    intel-peci-dimmtemp@30 {
        compatible = "intel,peci-client";
        reg = <0x30>;
        status = "okay";
    };
};
```
</details>

#### Quick check: PECI

**HW setup:** a PECI client (host CPU or PECI test device) on J_PECI, and an image with `libpeci`.

```bash
# 1. Controller and discovered CPUs
ls /sys/bus/peci/devices/                     # peci-0, and 0-30 when a CPU answers
for h in /sys/class/hwmon/hwmon*; do echo "$h $(cat $h/name)"; done | grep -i peci

# 2. Raw commands to client address 0x30
peci_cmds raw 0x30 0 0                         # Ping
peci_cmds raw 0x30 0x1 0x2 0x01                # GetTemp
```

Reference output (no CPU attached, so there is no `0-30` device):
```text
root@evb-npcm845-stage:~# ls /sys/bus/peci/devices/
peci-0
```

**PASS:** Ping succeeds; GetTemp returns two bytes; with a real CPU, `peci_cputemp` and `peci_dimmtemp` hwmon
devices appear.

**Debug:**
- `ERROR 3: command failed` → wrong client address, or the client is not powered.
- No `0-30` device → the host is off, or check the PECI wire and voltage level.

#### PECI Linux test

PECI 3.1 raw commands to client address 0x30. The values depend on the client device:

| Command | `peci_cmds` | Example output |
|---|---|---|
| Ping | `peci_cmds raw 0x30 0 0` | (no error) |
| GetDIB | `peci_cmds raw 0x30 0x1 0x8 0xf7` | `0x04 0x31 0x00 0x00 0x00 0x00 0x00 0x00` |
| GetTemp | `peci_cmds raw 0x30 0x1 0x2 0x01` | `0x00 0x30` |
| RdPkgConfig | `peci_cmds raw 0x30 0x5 0x5 0xa1` | `0x40 0x50 0x06 0x00 0x00` |
| RdIAMSR | `peci_cmds raw 0x30 0x5 0x9 0xb1` | `0x40 0x65 0x7a 0xc4 0x3f 0x65 0x7a 0xc4 0x3f` |

A wrong client address (for example 0x34) returns `ERROR 3: command failed`.

### 1.17 eSPI / LPC (KCS, BIOS POST snoop)

The host connects to the BMC over eSPI or LPC (on the EVB, through the **J_eSPI** header). Through this interface
the BMC provides KCS (in-band IPMI), BIOS POST code capture (port 0x80), and the eSPI slave channels: PLTRST_N,
the flash channel and virtual wires.

| Function | DTS node | Kernel config | Test |
|---|---|---|---|
| KCS (in-band IPMI) | `kcs1`–`kcs3` under `&lpc_kcs` | `CONFIG_NPCM7XX_KCS_IPMI_BMC`, `CONFIG_IPMI_KCS_BMC_CDEV_IPMI` | [Quick check](#quick-check-kcs-and-post-codes) |
| BIOS POST codes (port 0x80) | `lpc_bpc` under `&lpc_host` | `CONFIG_NPCM_BPC` | [BIOS POST Code](#bios-post-code-detailed-tests) |
| eSPI parent (needed by every eSPI channel) | `&espi` | `CONFIG_NPCM_ESPI` | [eSPI slave channels](#espi-slave-channels-detailed-tests) |
| PLTRST_N monitor | `&espi_slave` | `CONFIG_NPCM_ESPI_SLAVE` | [eSPI slave channels](#espi-slave-channels-detailed-tests) |
| Flash channel (TAF) | `&espi_flash` + reserved memory | `CONFIG_SPI_NPCM_FLASH` | [eSPI slave channels](#espi-slave-channels-detailed-tests) |
| Virtual wire GPIO | `&vw_gpio` | `CONFIG_GPIO_NPCM_ESPI_VW` | [VWGPIO](#vwgpio-detailed-tests) |
| MMBI v0.7 (pre-standard) | `mmbi` node, `nuvoton,npcm845-espi-mmbi` (example: `linux-nuvoton/0013-dts-arm64-npcm845-evb-enable-mmbi.patch`) | `CONFIG_NPCM_ESPI_MMBI` | [eSPI MMBI](#espi-mmbi-detailed-tests) |
| MMBI v1.0 (DMTF DSP0282) | `mmbi` node, `nuvoton,npcm845-espi-mmbi-v1` | `CONFIG_NPCM_ESPI_MMBI_V1` | [eSPI MMBI](#espi-mmbi-detailed-tests) |
| BT (IPMI) | `&bt1` | `CONFIG_NPCM_BT_IPMI_BMC` | — |

- **Linux drivers:**
  - KCS (in-band IPMI): `drivers/char/ipmi/kcs_bmc_npcm7xx.c`
  - BIOS POST codes (port 0x80): `drivers/soc/nuvoton/npcm-bpc.c`
  - eSPI parent (needed by every eSPI channel): `drivers/soc/nuvoton/npcm-espi.c`
  - PLTRST_N monitor: `drivers/soc/nuvoton/npcm-espi-slave.c`
  - Flash channel (TAF): `drivers/spi/spi-npcm-flash.c`
  - Virtual wire GPIO: `drivers/gpio/gpio-npcm-espi-vw.c`
  - MMBI v0.7 (pre-standard): `drivers/soc/nuvoton/npcm-espi-mmbi.c`
  - MMBI v1.0 (DMTF DSP0282): `drivers/soc/nuvoton/npcm-espi-mmbi-v1.c` (layer patch)
  - BT (IPMI): `drivers/char/ipmi/bt-bmc-npcm.c`
- **U-Boot:** `drivers/misc/npcm_host_intf.c` (`CONFIG_NPCM_HOST=y`) sets up the host interface (eSPI or LPC) at
  boot; see [ESPI](#espi-detailed-tests).
- **eSPI master emulator:** to test a BMC's eSPI slave without a real host, a second EVB can act as the eSPI master
  from U-Boot. See [README-ESPI-MASTER.md](README-ESPI-MASTER.md).

#### Setup: eSPI / LPC

1. **DTS, KCS and POST codes.** Enable the KCS channels the host uses and the port 0x80 snoop. In LPC mode, also add
   `&lpc_pins` to `&pinctrl` `pinctrl-0`:
   ```dts
   &lpc_kcs {
           kcs1: kcs1@0 {
                   status = "okay";
           };
           kcs2: kcs2@0 {
                   status = "okay";
           };
           kcs3: kcs3@0 {
                   status = "okay";
           };
   };

   &lpc_host {
           lpc_bpc: lpc_bpc@40 {
                   nuvoton,monitor-ports = <0x80>;
                   status = "okay";
           };
   };
   ```
2. **Kernel config, KCS and POST codes:**
   ```conf
   CONFIG_IPMI_KCS_BMC=y
   CONFIG_NPCM7XX_KCS_IPMI_BMC=y
   CONFIG_IPMI_KCS_BMC_CDEV_IPMI=y
   CONFIG_NPCM_BPC=y
   ```
   User space: `phosphor-ipmi-kcs` (one `phosphor-ipmi-kcs@ipmi-kcsN` service per channel) and `lpcsnoop`.
3. **eSPI slave channels** (PLTRST_N, flash channel, virtual wires) need `CONFIG_NPCM_ESPI=y` plus a node per
   channel. The steps are in [eSPI slave channels](#espi-slave-channels-detailed-tests) and
   [VWGPIO](#vwgpio-detailed-tests).
4. **MMBI over eSPI:** see [eSPI MMBI](#espi-mmbi-detailed-tests).
5. **U-Boot config:** `CONFIG_NPCM_HOST=y`.

<details><summary>Example: EVB DTS (<code>nuvoton-npcm845-evb.dts</code>)</summary>

```dts
&lpc_kcs {
    kcs1: kcs1@0 {
        status = "okay";
    };

    kcs2: kcs2@0 {
        status = "okay";
    };

    kcs3: kcs3@0 {
        status = "okay";
    };
};

&lpc_host {
    lpc_bpc: lpc_bpc@40 {
        nuvoton,monitor-ports = <0x80>;
        status = "okay";
    };
};
```
</details>

#### Quick check: KCS and POST codes

**HW setup:** a host connected to J_eSPI that writes port 0x80 during boot and talks IPMI over KCS.

```bash
# 1. KCS channels and the IPMI bridge
dmesg | grep -i 'IPMI client for channel'
ls -l /dev/ipmi-kcs*
systemctl status phosphor-ipmi-kcs@ipmi-kcs1 --no-pager

# 2. POST code capture (port 0x80)
ls -l /dev/npcm-bpc0
systemctl status lpcsnoop --no-pager

# 3. Power the host on, then watch POST codes change on D-Bus (Ctrl-C to stop)
busctl monitor xyz.openbmc_project.State.Boot.Raw

# 4. (Host OS) in-band IPMI over KCS
#    ipmitool -I open mc info
```

Reference output:
```text
npcm-kcs-bmc f0007000.kcs1: Initialised IPMI client for channel 1
npcm-kcs-bmc f0007000.kcs2: Initialised IPMI client for channel 2
npcm-kcs-bmc f0007000.kcs3: Initialised IPMI client for channel 3
root@evb-npcm845-stage:~# ls /dev/ipmi-kcs* /dev/npcm-bpc0
/dev/ipmi-kcs1  /dev/ipmi-kcs2  /dev/ipmi-kcs3  /dev/npcm-bpc0
root@evb-npcm845-stage:~# systemctl status phosphor-ipmi-kcs@ipmi-kcs1 --no-pager | head -3
* phosphor-ipmi-kcs@ipmi-kcs1.service - Phosphor IPMI KCS DBus Bridge
     Loaded: loaded (/usr/lib/systemd/system/phosphor-ipmi-kcs@.service; enabled; preset: enabled)
     Active: active (running) since ...
root@evb-npcm845-stage:~# systemctl status lpcsnoop --no-pager | head -3
* lpcsnoop.service - LPC Snoop Daemon
     Loaded: loaded (/usr/lib/systemd/system/lpcsnoop.service; enabled; preset: enabled)
     Active: active (running) since ...
```

**PASS:** three `ipmi-kcs` nodes; the KCS bridge service is active; host `ipmitool mc info` answers; POST codes
change while the host boots.

**Debug:**
- No POST codes → the host does not write port 0x80, or the host uses eSPI while the BMC pins are in LPC mode.
- KCS timeouts → the host I/O base address does not match the BMC KCS channel.

#### ESPI: detailed tests

Set up the BMC as an eSPI slave in U-Boot and check that the host can talk to it.

1. **Wiring.** Connect the host's eSPI signals to J_eSPI:

   | Signal | Use |
   |---|---|
   | eSPI_CLK, eSPI_CS_N, eSPI_RST_N | Clock, chip select, reset |
   | eSPI_IO0 – eSPI_IO3 | Data |
   | eSPI_ALERT_N | Optional. If you connect it, set the host's alert mode to match. |

   For 1.8 V or 1.0 V eSPI from an external supply, short only pin 2 of JP_ESPI_PWR.

2. **U-Boot DTS.** In U-Boot's `nuvoton-npcm845-evb.dts`, declare all four channels (peripheral, virtual wire,
   OOB, flash), then rebuild and flash U-Boot:
   ```dts
   &host_intf {
       type = "espi";
       channel-support = <0xf>;
   };
   ```

3. **Check.** Boot the BMC to U-Boot, then power on the host, and check these registers:

   | Register | Expected |
   |---|---|
   | ESPICFG bits 24–27 | All `1` (four channels supported) |
   | ESPIHINDP | `0x0001111f` |
   | MFSEL4 bit 8 | `1` (eSPI pins selected) |

   Then send eSPI requests from the host.

#### eSPI slave channels: detailed tests

Tests `espi_slave` (PLTRST_N monitor) and `espi_flash` (flash channel). On the BMC you get:

- `/dev/espi-pltrstn`: reports the host PLTRST_N level, one character per change: `1` = high, `0` = low,
  `U` = unknown (before the host's first configuration update, or after an eSPI reset).
- MTD device `npcm-espi-flash`: BMC RAM that holds the host's flash image. The host's flash read, write and erase
  requests over eSPI are served from it.

1. **Kernel config.** Add a `.cfg` fragment to the kernel bbappend. `CONFIG_NPCM_ESPI` is required by
   every channel; without it, `CONFIG_NPCM_ESPI_SLAVE=y` from `evb-npcm845-stage.cfg` is dropped.
   ```conf
   CONFIG_NPCM_ESPI=y
   CONFIG_NPCM_ESPI_SLAVE=y
   CONFIG_SPI_NPCM_FLASH=y
   ```

2. **DTS.** Enable the channels in `nuvoton-npcm845-evb.dts`. The flash channel needs reserved memory for the host
   image (64 MB here, as in the OBMF overlay `nuvoton-npcm845-evb-obmf.dtso`):
   ```dts
   &{/reserved-memory} {
           espi_flash_memory: espi_flash@10000000 {
                   reg = <0x0 0x10000000 0x0 0x4000000>;
                   no-map;
           };
   };

   &espi_slave {
           status = "okay";
   };

   &espi_flash {
           memory-region = <&espi_flash_memory>;
           status = "okay";
   };
   ```

3. **Test.** Boot the BMC, load the host image, then power on the host:
   ```bash
   grep npcm-espi-flash /proc/mtd         # find N for /dev/mtdN
   flashcp -v bios.bin /dev/mtdN          # load the host's flash image
   cat /dev/espi-pltrstn                  # prints 0 / 1 / U as PLTRST_N changes (Ctrl-C to stop)
   ```

**PASS:** `/dev/espi-pltrstn` goes from `0` to `1` when the host leaves reset, and the host boots from the image in
`npcm-espi-flash`.

**Debug:**
- No `/dev/espi-pltrstn` or no MTD device → `CONFIG_NPCM_ESPI` missing or node disabled
  (`ls /sys/bus/platform/devices/ | grep espi`).
- Only `U` → the host has not sent an eSPI configuration update.
- The host cannot read its flash → the host has not enabled the flash channel, or U-Boot did not set up eSPI (see
  [ESPI](#espi-detailed-tests)).

#### VWGPIO: detailed tests

The eSPI virtual wires appear as one GPIO chip, `ESPI_VW_GPIO`, with 176 lines. A host connected over
eSPI is needed to see them change.

| Lines | Direction | Registers |
|---|---|---|
| 0–63 | Slave to master (BMC drives, outputs) | `VWGPSM` |
| 64–127 | Master to slave (host drives, inputs) | `VWGPMS` |
| 128–175 | Master-to-slave system event wires (inputs) | `VWEVMS`, mapped with `nuvoton,vwevms-wire-map` |

1. **Kernel config.** `vw_gpio` is a child of `&espi`, so both are needed:
   ```conf
   CONFIG_NPCM_ESPI=y
   CONFIG_GPIO_NPCM_ESPI_VW=y
   ```

2. **DTS.** Enable `&vw_gpio` in `nuvoton-npcm845-evb.dts` and name the wires you use. Example with
   `VW_FM_BMC_READY_N` on line 12 and `VW_FM_BIOS_POST_CMPLT_N` on line 127:
   ```dts
   &vw_gpio {
           status = "okay";
           nuvoton,gpio-control-map = <1>;
           nuvoton,control-interrupt-map = <0>;
           nuvoton,index-en-map = <0x80000008>;
           nuvoton,vwgpms-wire-map = <0x80000000 0x00000000>;
           nuvoton,vwgpsm-wire-map = <0xFFFFFFFF 0xFFFFFFFF>;
           gpio-line-names =
                   "","","","","","","","",
                   "","","","","VW_FM_BMC_READY_N","","","",
                   "","","","","","","","",
                   "","","","","","","","",
                   "","","","","","","","",
                   "","","","","","","","",
                   "","","","","","","","",
                   "","","","","","","","",
                   "","","","","","","","",
                   "","","","","","","","",
                   "","","","","","","","",
                   "","","","","","","","",
                   "","","","","","","","",
                   "","","","","","","","",
                   "","","","","","","","",
                   "","","","","","","","VW_FM_BIOS_POST_CMPLT_N";
   };
   ```

3. **Test.** Find the chip with `gpiodetect` (label `ESPI_VW_GPIO`; `gpiochip9` here), then:
   ```bash
   gpioinfo 9
   gpioset 9 12=0         # drive a slave-to-master wire
   gpioset 9 12=1
   gpioget 9 124          # read a master-to-slave wire
   ```

Reference output (taken with an older kernel that had no system event lines, so it shows 128
lines; the current kernel shows 176):
```text
gpiochip9 - 128 lines:
        line   0:      unnamed       unused  output  active-high
        ...
        line  12: "VW_FM_BMC_READY_N" unused output active-high
        ...
        line  64:      unnamed       unused   input  active-high
        ...
        line 127: "VW_FM_BIOS_POST_CMPLT_N" "power-control" input active-high [used]
```
x86-power-control uses line 127; while the host boots it logs:
```text
event: FALLING EDGE offset: 127 timestamp: [   639.910727512]
event: RISING EDGE offset: 127 timestamp: [   648.730730100]
```

#### BIOS POST Code: detailed tests

The BMC captures the codes the BIOS writes to port 0x80 during host boot, in a FIFO.

**Linux test** (the default image already runs this as `lpcsnoop.service`):
```bash
snoopd -b 1 -d /dev/npcm-bpc0
```

**U-Boot test:**
```text
mw.b 0xf0007046 0x98
mw.b 0xf000704c 0x28
mw.b 0xf0007050 0x80
```
The three writes set up the port 0x80 capture. Power on the host, then read the last code:
```text
md.b 0xf000704a 1
```

#### eSPI MMBI: detailed tests

MMBI v0.7 and v1.0 are not wire compatible (descriptor, pointer and packet header formats
changed), so use the driver that matches the host BIOS. v1.0 (DSP0282) comes from
`0031-soc-nuvoton-add-mmbi-v1.0.patch` in `meta-oks-npcm845/recipes-kernel/linux/`. On the EVB kernel (`4a85dbd`) its `drivers/soc/nuvoton/Makefile` hunk needs a context fix
(the `npcm-espi.o` line differs); the driver itself applies cleanly. Only one of the two `mmbi` nodes can be
enabled.
```dts
#include <dt-bindings/mmbi/protocols.h>

/ {
        reserved-memory {
                espi_mmbi_memory: mmbi@c0008000 {
                        reg = <0x0 0xc0008000 0x0 0x1000>;   /* at most 4 KiB */
                        no-map;
                };
        };

        mmbi: mmbi@c0001000 {
                compatible = "nuvoton,npcm845-espi-mmbi-v1";
                reg = <0x0 0xc0001000 0x0 0x800>;          /* SHM registers */
                interrupts = <GIC_SPI 11 IRQ_TYPE_LEVEL_HIGH>;
                memory-region = <&espi_mmbi_memory>;
                nuvoton,espi = <&espi>;
                use-interrupt;                              /* or poll-interval-ms = <50>; */
                status = "okay";
                instance@0 {
                        protocols = /bits/ 8 <MMBI_PROTOCOL_IPMI>;
                };
        };
};
```
- `instance@0` / `protocols` is required: without it the probe fails with `mmbi protocol : no instance found`.
  One character device is created per protocol, `/dev/mmbi2_0_<name>` with `<name>` = `ipmi`, `seamless`,
  `ras_offload`, `mctp` or `nm` (`MMBI_PROTOCOL_*` in `dt-bindings/mmbi/protocols.h`, up to 5 protocols).
- The memory window is split in half: B2H (descriptor, host status, BMC-to-host ring), then H2B.
- Without `use-interrupt` the driver polls every `poll-interval-ms` (default 50, at most 1000).
- Kernel config: `CONFIG_NPCM_ESPI=y`, `CONFIG_NPCM_ESPI_MMBI_V1=y`.
- Check: `dmesg | grep -i mmbi` shows `npcm MMBI v1.0 driver loaded successfully`, and `ls /dev/mmbi2_*` lists one
  node per protocol.

### 1.18 JTAG Master (JTM)

The NPCM845 has two JTAG masters (JTM1, JTM2). They drive JTAG devices such as a CPLD; `loadsvf` plays SVF files
through `/dev/jtagN`. On the EVB, JTM1 reaches the J_JTAGM header or the onboard CPLD.

| Function | DTS node | Kernel config | Test |
|---|---|---|---|
| JTAG master (`/dev/jtagN`) | `&jtm1` (`jm1_pins`, GPIO136–140), `&jtm2` (`jm2_pins`); `nuvoton,npcm845-jtm` | `CONFIG_NPCM8XX_JTAG_MASTER` | [Quick check](#quick-check-jtag-master) |
| JTM as an SPI controller (alternative) | same node | `CONFIG_SPI_NPCM_JTM` | — |

- **Linux drivers:**
  - JTAG master (`/dev/jtagN`): `drivers/misc/npcm8xx-jtag-master.c`
  - JTM as an SPI controller (alternative): `drivers/spi/spi-npcm-jtm.c` (added by
    `linux-nuvoton/0012-add-jtm-spi-driver.patch`)
- **U-Boot:** no JTAG driver.
- **Routing to the CPLD (EVB):** drive GPIO70 high. GPIO70 is also FANIN6: tach input 6 stops while the routing
  is active.
- **CPLD files** (in `meta-nuvoton-obmc/meta-evb-npcm845/recipes-evb-npcm845/loadsvf/files/`, installed in the image):

  | File | Use |
  |---|---|
  | [arbelevb_readid.svf](https://github.com/Nuvoton-Israel/openbmc/tree/npcm-master/meta-nuvoton-obmc/meta-evb-npcm845/recipes-evb-npcm845/loadsvf/files/arbelevb_readid.svf) | Read and check the CPLD ID |
  | [arbelevb_cpld.svf](https://github.com/Nuvoton-Israel/openbmc/tree/npcm-master/meta-nuvoton-obmc/meta-evb-npcm845/recipes-evb-npcm845/loadsvf/files/arbelevb_cpld.svf) | CPLD image |
  | [Arbel_EVB_CPLD_X02_siox_loopback.svf](https://github.com/Nuvoton-Israel/openbmc/tree/npcm-master/meta-nuvoton-obmc/meta-evb-npcm845/recipes-evb-npcm845/loadsvf/files/Arbel_EVB_CPLD_X02_siox_loopback.svf) | CPLD image with the SIOX loopback (for [SGPIO](#siox-linux-test)) |

#### Setup: JTAG Master

1. **DTS.** The pins come from the SoC dtsi; enable the master you wired:
   ```dts
   &jtm1 {
           status = "okay";
   };
   ```
2. **Kernel config** (choose one driver per node):
   ```conf
   CONFIG_NPCM8XX_JTAG_MASTER=y
   ```
   For the SPI mode, use `CONFIG_SPI_NPCM_JTM=y` instead; the layer has it as `spi_jtm.cfg` (commented out in
   the kernel bbappend).
3. **User space:** `loadsvf` and the SVF files come from the layer's `loadsvf` recipe.

<details><summary>Example: EVB DTS (<code>nuvoton-npcm845-evb.dts</code>)</summary>

```dts
&jtm1 {
    status = "okay";
};
```
</details>

#### Quick check: JTAG Master

**HW setup:** none for the onboard CPLD.

```bash
# 1. Device
ls -l /dev/jtag0

# 2. Route JTM1 to the CPLD: GPIO70 = gpiochip2 line 6 (--mode=signal keeps it driven)
gpioset --mode=signal gpiochip2 6=1 &

# 3. Read the CPLD ID, then program it
loadsvf -d /dev/jtag0 -s arbelevb_readid.svf
loadsvf -d /dev/jtag0 -s arbelevb_cpld.svf

# 4. Release the routing GPIO
kill %1
```

Reference output (no error means the ID matched):
```text
root@evb-npcm845-stage:~# ls -l /dev/jtag0
crw-------    1 root     root       10, 262 ... /dev/jtag0
root@evb-npcm845-stage:~# loadsvf -d /dev/jtag0 -s arbelevb_readid.svf
loading time is 0 ms
```

**PASS:** `/dev/jtag0` exists; the read-ID SVF finishes without an error; after programming, the three LEDs near SW1
(blue, yellow, red) turn on.

**Debug:**
- `TDO mismatch` → the routing GPIO is not set, the wrong SVF file, or TCK too fast.
- No `/dev/jtag0` → `jtm1` not bound (`dmesg | grep -i jtag`).

#### JTAG Master Linux test: program the onboard CPLD

1. **Route JTM1 to the CPLD** with GPIO70 high, using libgpiod:
   ```bash
   gpioset --mode=signal gpiochip2 6=1 &
   ```
   or sysfs (GPIO numbers are dynamic, so add the bank-0 base, normally 512):
   ```bash
   echo $((512+70)) > /sys/class/gpio/export
   echo out > /sys/class/gpio/gpio$((512+70))/direction
   echo 1 > /sys/class/gpio/gpio$((512+70))/value
   ```
2. **Read the CPLD ID.** No error means the ID is correct:
   ```bash
   loadsvf -d /dev/jtag0 -s arbelevb_readid.svf
   ```
3. **Program the CPLD** with one of the images:
   ```bash
   loadsvf -d /dev/jtag0 -s arbelevb_cpld.svf
   loadsvf -d /dev/jtag0 -s Arbel_EVB_CPLD_X02_siox_loopback.svf
   ```
   After programming, the three LEDs near SW1 turn on.

### 1.19 RNG / TRNG

The NPCM845 has a hardware random number generator, exposed as `/dev/hwrng`. A second RNG inside the TIP can be
used instead.

| Function | DTS node | Kernel config | Test |
|---|---|---|---|
| RNG | `&rng` (`nuvoton,npcm845-rng`) | `CONFIG_HW_RANDOM`, `CONFIG_HW_RANDOM_NPCM` | [Quick check](#quick-check-rng) |
| TIP RNG | `&rng_tip` (`nuvoton,npcm845-rng-tip`) | `CONFIG_NPCM_TIP_RNG` | — |

- **Linux drivers:**
  - RNG: `drivers/char/hw_random/npcm-rng.c`
  - TIP RNG: `drivers/soc/nuvoton/npcm-tip-rng.c`
- **U-Boot:** `drivers/rng/npcm_rng.c` (command `rng`).

#### Setup: RNG

1. **DTS:**
   ```dts
   &rng {
           status = "okay";
   };
   ```
2. **Kernel config:**
   ```conf
   CONFIG_HW_RANDOM=y
   CONFIG_HW_RANDOM_NPCM=y
   ```
3. **U-Boot config:** `CONFIG_RNG_NPCM=y`, `CONFIG_CMD_RNG=y`.

<details><summary>Example: EVB DTS (<code>nuvoton-npcm845-evb.dts</code>)</summary>

```dts
&rng {
    status = "okay";
};
```
</details>

#### Quick check: RNG

**HW setup:** none.

```bash
cat /sys/class/misc/hw_random/rng_current
dd if=/dev/hwrng bs=1k count=64 of=/tmp/rng.bin
hexdump -C /tmp/rng.bin | head -3
echo "in=$(stat -c %s /tmp/rng.bin) gz=$(gzip -c /tmp/rng.bin | wc -c)"   # gz should not be smaller
```

Reference output (random data does not compress, so `gz` is slightly larger than `in`):
```text
root@evb-npcm845-stage:~# cat /sys/class/misc/hw_random/rng_current
f000b000.rng
root@evb-npcm845-stage:~# dd if=/dev/hwrng bs=1k count=64 of=/tmp/rng.bin
64+0 records in
64+0 records out
65536 bytes (64.0KB) copied, 0.044806 seconds, 1.4MB/s
in=65536 gz=65594
```

**PASS:** `rng_current` is `f000b000.rng`; 64 KB read without an error; the compressed size is at least about 99 % of
the input.

**Debug:**
- The read blocks or fails → RNG clock or reset.
- Repeated patterns → stop and report (hardware issue).

#### RNG: detailed tests

**Linux:** the quick check above is the full test.

**U-Boot:** the `rng` command prints random bytes:
```text
rng
```

### 1.20 Crypto (AES / SHA)

The NPCM845 has AES and SHA hardware engines. U-Boot uses them at boot (FIT image hashing). Linux uses them through
the kernel crypto API once their nodes are enabled.

| Function | DTS node | Kernel config | Test |
|---|---|---|---|
| AES | `&aes` (`nuvoton,npcm845-aes`) | `CONFIG_CRYPTO_DEV_NPCM`, `CONFIG_CRYPTO_DEV_NPCM_AES` | [AES](#aes-linux-test) |
| SHA | `&sha` (`nuvoton,npcm845-sha`) | `CONFIG_CRYPTO_DEV_NPCM`, `CONFIG_CRYPTO_DEV_NPCM_SHA` | [SHA](#sha-linux-test) |

- **Linux drivers:**
  - AES: `drivers/crypto/npcm/npcm_aes.c`
  - SHA: `drivers/crypto/npcm/npcm_sha.c`
- **U-Boot:** `drivers/crypto/nuvoton/npcm_aes.c`, `drivers/crypto/nuvoton/npcm_sha.c` (commands `aes_otp`, `hash`).
  `aes_otp` uses a key stored in the OTP ([1.21 OTP](#121-otp)).

#### Setup: Crypto

1. **DTS.** The nodes are in the SoC dtsi with `status = "disabled"`; enable them:
   ```dts
   &aes {
           status = "okay";
   };

   &sha {
           status = "okay";
   };
   ```
2. **Kernel config.** `CONFIG_CRYPTO_TEST=m` builds `tcrypt.ko` for the speed tests:
   ```conf
   CONFIG_CRYPTO_DEV_NPCM=y
   CONFIG_CRYPTO_DEV_NPCM_AES=y
   CONFIG_CRYPTO_DEV_NPCM_SHA=y
   CONFIG_CRYPTO_TEST=m
   ```
3. **U-Boot config:** `CONFIG_NPCM_AES=y` (selects `CONFIG_NPCM_OTP`), `CONFIG_NPCM_SHA=y`, `CONFIG_SHA_HW_ACCEL=y`,
   `CONFIG_CMD_AES=y`, `CONFIG_CMD_HASH=y`.

<details><summary>SoC DTS: <code>nuvoton-common-npcm8xx.dtsi</code></summary>

```dts
aes: aes@f0858000 {
    compatible = "nuvoton,npcm845-aes";
    reg = <0x0 0xf0858000 0x0 0x1000>,
    <0x0 0xf0851000 0x0 0x1000>;
    status = "disabled";
    clocks = <&clk NPCM8XX_CLK_AHB>;
    clock-names = "clk_ahb";
};

sha:sha@f085a000 {
    compatible = "nuvoton,npcm845-sha";
    reg = <0x0 0xf085a000 0x0 0x1000>;
    status = "disabled";
    clocks = <&clk NPCM8XX_CLK_AHB>;
    clock-names = "clk_ahb";
};
```
</details>

#### Quick check: Crypto

**HW setup:** none. AES/SHA need the DTS change above.

```bash
# 1. Nuvoton drivers registered? (prints nothing until `&aes`/`&sha` are enabled)
grep -A3 -iE 'nuvoton|npcm' /proc/crypto | grep -E 'name|driver'

# 2. Speed tests (after enabling &aes and &sha and building tcrypt.ko)
insmod ./tcrypt.ko mode=500 2>&1 | head -5     # AES (ECB/CBC)
insmod ./tcrypt.ko mode=403 2>&1 | head -5     # SHA-1 (404 SHA-256, 405 SHA-384, 406 SHA-512)
dmesg | grep -E 'testing speed of async'
```

Reference output (the driver name in each header shows the hardware engine is used):
```text
testing speed of async ecb(aes) (Nuvoton-ecb-aes) encryption
tcrypt: test 0 (128 bit key, 16 byte blocks): 1 operation in 6948 cycles (16 bytes)
...
testing speed of async sha1 (nuvoton_sha)
tcrypt: test  0 (   16 byte blocks,   16 bytes per update,   1 updates):    782 cycles/operation,   48 cycles/byte
```
By default, `/proc/crypto` has only software drivers such as `aes-generic` and `sha256-generic`. U-Boot
still uses the engines: its boot log prints `AES: NPCM AES module bind OK`, `SHA: NPCM SHA module bind OK` and
`Verifying Hash Integrity ... sha256 using BMC HW accelerator`.

**PASS:** with the nodes enabled, `/proc/crypto` lists the Nuvoton drivers and `tcrypt` runs without failures.

**Debug:**
- Nothing in `/proc/crypto` → the nodes are still disabled.
- `tcrypt` self-test failures → report them with `dmesg`.

#### AES Linux test

1. Enable `&aes` in the DTS and add `CONFIG_CRYPTO_TEST=m` to the kernel config; copy `tcrypt.ko` to the EVB.
2. Run the AES speed test:
   ```bash
   insmod ./tcrypt.ko mode=500
   ```

<details><summary>Example output (Nuvoton-ecb-aes / Nuvoton-cbc-aes)</summary>

```text
tcrypt:
testing speed of async ecb(aes) (Nuvoton-ecb-aes) encryption
tcrypt: test 0 (128 bit key, 16 byte blocks): 1 operation in 6948 cycles (16 bytes)
...
tcrypt: test 20 (256 bit key, 4096 byte blocks): 1 operation in 35507 cycles (4096 bytes)
tcrypt:
testing speed of async ecb(aes) (Nuvoton-ecb-aes) decryption
tcrypt: test 0 (128 bit key, 16 byte blocks): 1 operation in 6700 cycles (16 bytes)
...
tcrypt: test 20 (256 bit key, 4096 byte blocks): 1 operation in 35526 cycles (4096 bytes)
tcrypt:
testing speed of async cbc(aes) (Nuvoton-cbc-aes) encryption
tcrypt: test 0 (128 bit key, 16 byte blocks): 1 operation in 7930 cycles (16 bytes)
...
tcrypt: test 20 (256 bit key, 4096 byte blocks): 1 operation in 35657 cycles (4096 bytes)
tcrypt:
testing speed of async cbc(aes) (Nuvoton-cbc-aes) decryption
tcrypt: test 0 (128 bit key, 16 byte blocks): 1 operation in 6765 cycles (16 bytes)
...
tcrypt: test 20 (256 bit key, 4096 byte blocks): 1 operation in 35615 cycles (4096 bytes)
```

</details>

**PASS:** every header names a `Nuvoton-…-aes` driver, not a software one.

#### AES U-Boot test

Encrypt 16 bytes with the OTP key, then decrypt them; `md.b 600050 10` shows the original data (`33` bytes) again:
```text
mw.b 600000 11 20
mw.b 600020 22 10
mw.b 600030 33 10
mw.b 600040 00 10
aes_otp enc 0 600020 600030 600040 10
md.b 600040 10
mw.b 600050 00 10
aes_otp dec 0 600020 600040 600050 10
md.b 600050 10
```

#### SHA Linux test

1. Enable `&sha` in the DTS and add `CONFIG_CRYPTO_TEST=m`; copy `tcrypt.ko` to the EVB.
2. Run the SHA speed test (mode 403 = SHA-1, 404 = SHA-256, 405 = SHA-384, 406 = SHA-512):
   ```bash
   insmod ./tcrypt.ko mode=403
   ```

<details><summary>Example output (nuvoton_sha)</summary>

```text
testing speed of async sha1 (nuvoton_sha)
tcrypt: test  0 (   16 byte blocks,   16 bytes per update,   1 updates):    782 cycles/operation,   48 cycles/byte
tcrypt: test  1 (   64 byte blocks,   16 bytes per update,   4 updates):   1855 cycles/operation,   28 cycles/byte
tcrypt: test  2 (   64 byte blocks,   64 bytes per update,   1 updates):   1422 cycles/operation,   22 cycles/byte
tcrypt: test  3 (  256 byte blocks,   16 bytes per update,  16 updates):   5309 cycles/operation,   20 cycles/byte
tcrypt: test  4 (  256 byte blocks,   64 bytes per update,   4 updates):   3796 cycles/operation,   14 cycles/byte
tcrypt: test  5 (  256 byte blocks,  256 bytes per update,   1 updates):   2567 cycles/operation,   10 cycles/byte
tcrypt: test  6 ( 1024 byte blocks,   16 bytes per update,  64 updates):  19218 cycles/operation,   18 cycles/byte
tcrypt: test  7 ( 1024 byte blocks,  256 bytes per update,   4 updates):   8368 cycles/operation,    8 cycles/byte
tcrypt: test  8 ( 1024 byte blocks, 1024 bytes per update,   1 updates):   7151 cycles/operation,    6 cycles/byte
tcrypt: test  9 ( 2048 byte blocks,   16 bytes per update, 128 updates):  37773 cycles/operation,   18 cycles/byte
tcrypt: test 10 ( 2048 byte blocks,  256 bytes per update,   8 updates):  16093 cycles/operation,    7 cycles/byte
tcrypt: test 11 ( 2048 byte blocks, 1024 bytes per update,   2 updates):  13659 cycles/operation,    6 cycles/byte
tcrypt: test 12 ( 2048 byte blocks, 2048 bytes per update,   1 updates):  13226 cycles/operation,    6 cycles/byte
tcrypt: test 13 ( 4096 byte blocks,   16 bytes per update, 256 updates):  76011 cycles/operation,   18 cycles/byte
tcrypt: test 14 ( 4096 byte blocks,  256 bytes per update,  16 updates):  31500 cycles/operation,    7 cycles/byte
tcrypt: test 15 ( 4096 byte blocks, 1024 bytes per update,   4 updates):  26636 cycles/operation,    6 cycles/byte
tcrypt: test 16 ( 4096 byte blocks, 4096 bytes per update,   1 updates):  25436 cycles/operation,    6 cycles/byte
tcrypt: test 17 ( 8192 byte blocks,   16 bytes per update, 512 updates): 275240 cycles/operation,   33 cycles/byte
tcrypt: test 18 ( 8192 byte blocks,  256 bytes per update,  32 updates):  62349 cycles/operation,    7 cycles/byte
tcrypt: test 19 ( 8192 byte blocks, 1024 bytes per update,   8 updates):  52646 cycles/operation,    6 cycles/byte
tcrypt: test 20 ( 8192 byte blocks, 4096 bytes per update,   2 updates):  50230 cycles/operation,    6 cycles/byte
tcrypt: test 21 ( 8192 byte blocks, 8192 bytes per update,   1 updates):  50190 cycles/operation,    6 cycles/byte
```

</details>

**PASS:** the header shows `nuvoton_sha`.

#### SHA U-Boot test
```text
hash sha256 600040 10
```

### 1.21 OTP

The NPCM845 has an OTP (fuse) array for keys and settings, for example the secure-boot public keys and the AES key used
by `aes_otp`. Linux has no driver for it; read it from U-Boot.

| Function | DTS node | Kernel config | Test |
|---|---|---|---|
| OTP | `fuse` (`nuvoton,npcm845-fuse`) | — | [Quick check](#quick-check-otp) (U-Boot) |

- **Linux driver:** ❌ none (`CONFIG_NPCM750_OTP` matches only `nuvoton,npcm750-otp`)
- **U-Boot:** `drivers/misc/npcm_otp.c` (command `fuse`). U-Boot's OTP node is `nuvoton,npcm845-otp` in
  `arch/arm/dts/nuvoton-npcm8xx-u-boot.dtsi`.

> [!CAUTION]
> Never run `fuse prog` on a shared EVB: OTP writes are permanent.

#### Setup: OTP

1. **DTS:** nothing to set. U-Boot's OTP node comes from `nuvoton-npcm8xx-u-boot.dtsi`.
2. **U-Boot config:** `CONFIG_NPCM_OTP=y` (also selected by `CONFIG_NPCM_AES`), `CONFIG_CMD_FUSE=y`.

#### Quick check: OTP

**HW setup:** none. Run in U-Boot; read the first 64 bytes of OTP bank 0:
```text
fuse read 0 0 64
```
- Arguments: `fuse read <bank> <offset> [count]`. On NPCM8xx there is only bank 0 (8192 bytes), and with
  `CONFIG_NPCM_OTP` the offset and count are in **bytes**. Numbers without `0x` are decimal.
- The output prints 16 bytes per line, each line starting with `Byte <offset>:`.

Reference output (the values depend on what is fused into each chip):
```text
Reading bank 0:

Byte 0x0000: 00 00 98 04 00 00 98 04 00 00 98 04 00 00 00 00
Byte 0x0010: 00 00 20 3e 00 00 20 3e 00 00 20 3e 00 00 00 55
Byte 0x0020: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
Byte 0x0030: 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00
```

**PASS:** `fuse read` prints 64 bytes without an error.

### 1.22 Thermal (TMPS)

The NPCM845 temperature sensor module (TMPS) has two internal sensors. With thermal zones in the DTS they appear as
`thermal_zone0` and `thermal_zone1`.

| Function | DTS node | Kernel config | Test |
|---|---|---|---|
| Temperature sensors | `&tmps` (`nuvoton,npcm845-thermal`) | `CONFIG_THERMAL`, `CONFIG_NPCM_THERMAL` | [Quick check](#quick-check-thermal) |
| Thermal zones | `thermal-zones` (`cpu0-thermal`, `cpu1-thermal`) | `CONFIG_THERMAL_OF` | [Quick check](#quick-check-thermal) |

- **Linux driver:** `drivers/thermal/npcm_thermal.c`
- **U-Boot:** no thermal driver.
- **Conversion** (datasheet): T(°C) = 0.63 × (509 − X) + 50, where X is the 10-bit sensor output.

#### Setup: thermal

1. **DTS.** `tmps` and the two zones (passive trip at 90 °C) are defined in `nuvoton-common-npcm8xx.dtsi`; the
   board DTS only enables the sensor. Change a trip point by overriding it:
   ```dts
   &tmps {
           status = "okay";
   };

   &cpu0_alert0 {
           temperature = <85000>;      /* optional: passive trip at 85 °C */
   };
   ```
2. **Kernel config:**
   ```conf
   CONFIG_THERMAL=y
   CONFIG_THERMAL_OF=y
   CONFIG_NPCM_THERMAL=y
   ```

<details><summary>Example: EVB DTS (<code>nuvoton-npcm845-evb.dts</code>)</summary>

```dts
&tmps {
    status = "okay";
};
```
</details>

#### Quick check: thermal

**HW setup:** none.

```bash
# 1. Probe messages
dmesg | grep -i npcm_thermal

# 2. Both zones, their names and the passive trip point
for z in /sys/class/thermal/thermal_zone*; do
  echo "$(basename $z) type=$(cat $z/type) temp=$(cat $z/temp) trip0=$(cat $z/trip_point_0_temp 2>/dev/null)"
done

# 3. Under load the temperature should rise (Ctrl-C to stop)
while true; do cat /sys/class/thermal/thermal_zone0/temp; sleep 2; done
```

Reference output:
```text
npcm_thermal f0188000.tmps: Didn't find nuvoton,npcm845-rst, cpu throttling disabled
npcm_thermal f0188000.tmps: Overheat interrupt not available
npcm_thermal_probe Done
thermal_zone0 type=cpu0-thermal temp=... trip0=90000
thermal_zone1 type=cpu1-thermal temp=... trip0=90000
```
The first line appears because the DTS has no `nuvoton,npcm845-rst` node, so CPU throttling stays off. The second
appears because no critical trip is defined. Both are expected.

**PASS:** both zones report a plausible die temperature (millidegrees C, typically 30000–70000 on an idle EVB) that
rises under load (for example `dhrystone` or `memtester`).

**Debug:** a constant or negative value → the driver is not bound (`dmesg | grep npcm_thermal`).

#### TMPS: detailed tests

**Linux:** read both sensors (millidegrees C):
```bash
cat /sys/class/thermal/thermal_zone0/temp
cat /sys/class/thermal/thermal_zone1/temp
```

### 1.23 VGA / KVM (VCD, ECE)

The BMC is the host's graphics device over PCIe. The VCD captures the host screen and the ECE compresses it for KVM
(`obmc-ikvm`, Web UI). The EVB also has a VGA output port.

| Function | DTS node | Kernel config | Test |
|---|---|---|---|
| Video capture (VCD) | `&vcd` (`nuvoton,npcm845-vcd`) | `CONFIG_VIDEO_NPCM_VCD_ECE` | [Quick check](#quick-check-vga--kvm) |
| Video compression (ECE) | `&ece` (`nuvoton,npcm845-ece`) | same | [Quick check](#quick-check-vga--kvm) |
| KVM service | — | — | [KVM test](#vga-output) |
| VGA output port | — | — | [VGA output](#vga-output) |

- **Linux drivers:**
  - Video capture (VCD): `drivers/media/platform/nuvoton/npcm-video.c`, V4L2 `/dev/video0`
  - Video compression (ECE): same driver
  - KVM service: `obmc-ikvm` (user space)
  - VGA output port: — (hardware)
- **U-Boot:** no VCD/ECE driver.
- The older `drivers/misc/npcm750_vcd.c` / `npcm750_ece.c` (`CONFIG_NPCM750_VCD`, `CONFIG_NPCM750_ECE`,
  `enable-legacy-kvm.cfg`) conflict with the V4L2 driver: enable only one.

#### Setup: VGA / KVM

1. **DTS:**
   ```dts
   &vcd {
           status = "okay";
   };

   &ece {
           status = "okay";
   };
   ```
2. **Kernel config.** The driver allocates its frame buffers from CMA. The layer's `enable-v4l2-kvm.cfg`
   (`meta-nuvoton-obmc/meta-common/recipes-kernel/linux/linux-nuvoton/`) has the full set:
   ```conf
   CONFIG_CMA=y
   CONFIG_DMA_CMA=y
   CONFIG_CMA_SIZE_MBYTES=32
   CONFIG_MEDIA_SUPPORT=y
   CONFIG_VIDEO_DEV=y
   CONFIG_MEDIA_PLATFORM_SUPPORT=y
   CONFIG_V4L_PLATFORM_DRIVERS=y
   CONFIG_VIDEO_NPCM_VCD_ECE=y
   ```
3. **User space:** `obmc-ikvm` (in the image by default) streams `/dev/video0` to the Web UI and VNC.

<details><summary>Example: EVB DTS (<code>nuvoton-npcm845-evb.dts</code>)</summary>

```dts
&vcd {
    status = "okay";
};

&ece {
    status = "okay";
};
```
</details>

#### Quick check: VGA / KVM

**HW setup:** the EVB in a host PC's PCIe slot; a monitor on the EVB VGA port; for KVM keyboard and mouse, a USB
cable from the host to J_USB1_DEV.

```bash
ls /dev/video*
dmesg | grep -iE 'npcm-video'
systemctl list-units '*ikvm*' --no-pager --no-legend
```

Reference output:
```text
root@evb-npcm845-stage:~# ls /dev/video*
/dev/video0
root@evb-npcm845-stage:~# dmesg | grep -iE 'npcm-video'
npcm-video f0810000.vcd: Support HEXTILE pixel format
npcm-video f0810000.vcd: NPCM video driver probed
root@evb-npcm845-stage:~# systemctl list-units '*ikvm*' --no-pager --no-legend
  obmc-ikvm.service loaded active running OpenBMC ipKVM daemon
```

**PASS:** the host OS screen appears on the VGA port and on the Web UI KVM page; keyboard and mouse input from the
KVM page reach the host.

**Debug:**
- No `/dev/video0` → `vcd`/`ece` not probed.
- Black KVM page → the host is not using the BMC graphics device, or it is still in POST.
- No input → the USB cable is not on J_USB1_DEV.

#### VGA output

1. Install the EVB in the host PC's PCIe slot.
2. Power on the EVB and wait until it has left the bootblock.
3. Power on the host. When it reaches the OS, the OS screen appears on the EVB VGA port.

#### VGA Linux test: KVM

1. Connect the EVB to the motherboard through PCIe, and a USB cable from the motherboard to J_USB1_DEV.
2. Put your workstation on the same network as the EVB, open `https://<bmc-ip>` and log in as `root` / `0penBmc`.
3. Go to the **KVM** page and power on the motherboard. The host video appears in the Web UI.

Instead of the Web UI you can use [RealVNC Viewer](https://www.realvnc.com/en/connect/download/viewer/) with these
expert settings:
```text
Quality: Custom
PreferredEncoding: Hextile
ColorLevel: rgb565
PointerEventInterval: 30
```

**Performance** (host OS Windows Server 2016, playing a video):

| Host resolution | RealVNC Viewer (average FPS) | Web UI, noVNC (average FPS) |
|---|---|---|
| 1024 × 768 | 41 | 26 |
| 1280 × 1024 | 40 | 17 |
| 1600 × 1200 | 21 | 11 |

### 1.24 PCIe Root Complex

The BMC's PCIe root complex controls PCIe devices attached to it (on the EVB, the J_PCIE_RC header).

| Function | DTS node | Kernel config | Test |
|---|---|---|---|
| PCIe root complex | `&pcie` (`nuvoton,npcm845-pcie`) | `CONFIG_PCI`, `CONFIG_PCIE_NPCM` | [Quick check](#quick-check-pcie-rc) |

- **Linux driver:** `drivers/pci/controller/pcie-npcm.c`
- **U-Boot:** `drivers/pci/pcie-npcm.c` (`CONFIG_PCIE_NPCM`).
- **Tools:** `lspci` comes from `pciutils`.

#### Setup: PCIe RC

1. **DTS.** The node has no `status` in the SoC dtsi, so it is enabled. Add the inbound window (`dma-ranges`) for
   devices that DMA to BMC memory, and the GPIO that resets the endpoint:
   ```dts
   &pcie {
           dma-ranges = <0x02000000 0 0x00000000 0x0 0x00000000 0 0x40000000>;
           npcm-pci-ep-rst = <&gpio3 24 1>;        /* GPIO120 */
           status = "okay";
   };
   ```
2. **Kernel config:**
   ```conf
   CONFIG_PCI=y
   CONFIG_PCIE_NPCM=y
   ```
3. **U-Boot config:** `CONFIG_PCI=y` and `CONFIG_PCIE_NPCM=y` (`CONFIG_PCIE_NPCM` is inside `if PCI`, so it needs
   both). The EVB sets them in `recipes-bsp/u-boot/u-boot-nuvoton/evb-npcm845.cfg`.

<details><summary>Example: EVB DTS (<code>nuvoton-npcm845-evb.dts</code>)</summary>

```dts
&pcie {
    /* used for e1000e PCI -> AXI window opening */
    dma-ranges = <0x02000000 0 0x00000000 0x0 0x00000000 0 0x40000000>;
    npcm-pci-ep-rst = <&gpio3 24 1>;
    status = "okay";
};
```
</details>

#### Quick check: PCIe RC

**HW setup:** a PCIe endpoint in J_PCIE_RC. Power the endpoint first, then the EVB.

```bash
dmesg | grep -iE 'pcie_npcm|pci_bus|NO LINK'
lspci
```

Reference output (no endpoint attached, so `lspci` is empty and config reads report `NO LINK`):
```text
pcie_npcm e1000000.pcie: host bridge /ahb/pcie@e1000000 ranges:
pcie_npcm e1000000.pcie:       IO 0x00e9000000..0x00e9ffffff -> 0x00e9000000
pcie_npcm e1000000.pcie:      MEM 0x00ea000000..0x00edffffff -> 0x00ea000000
pcie_npcm e1000000.pcie:   IB MEM 0x0000000000..0x003fffffff -> 0x0000000000
pcie_npcm e1000000.pcie: PCI host bridge to bus 0000:00
pci_bus 0000:00: root bus resource [bus 00-0f]
npcm_pcie_rc_config_read - NO LINK
```

**PASS:** `lspci` lists the bridge and the endpoint; the endpoint's BAR can be read with `devmem`.

**Debug:** `NO LINK` with a card fitted → the link did not train: the endpoint was not powered before the BMC, the
card is not seated, or the reset (GPIO120) is held.

#### PCIE RC Linux test (with a Poleg EVB as the endpoint)

1. Insert a Poleg EVB into J_PCIE_RC. Power it up first, then the Arbel EVB.
2. Find the device:
   ```bash
   lspci
   ```
   Expected output (`02:01.0` is the Poleg EVB):
   ```text
   00:00.0 PCI bridge: PLDA Device 1111 (rev 01)
   01:00.0 PCI bridge: PLDA PCI Express Bridge (rev 02)
   02:00.0 VGA compatible controller: Matrox Electronics Systems Ltd. Integrated Matrox G200eW3 Graphics Controller (rev 04)
   02:01.0 Unassigned class [ff00]: Winbond Electronics Corp Device 0750 (rev 04)
   ```
3. Enable it and dump its configuration space:
   ```bash
   echo 1 > /sys/bus/pci/devices/0000:02:01.0/enable
   lspci -v -s 02:01.0 -xxx
   ```
   Expected output (start):
   ```text
   02:01.0 Unassigned class [ff00]: Winbond Electronics Corp Device 0750 (rev 04)
           Subsystem: Winbond Electronics Corp Device 0750
           Flags: slow devsel
           Memory at eb810000 (32-bit, non-prefetchable) [size=32K]
           Capabilities: [78] Power Management version 1
   00: 50 10 50 07 02 00 90 84 04 00 00 ff 00 00 00 00
   10: 00 00 81 eb 00 00 00 00 00 00 00 00 00 00 00 00
   ...
   ```
   The `Unable to load libkmod resources` warning from `lspci` is harmless.
4. Read the device memory at the BAR address (`0xeb810000` here):
   ```bash
   devmem 0xeb810000 32
   ```
   Expected output: a value such as `0x171BDE9B`.

### 1.25 Memory ECC (EDAC) and DDR test

The DDR memory controller can correct single-bit errors and detect double-bit errors (ECC). The EDAC driver reports
them, but only when ECC is enabled in the bootblock.

| Function | DTS node | Kernel config | Test |
|---|---|---|---|
| ECC reporting | `&mc` (`nuvoton,npcm845-memory-controller`) | `CONFIG_EDAC`, `CONFIG_EDAC_NPCM` | [Quick check](#quick-check-edac) |
| Error injection (debugfs) | — | `CONFIG_EDAC_DEBUG`, `CONFIG_DEBUG_FS` | [EDAC tests](#edac-linux-test-error-injection) |
| DDR read/write test | — | — | [U-Boot memory test](#edac-u-boot-test-memory-test-mtest) |
| DDR training sweeps | bootblock header | — | [DDR debug sweeps](#bootblock-ddr-debug-sweeps) |

- **Linux drivers:**
  - ECC reporting: `drivers/edac/npcm_edac.c`
  - Error injection (debugfs): same driver
  - DDR read/write test: U-Boot `mtest`
  - DDR training sweeps: bootblock
- **U-Boot:** no EDAC driver; `mtest` (`CONFIG_CMD_MEMTEST=y`) tests DRAM before Linux runs.
- **Bootblock:** trains the DDR at power-on. Debug sweeps print the pass window of each DDR timing and voltage
  setting on the serial console.

#### Setup: EDAC

1. **Bootblock: turn on ECC.** ECC is bit 0 (`0x01`) of `MC_CONFIG` in the bootblock header (see the [`MC_CONFIG`
   table](#bootblock-ddr-debug-sweeps)). Without it the driver prints `ECC is not enabled` and does not load. Set it
   in `meta-nuvoton-obmc/meta-evb-npcm845/recipes-bsp/images/npcm8xx-bootloader/settings.json`. On the EVB, `0x04`
   (2133, no ECC) becomes `0x05`:
   ```json
   {
       "BootBlockAndHeader.xml":
       {
           "MC_CONFIG": "0x05",
           "NoECC_Region_0_End": "0x1000000"
       },
       "key_setting_edit_me.json":
       {
           "COMBO1_OFFSET": "2048*1024"
       },
       "BootBlockAndHeader_no_tip.xml":
       {
           "MC_CONFIG": "0x05"
       }
   }
   ```
   Then rebuild and program the full flash image:
   ```bash
   bitbake -c cleansstate npcm8xx-bootloader
   bitbake obmc-phosphor-image
   ```
   With ECC on, the bootblock gives U-Boot and Linux 7/8 of the DRAM (1 GB becomes 896 MB); its log prints
   `MC: DRAM active size …, ECC enabled`. The field is defined in
   [BootBlockAndHeader_A1_EB.xml](https://github.com/Nuvoton-Israel/igps-npcm8xx/blob/main/py_scripts/ImageGeneration/references/BootBlockAndHeader_A1_EB.xml#L243).
2. **DTS.** `mc` is in `nuvoton-npcm845.dtsi`:
   ```dts
   &mc {
           status = "okay";
   };
   ```
3. **Kernel config:**
   ```conf
   CONFIG_EDAC=y
   CONFIG_EDAC_NPCM=y
   CONFIG_EDAC_DEBUG=y         # only for error injection
   CONFIG_DEBUG_FS=y
   ```

<details><summary>Example: EVB DTS (<code>nuvoton-npcm845-evb.dts</code>)</summary>

```dts
&mc {
    status = "okay";
};
```
</details>

#### Quick check: EDAC

**HW setup:** ECC enabled in the bootblock.

```bash
dmesg | grep -i edac
ls /sys/devices/system/edac/mc/               # mc0 when ECC is on
cat /sys/devices/system/edac/mc/mc0/mc_name /sys/devices/system/edac/mc/mc0/ce_count /sys/devices/system/edac/mc/mc0/ue_count
```

Reference output (default, ECC off):
```text
EDAC MC: Ver: 3.0.0
EDAC npcm-edac: ECC is not enabled
npcm-edac f0824000.memory-controller: probe with driver npcm-edac failed with error -1
root@evb-npcm845-stage:~# ls /sys/devices/system/edac/mc/
power      subsystem  uevent
```

**PASS:** with ECC on, `mc0` exists and the counters start at 0; an injected correctable error increments `ce_count`.

**Debug:**
- `ECC is not enabled` → `MC_CONFIG` is not set in the bootblock.
- `IRQ not defined in DTS` → the `&mc` node was changed.

#### EDAC Linux test: error injection

Do the [Setup](#setup-edac) first, including `CONFIG_EDAC_DEBUG=y`.

1. **Inject errors** through `/sys/kernel/debug/edac/npcm-edac/`:

   | Node | Value |
   |---|---|
   | `error_type` | 0 = correctable (CE), 1 = uncorrectable (UE) |
   | `location` | 0 = data, 1 = check code |
   | `bit` | 0–63 for data, 0–7 for check code |
   | `force_ecc_error` | Write 1 to inject |

   Inject a CE at check-code bit 7:
   ```bash
   echo 0 > /sys/kernel/debug/edac/npcm-edac/error_type
   echo 1 > /sys/kernel/debug/edac/npcm-edac/location
   echo 7 > /sys/kernel/debug/edac/npcm-edac/bit
   echo 1 > /sys/kernel/debug/edac/npcm-edac/force_ecc_error
   ```
   Inject a UE:
   ```bash
   echo 1 > /sys/kernel/debug/edac/npcm-edac/error_type
   echo 1 > /sys/kernel/debug/edac/npcm-edac/force_ecc_error
   ```

#### EDAC U-Boot test: memory test (mtest)

`mtest` writes a pattern to a DRAM range, reads it back and reports every mismatch. Run it at the U-Boot prompt.

1. **Pick a safe range.** U-Boot runs from the top of DRAM, and the TIP owns the start of DRAM (0x0–0x6200000).
   Check the DRAM size and where U-Boot relocated itself:
   ```text
   bdinfo
   ```
   Keep the test range above `0x10000000` and at least 64 MB below `relocaddr`. On a 1 GB EVB,
   `0x10000000`–`0x30000000` (512 MB) is safe.
2. **Run the test.** The arguments are `start end pattern iterations`, all in hex; `0` iterations runs until you
   press Ctrl-C:
   ```text
   mtest 10000000 30000000 0 10
   ```
   Expected output:
   ```text
   Testing 10000000 ... 30000000:
   Pattern ...  Writing...  Reading...Iteration:     16
   Tested 16 iteration(s) with 0 errors.
   ```
3. **Quick pattern check** with the memory commands, for a single address range:
   ```text
   mw.l 10000000 5a5aa5a5 100000
   cmp.l 10000000 10000000 100000
   crc32 10000000 400000
   ```
   Run `crc32` again after a while; the value must not change.

**PASS:** `0 errors` after the iterations you need (for example, overnight with `0` iterations on a qualification
board).

**Debug:** `Mem error @ 0x…: found …, expected …` → note the failing bits. The same bits failing at many addresses
point to a data line or a DDR timing problem: run the [DDR debug sweeps](#bootblock-ddr-debug-sweeps).

#### Bootblock: DDR debug sweeps

At power-on the bootblock trains the DDR. For signal-integrity work it can also sweep each delay and voltage setting
and print the pass window ("eye") of every setting on the serial console. Three bootblock header fields control this:

| Header field (offset) | Use |
|---|---|
| `MC_CONFIG` (`0x134`) | Memory controller options, one bit each (table below) |
| `SWEEP_DEBUG` (`0x14D`) | Extra sweeps to run, one bit each (table below). `0x00` = none |
| `SWEEP_MAIN_FLOW` (`0x14E`) | Sweeps used by the normal training. Keep the default `0x17` |

| `MC_CONFIG` value | Meaning |
|---|---|
| `0x01` | ECC on |
| `0x04` | DDR clock 2133 (clear = 1600) |
| `0x08` | 3-second delay |
| `0x10` | **Run the debug sweeps** |
| `0x20` | **Print the MC training log** |
| `0x40` | DDP DRAM (clear = SDP) |

Add `0x10` and `0x20` to your current value and keep the other bits. On the EVB, `0x04` (2133, no ECC) becomes
`0x04 + 0x10 + 0x20 = 0x34`; with ECC on, `0x05` becomes `0x35`.

| `SWEEP_DEBUG` bit | Sweep |
|---|---|
| 0 (`0x01`) | Address/command, MA lines (`ADRCTL_MA_SWEEP`) |
| 1 (`0x02`) | Address/command (`ADRCTL_SWEEP`) |
| 2 (`0x04`) | TRIM_2, lane 0 |
| 3 (`0x08`) | TRIM_2, lane 1 |
| 4 (`0x10`) | BMC VREF (read side) |
| 5 (`0x20`) | DRAM VREF (write side) |
| 6 (`0x40`) | Output DQS |
| 7 (`0x80`) | Input DQS |

1. **Set the fields** in the `BootBlockAndHeader.xml` section of
   `meta-nuvoton-obmc/meta-evb-npcm845/recipes-bsp/images/npcm8xx-bootloader/settings.json`:
   - `MC_CONFIG` `0x34`: bits 4 and 5 on (EVB value `0x04`, plus `0x10` debug sweeps and `0x20` training log).
   - `SWEEP_DEBUG` `0x9E`: bits 1, 2, 3, 4 and 7 on (`0x02` ADRCTL + `0x04` TRIM_2 lane 0 + `0x08` TRIM_2 lane 1 +
     `0x10` BMC VREF + `0x80` input DQS).
   ```json
   {
       "BootBlockAndHeader.xml":
       {
           "MC_CONFIG": "0x34",
           "SWEEP_DEBUG": "0x9E",
           "NoECC_Region_0_End": "0x1000000"
       },
       "key_setting_edit_me.json":
       {
           "COMBO1_OFFSET": "2048*1024"
       },
       "BootBlockAndHeader_no_tip.xml":
       {
       }
   }
   ```
   Edit the machine layer's file. Its bbappend puts it ahead of
   `meta-nuvoton/recipes-bsp/images/npcm8xx-bootloader/settings.json`, so changes to the `meta-nuvoton` copy have no
   effect on this machine. For a no-TIP image, add the same two fields to the `BootBlockAndHeader_no_tip.xml` section.
   The field definitions are in
   [BootBlockAndHeader_A1_EB.xml](https://github.com/Nuvoton-Israel/igps-npcm8xx/blob/main/py_scripts/ImageGeneration/references/BootBlockAndHeader_A1_EB.xml).
2. **Rebuild and program** the full flash image:
   ```bash
   bitbake -c cleansstate npcm8xx-bootloader
   bitbake obmc-phosphor-image
   ```
   Check that the values reached the image. The IGPS step logs each field it changes:
   ```bash
   grep -E "MC_CONFIG|SWEEP_DEBUG" tmp/work/*/npcm8xx-bootloader/*/temp/log.do_configure
   ```
   ```text
   replacing MC_CONFIG value 0x05 to 0x34
   replacing SWEEP_DEBUG value 0x00 to 0x9E
   ```
   In the bootloader image, the bootblock header starts at `COMBO1_OFFSET` (`0x200000`), so the two fields are
   at `0x200134` and `0x20014D`:
   ```bash
   xxd -s 0x200134 -l 1 tmp/deploy/images/evb-npcm845-stage/u-boot.bin.merged
   xxd -s 0x20014d -l 1 tmp/deploy/images/evb-npcm845-stage/u-boot.bin.merged
   ```
   To update only the bootloader on a running BMC, write `u-boot.bin.merged` to the `u-boot` MTD partition
   (`flashcp -v u-boot.bin.merged /dev/mtd1`) and power-cycle the board.
3. **Capture the serial console** into a log file, from power-on to the U-Boot prompt. The log is long (several
   hundred kilobytes); use a terminal that writes everything to a file. Send the whole log to your Nuvoton BMC FAE
   for analysis.
4. **Restore** `MC_CONFIG` and set `SWEEP_DEBUG` back to `0x00` when you are done.

> [!IMPORTANT]
> Sweeps run during DDR training, so boot takes much longer. The bootblock disables the watchdog while debug sweeps
> run. Do not ship an image with sweeps enabled.

### 1.26 PCIe VDM

The BMC has its own PCIe device on the host side. **VDM** carries PCIe Vendor Defined Messages between the host
and the BMC. MCTP over PCIe VDM runs either in user space through `/dev/vdm` (libmctp), or in the kernel MCTP stack
(AF_MCTP) through a `mctppci0` network device.

| Function | DTS node | Kernel config | Test |
|---|---|---|---|
| VDM / VDMA (in-tree) | `&vdma` (`nuvoton,npcm845-vdm`) | `CONFIG_NPCM_VDM` | [Quick check](#quick-check-vdm) |
| AF_MCTP over PCIe VDM (`mctppci0`) | `&vdma` | `CONFIG_NPCM_VDM`, `CONFIG_MCTP`, `CONFIG_MCTP_TRANSPORT_PCIE_VDM` | [Quick check](#quick-check-af_mctp-over-pcie-vdm) |

- **Linux drivers:**
  - VDM / VDMA (in-tree): `drivers/misc/npcm-vdm/vdm_module.c`
  - AF_MCTP over PCIe VDM (`mctppci0`): `drivers/misc/npcm-vdm/vdm_module.c` + `drivers/net/mctp/mctp-pcie-vdm.c`
    (layer patches, see below)
- **U-Boot:** no driver.
- **In-tree driver:** registers the character device `vdm` with ioctls for the user-space MCTP stack. On the EVB image
  `/dev/vdm` is already there; if it is missing, create it with `mknod` (see the quick check). An optional
  `memory-region` in `&vdma` gives it a reserved DMA buffer; otherwise it uses the default DMA pool.
- **AF_MCTP over PCIe VDM:** three patches on top of the in-tree driver, in
  `meta-oks-npcm845/recipes-kernel/linux/linux-nuvoton/`:

  | Patch | What it does |
  |---|---|
  | `0001-net-mctp-Support-AF_MCTP-over-PCIe-VDM.patch` | Adds `CONFIG_MCTP_TRANSPORT_PCIE_VDM` (`drivers/net/mctp/mctp-pcie-vdm.c`); the VDM driver then also registers the `mctppci%d` net device |
  | `0002-net-mctp-Allow-endpoint-discovery-before-an-EID-is-a.patch` | Accepts null-EID / broadcast packets, so endpoint discovery works before the bus owner assigns an EID |
  | `0003-misc-npcm-vdm-recover-the-AF_MCTP-net-device-from-PCIe-reset.patch` | Re-arms VDM after every host PCIe reset (PERST#); the `mctppci0` carrier follows the VDM enable bit |

  They apply on top of `0015-driver-misc-nuvoton-vdm-support-openbmc-libmctp.patch` (in
  `meta-nuvoton-obmc/meta-common/recipes-kernel/linux/linux-nuvoton/`), in this order, and apply cleanly to the EVB
  kernel (`4a85dbd`). The kernel options are in `meta-oks-npcm845/recipes-kernel/linux/linux-nuvoton/mctp_vdm.cfg`.

> [!IMPORTANT]
> With `CONFIG_MCTP_TRANSPORT_PCIE_VDM`, every received VDM packet goes to `mctppci0`. `/dev/vdm` still exists
> but receives nothing, so use either AF_MCTP or a `/dev/vdm` (libmctp) daemon, not both.

#### Setup: VDM

1. **DTS:**
   ```dts
   &vdma {
           status = "okay";
   };
   ```
2. **Kernel config** (`CONFIG_NPCM_VDM` defaults to `y` on NPCM):
   ```conf
   CONFIG_NPCM_VDM=y
   ```
3. **Host:** the host must see the BMC's PCIe device (the EVB in a host PCIe slot, as for [VGA /
   KVM](#123-vga--kvm-vcd-ece)).
4. **AF_MCTP (optional).** Copy the three patches and `mctp_vdm.cfg` into your layer and add them to the kernel
   bbappend after patch 0015:
   ```conf
   SRC_URI:append = " file://0001-net-mctp-Support-AF_MCTP-over-PCIe-VDM.patch"
   SRC_URI:append = " file://0002-net-mctp-Allow-endpoint-discovery-before-an-EID-is-a.patch"
   SRC_URI:append = " file://0003-misc-npcm-vdm-recover-the-AF_MCTP-net-device-from-PCIe-reset.patch"
   SRC_URI:append = " file://mctp_vdm.cfg"
   ```
   `mctp_vdm.cfg`:
   ```conf
   CONFIG_MCTP=y
   CONFIG_NPCM_VDM=y
   CONFIG_MCTP_TRANSPORT_PCIE_VDM=y
   ```
   The link-layer address of `mctppci0` is 3 bytes (a route-type byte, then the 2-byte PCIe target ID), not the
   2-byte ID of other BMCs. User-space tools that build PCIe addresses themselves must read `addr_len` from the net
   device; the OKS layer patches `mctp-setup` for this
   (`meta-oks-npcm845/recipes-phosphor/pmci/mctp-setup/0001-pcie-derive-link-layer-address-from-netdev-addr_len.patch`).

#### Quick check: VDM

**HW setup:** the EVB in a host PCIe slot, host powered on.

```bash
grep vdm /proc/devices
[ -e /dev/vdm ] || mknod /dev/vdm c $(awk '$2=="vdm"{print $1}' /proc/devices) 0
ls -l /dev/vdm
```

**PASS:** `vdm` is listed in `/proc/devices` and `/dev/vdm` exists. End-to-end MCTP over PCIe needs a host-side
MCTP tool that sends VDM messages to the BMC.

**Debug:** no `vdm` → `&vdma` is disabled or `CONFIG_NPCM_VDM` is off (`dmesg | grep -i vdm`).

#### Quick check: AF_MCTP over PCIe VDM

**HW setup:** as above, with the AF_MCTP patches and `mctp_vdm.cfg` in the image.

```bash
ip link show mctppci0
cat /sys/class/net/mctppci0/addr_len
mctp link set mctppci0 up
mctp addr add 8 dev mctppci0
mctp addr show
```

**PASS:** `mctppci0` exists with `addr_len` 3; after the host has enumerated the BMC, the link shows `LOWER_UP`.

**Debug:**
- No `mctppci0` → `CONFIG_MCTP_TRANSPORT_PCIE_VDM` is off, or the VDM driver did not probe (`dmesg | grep -i vdm`).
- No `LOWER_UP` → VDM is disabled (host PCIe reset, or the host has not enumerated the BMC's PCIe device yet).
- `Invalid argument` on PCIe discovery → the user-space tool builds a 2-byte address; see `addr_len` above.

### 1.27 PCI mailbox

The **PCI mailbox** is a shared memory window (0x3F00 bytes) that the host sees through the BMC's PCIe device, with
doorbells in both directions. NPCM845 has two: `&pcimbox1` and `&pcimbox2`.

| Function | DTS node | Kernel config | Test |
|---|---|---|---|
| PCI mailbox | `&pcimbox1`, `&pcimbox2` (`nuvoton,npcm845-pci-mbox`) | `CONFIG_NPCM_PCI_MBOX` | [Quick check](#quick-check-pci-mailbox) |

- **Linux driver:** `drivers/misc/npcm7xx-pci-mbox.c` → `/dev/npcm7xx-pci-mboxN`
- **U-Boot:** no driver.
- **Device interface:** `write()` copies data into the shared window at the file offset and rings the host doorbell.
  `read()` blocks until the host rings the BMC doorbell, then copies from the window (`O_NONBLOCK` returns
  `EAGAIN` instead). `poll()` reports when the host has rung. The driver allows one open at a time across all
  mailbox devices: a second `open()` fails with `EBUSY`, even on the other mailbox.

#### Setup: PCI mailbox

1. **DTS:** enable the mailbox you use:
   ```dts
   &pcimbox1 {
           status = "okay";
   };
   ```
2. **Kernel config:**
   ```conf
   CONFIG_NPCM_PCI_MBOX=y
   ```
3. **Host:** the host must see the BMC's PCIe device (the EVB in a host PCIe slot, as for [VGA /
   KVM](#123-vga--kvm-vcd-ece)).

#### Quick check: PCI mailbox

**HW setup:** the EVB in a host PCIe slot, host powered on.

```bash
ls -l /dev/npcm7xx-pci-mbox*
echo -n "hello" > /dev/npcm7xx-pci-mbox0
```

**PASS:** `/dev/npcm7xx-pci-mbox0` exists, and the host reads `hello` at the start of the mailbox window in the
BMC's PCIe BAR. For the other direction, run `dd if=/dev/npcm7xx-pci-mbox0 bs=16 count=1 | hexdump -C` on the BMC;
it returns after the host writes the window and rings the BMC doorbell.

**Debug:** no mailbox device → `&pcimbox1` is disabled or `CONFIG_NPCM_PCI_MBOX` is off (`dmesg | grep -i mbox`).

### 1.28 PCIe MMBI

**PCIe MMBI** runs the MMBI (Memory Mapped BMC Interface) protocol on the PCI mailbox hardware: the mailbox
window becomes the MMBI ring buffers, and the mailbox doorbell becomes the MMBI interrupt. The eSPI version of MMBI
is in [1.17](#117-espi--lpc-kcs-bios-post-snoop).

| Function | DTS node | Kernel config | Test |
|---|---|---|---|
| PCIe MMBI | your own node (`nuvoton,npcm845-pci-mmbi`) | `CONFIG_NPCM_PCI_MMBI` | [Quick check](#quick-check-pcie-mmbi) |

- **Linux driver:** `drivers/soc/nuvoton/npcm-pci-mmbi.c` → `/dev/mmbi_0_<protocol>`
- **U-Boot:** no driver.
- **Same hardware as the PCI mailbox:** the MMBI driver takes over a mailbox. Disable the matching `&pcimbox1` /
  `&pcimbox2` node; [1.27 PCI mailbox](#127-pci-mailbox) and MMBI cannot use the same mailbox at the same time.
- **DTS:** the SoC dtsi has no MMBI node; write your own (see [Setup](#setup-pcie-mmbi)). Properties:

  | Property | Required | Meaning |
  |---|---|---|
  | `reg` | yes | Mailbox control registers (`BMBXSTAT`/`BMBXCTL`/`BMBXCMD`): `0xf084c000` for mailbox 1, `0xf086c000` for mailbox 2, size `0xc` |
  | `memory-region` | yes | `reserved-memory` node for the mailbox window: `0xf0848000` (mailbox 1) or `0xf0868000` (mailbox 2), at most 16 KiB. Without it the driver fails to probe |
  | `instance@0 { protocols }` | yes | Child node. `protocols` is a `/bits/ 8` list of up to 5 values from `<dt-bindings/mmbi/protocols.h>`: `MMBI_PROTOCOL_IPMI`, `_SEAMLESS`, `_RAS_OFFLOAD`, `_MCTP`, `_NODE_MANAGER`. One device node per protocol |
  | `use-interrupt` | no | Use the mailbox interrupt (needs `interrupts`). Without it the driver polls |
  | `interrupts` | with `use-interrupt` | `<GIC_SPI 105 IRQ_TYPE_LEVEL_HIGH>` for mailbox 1, `<GIC_SPI 106 ...>` for mailbox 2 |
  | `pci-channel` | no | Doorbell bit used in both directions, 0–7 (default 0) |
  | `poll-interval-ms` | no | Polling interval when `use-interrupt` is not set (default 50, maximum 1000) |

#### Setup: PCIe MMBI

1. **DTS:** this example uses mailbox 1 with interrupts and offers the IPMI and MCTP protocols. Add it to your
   board DTS:
   ```dts
   #include <dt-bindings/mmbi/protocols.h>

   / {
           reserved-memory {
                   pci_mmbi_memory: mmbi@f0848000 {
                           reg = <0x0 0xf0848000 0x0 0x3f00>;
                           no-map;
                   };
           };

           ahb {
                   pci_mmbi: mmbi@f084c000 {
                           compatible = "nuvoton,npcm845-pci-mmbi";
                           reg = <0x0 0xf084c000 0x0 0xc>;
                           interrupts = <GIC_SPI 105 IRQ_TYPE_LEVEL_HIGH>;
                           memory-region = <&pci_mmbi_memory>;
                           use-interrupt;
                           pci-channel = <0>;
                           status = "okay";

                           instance@0 {
                                   protocols = /bits/ 8 <MMBI_PROTOCOL_IPMI MMBI_PROTOCOL_MCTP>;
                           };
                   };
           };
   };

   &pcimbox1 {
           status = "disabled";
   };
   ```
   - The MMBI node goes under `ahb`, the bus that holds `&pcimbox1` in `nuvoton-common-npcm8xx.dtsi`.
   - If your board DTS has no `reserved-memory` node, add `#address-cells = <2>; #size-cells = <2>; ranges;` to it.
   - For polling instead of interrupts, remove `interrupts`, `use-interrupt` and `pci-channel`, and add
     `poll-interval-ms = <50>;`.
2. **Kernel config:** `evb-npcm845-stage.cfg` has `# CONFIG_NPCM_PCI_MMBI is not set`; replace it with:
   ```conf
   CONFIG_NPCM_PCI_MMBI=y
   ```
3. **Host:** the host must see the BMC's PCIe device (the EVB in a host PCIe slot, as for [VGA /
   KVM](#123-vga--kvm-vcd-ece)).

#### Quick check: PCIe MMBI

```bash
dmesg | grep -i mmbi
ls -l /dev/mmbi_*
```

**PASS:** `dmesg` shows `use interrupt, channel->0` (or `use polling, interval=50 ms`) and
`MMBI: npcm MMBI PCI driver loaded successfully`. With the example DTS, `/dev/mmbi_0_ipmi` and `/dev/mmbi_0_mctp`
exist.

**Debug:**
- `MMBI: Failed to get regmap!` → `reg` is wrong.
- `device mem io remap failed` or `Too large memory region` → the `memory-region` address or size is wrong (at most
  16 KiB).
- `MMBI: Channel(0) init failed` → the `instance@0` child or its `protocols` list is missing or has an unknown value.
- No `mmbi` lines at all → check that `&pcimbox1` is disabled (when both nodes use the same addresses, the kernel
  logs `failed to claim resource` and does not create the MMBI device), the `compatible` string, and
  `CONFIG_NPCM_PCI_MMBI`.

## 2. OpenBMC User-Space Sanity Check

Hardware that works in sysfs should also show up in D-Bus, Redfish and IPMI. Run these on the BMC (D-Bus) or a PC
on the BMC network (Redfish, IPMI). Replace `<bmc>` with the BMC IP; the default account is `root` / `0penBmc`.

**D-Bus (`busctl`)**

```bash
busctl tree xyz.openbmc_project.EntityManager | grep -i arbel      # board probed from FRU (entity-manager distro)
busctl tree xyz.openbmc_project.HwmonTempSensor                     # EVB_Temp (TMP100)
busctl tree xyz.openbmc_project.FanSensor                           # Fan1..Fan4
busctl tree xyz.openbmc_project.ADCSensor                           # ADC1..ADC8
busctl introspect xyz.openbmc_project.HwmonTempSensor \
    /xyz/openbmc_project/sensors/temperature/EVB_Temp xyz.openbmc_project.Sensor.Value
# Legacy (non-entity-manager) build: sensors come from phosphor-hwmon instead
busctl tree --list | grep /xyz/openbmc_project/sensors/
```

Reference output (default `arbel-evb-entity` image; the chassis is named after the board entity
`EVB_ARBEL_NUVOTON`):
```text
root@evb-npcm845-stage:~# busctl tree xyz.openbmc_project.EntityManager | head -12
`- /xyz
  `- /xyz/openbmc_project
    |- /xyz/openbmc_project/EntityManager
    `- /xyz/openbmc_project/inventory
      `- /xyz/openbmc_project/inventory/system
        `- /xyz/openbmc_project/inventory/system/board
          |- /xyz/openbmc_project/inventory/system/board/EVB_ARBEL_NUVOTON
          | |- /xyz/openbmc_project/inventory/system/board/EVB_ARBEL_NUVOTON/ADC1
          ...
          | |- /xyz/openbmc_project/inventory/system/board/EVB_ARBEL_NUVOTON/EVB_Temp
          | |- /xyz/openbmc_project/inventory/system/board/EVB_ARBEL_NUVOTON/Fan1
          ...
root@evb-npcm845-stage:~# busctl tree xyz.openbmc_project.HwmonTempSensor
`- /xyz
  `- /xyz/openbmc_project
    `- /xyz/openbmc_project/sensors
      `- /xyz/openbmc_project/sensors/temperature
        `- /xyz/openbmc_project/sensors/temperature/EVB_Temp
root@evb-npcm845-stage:~# busctl tree xyz.openbmc_project.FanSensor | head -9
`- /xyz
  `- /xyz/openbmc_project
    |- /xyz/openbmc_project/control
    | `- /xyz/openbmc_project/control/fanpwm
    |   |- /xyz/openbmc_project/control/fanpwm/Pwm_1
    ...
    `- /xyz/openbmc_project/sensors
      |- /xyz/openbmc_project/sensors/fan_pwm
```

**Redfish (`curl`)**

```bash
curl -k -u root:0penBmc https://<bmc>/redfish/v1/
curl -k -u root:0penBmc https://<bmc>/redfish/v1/Chassis
curl -k -u root:0penBmc https://<bmc>/redfish/v1/Chassis/<chassis-id>/Sensors
curl -k -u root:0penBmc https://<bmc>/redfish/v1/Chassis/<chassis-id>/ThermalSubsystem/Fans
curl -k -u root:0penBmc https://<bmc>/redfish/v1/Managers/bmc/EthernetInterfaces
```

Reference output (`<chassis-id>` is `EVB_ARBEL_NUVOTON`; `NPCM400_SMC_EVB_with_MCTP_USB` comes from the layer's
`nuvoton_npcm400_evb_usb.json` Entity Manager config (`Probe: TRUE`), so it is always listed; fans appear under
`Sensors` as `fantach_*`, while `ThermalSubsystem/Fans` is an empty collection on this image):
```text
pc$ curl -k -u root:0penBmc https://<bmc>/redfish/v1/Chassis
{
  "@odata.id": "/redfish/v1/Chassis",
  "@odata.type": "#ChassisCollection.ChassisCollection",
  "Members": [
    { "@odata.id": "/redfish/v1/Chassis/EVB_ARBEL_NUVOTON" },
    { "@odata.id": "/redfish/v1/Chassis/NPCM400_SMC_EVB_with_MCTP_USB" }
  ],
  "Members@odata.count": 2,
  "Name": "Chassis Collection"
}
pc$ curl -k -u root:0penBmc https://<bmc>/redfish/v1/Chassis/EVB_ARBEL_NUVOTON/Sensors
  ...
  "Members": [
    { "@odata.id": "/redfish/v1/Chassis/EVB_ARBEL_NUVOTON/Sensors/fanpwm_Pwm_1" },
    ...
    { "@odata.id": "/redfish/v1/Chassis/EVB_ARBEL_NUVOTON/Sensors/fantach_Fan1" },
    ...
    { "@odata.id": "/redfish/v1/Chassis/EVB_ARBEL_NUVOTON/Sensors/temperature_EVB_Temp" },
    { "@odata.id": "/redfish/v1/Chassis/EVB_ARBEL_NUVOTON/Sensors/voltage_ADC1" },
    ...
  ],
  "Members@odata.count": 17,
pc$ curl -k -u root:0penBmc https://<bmc>/redfish/v1/Managers/bmc/EthernetInterfaces
  ...  ecm0, eth0, eth1, eth2, eth3, rndis0  ...  "Members@odata.count": 6,      (ecm0 / rndis0: USB gadget networks)
```

**IPMI (`ipmitool`)** — out-of-band over LAN (`phosphor-ipmi-net`), in-band over KCS from the host:

```bash
ipmitool -I lanplus -H <bmc> -U root -P 0penBmc -C 17 mc info
ipmitool -I lanplus -H <bmc> -U root -P 0penBmc -C 17 sdr elist
ipmitool -I lanplus -H <bmc> -U root -P 0penBmc -C 17 fru print
ipmitool -I open mc info              # on the host, through /dev/ipmi-kcs1
```

Reference output (`sdr elist` on the default `arbel-evb-entity` image, no fans connected, so the fan rows read
0 RPM with status `lcr`):
```text
Pwm_1            | 00h | ok  |  0.1 | 99.96 unspecifi
...
Fan1             | 04h | lcr | 29.1 | 0 RPM
...
EVB_Temp         | 08h | ok  |  0.1 | 31 degrees C
ADC1             | 09h | unc | 23.1 | 1.26 Volts
ADC2             | 0Ah | ok  | 23.2 | 1.31 Volts
...
ADC8             | 10h | ok  | 23.8 | 1.24 Volts
```

**PASS:** each sensor you verified in section 1 appears on D-Bus with a value, the same reading appears under Redfish
`Sensors`, and `sdr elist` lists it with status `ok`.

**Debug:** sensor in sysfs but not on D-Bus → entity-manager did not probe (check `fru print` shows
`NUVOTON-ARBEL-EVB`, `journalctl -u xyz.openbmc_project.EntityManager`) or the matching `*sensor` daemon is not running
(`systemctl list-units '*sensor*'`); D-Bus but not Redfish → `journalctl -u bmcweb`.
