# applesmc-cachyos-dkms

`applesmc` for pre-T2 Intel Macs on CachyOS kernels that are built without it.

> **Status (2026-12-03):** `linux-cachyos` 7.3.7 ships `CONFIG_SENSORS_APPLESMC=m`,
> so the DKMS module is no longer needed (its `BUILD_EXCLUSIVE_CONFIG` already
> skips it there). The in-tree driver is byte-identical to `applesmc.c` here.
> What is still useful lives in two small packages:
>
> * `smckbd-keys/`: the keyboard backlight helper and udev rule on their own.
>   It replaces `applesmc-cachyos-dkms`.
> * `mbpfan/`: upstream mbpfan plus a fan target read-back fix.

## Why

`linux-cachyos` 7.3 carries an Intel-Mac port of the Apple Silicon `macsmc`
stack and turned `CONFIG_SENSORS_APPLESMC` off. Mainline 7.3 still has `applesmc`.
In 7.3.3, CachyOS restricted `macsmc-acpi` to T2 Macs (CachyOS/linux `b5b0300cdf`),
which is correct, but the package config still leaves `applesmc` disabled. On
7.3.3 a pre-T2 Mac (MacBookPro11,2 here) therefore has **no SMC driver at all**:
no fan control, no keyboard backlight, and no SMC sensors. The battery is fine,
because ACPI SBS is restored. Tracked in
[CachyOS/linux-cachyos#1110](https://github.com/CachyOS/linux-cachyos/issues/1110).

This package builds the unmodified `drivers/hwmon/applesmc.c` from the
`cachyos-7.3.3-1` tag as a DKMS module. That copy already includes CachyOS's
own guard, so it refuses to load on T2 Macs, which `macsmc-acpi` owns.

It replaces the earlier workarounds (`smcbatt`, `smcfan`, `smckbd`), which
wrapped `macsmc` and do nothing now that `macsmc` no longer binds on these
Macs.

## Surviving updates

`dkms.conf` sets `BUILD_EXCLUSIVE_CONFIG="... !CONFIG_SENSORS_APPLESMC"`, so the
module is built only for kernels that lack `applesmc`:

* `linux-cachyos` 7.3.x: built on every kernel update.
* `linux-cachyos-lts` 6.18: skipped; it ships its own `applesmc`.
* Once CachyOS re-enables `applesmc`, every new kernel is skipped and the
  in-tree driver takes over. At that point, uninstall this package.

If a future kernel changes an API `applesmc.c` uses, the DKMS build for that
kernel fails and the other installed kernels are unaffected. Refresh
`applesmc.c` from the matching CachyOS tag and bump `pkgver`.

## Included

| File | Purpose |
| --- | --- |
| `applesmc.c` | the driver (GPL-2.0-only, from CachyOS/linux `cachyos-7.3.3-1`) |
| `smckbd-keys` | F5/F6 helper for compositor key bindings (`smckbd-keys up\|down\|toggle`) |
| `80-smckbd-led.rules` | gives the `video` group write access to `smc::kbd_backlight` |

## Fan control: `mbpfan/`

Since Linux 7.3, `applesmc` registers its fans through the hwmon core
("Convert to hwmon_device_register_with_info"). This applies to mainline too,
not only to CachyOS. The attributes moved from `/sys/devices/platform/applesmc.768/fanN_output` and
`fanN_manual` to `applesmc.768/hwmon/hwmonN/fanN_target` and `pwmN_enable`
(1 = manual, 2 = automatic). Upstream mbpfan only knows the old layout and
exits with "could not detect any fan" (linux-on-mac/mbpfan#274).

Upstream mbpfan 2.5.0 now supports the new layout itself, so PR
[linux-on-mac/mbpfan#273](https://github.com/linux-on-mac/mbpfan/pull/273) is
no longer applied. `mbpfan/PKGBUILD` builds upstream master as
`mbpfan-applesmc-hwmon-git` with two patches. `fan-target-readback.patch`:

mbpfan only writes a fan target when its computed speed changes. After a boot
on 7.3.7 the SMC held 5946/5505 rpm minutes after mbpfan wrote 2160/2000,
still in manual mode, so the fans stayed near maximum at 45 °C until mbpfan was
restarted. Upstream 2.5.0 rewrites the speed after a resume only. The patch
reads the target back on every poll and writes it again, with manual mode,
when it differs by more than 50 rpm.

`sensor-reopen.patch`: during suspend the kernel takes every CPU but the boot
CPU offline, and coretemp removes those cores' `tempN_input` files, then
creates new ones on resume. mbpfan kept reading the removed files, the reads
failed, and it kept the last temperatures from before suspend. After a suspend
under load (84 °C), the fans stayed near maximum for hours at 50 °C. The patch
reopens a sensor file by path when a read fails, and leaves the core out until
the reopen works.

The PKGBUILD also cleans the checkout and runs `make clean` before every build.
mbpfan's Makefile has no header dependencies. Without the clean, a rebuild kept
`daemon.o` from before a struct change, and mbpfan segfaulted when it was
stopped.

## Install

```sh
(cd smckbd-keys && makepkg -si) # smckbd-keys (replaces applesmc-cachyos-dkms)
(cd mbpfan && makepkg -si)      # mbpfan-applesmc-hwmon-git
sudo systemctl enable --now mbpfan
```

Run this on 7.3.3 to check it worked:

```sh
lsmod | grep applesmc
ls /sys/class/leds/ | grep kbd_backlight
cat /sys/devices/platform/applesmc.768/hwmon/hwmon*/fan1_input
cat /sys/devices/platform/applesmc.768/hwmon/hwmon*/pwm1_enable   # 1 while mbpfan runs
systemctl status mbpfan
```

## Not covered

The charge limit (`charge_control_end_threshold`) came from `macsmc-power`.
Neither `applesmc` nor SBS provides it; this matches 6.18 LTS.
