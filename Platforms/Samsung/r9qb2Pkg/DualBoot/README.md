# Galaxy S21 FE (r9q) dual boot

Android and Linux on the Samsung Galaxy S21 FE 5G Snapdragon (SM-G990B2), Xiaomi Pad 5
style: this UEFI and a small boot selector go into Android's own `boot.img`, and the
systemd-boot menu on an ESP offers Arch Linux ARM or Android. Or, with Linux on the
whole storage, `boot` holds only the selector and this UEFI.
Installer, Linux port and releases: <https://github.com/RaikaShinohara/alarm-r9qb2>.

This is the fork's `main`: upstream Mu-Silicium with the r9q dual boot changes on top.
The alarm-r9qb2 releases ship branch **`r9q-dualboot`** instead: Mu-Silicium **v3.0.1**
with the same fixes, built in RELEASE mode (FD SHA-256
`f288bf8e09f0546394d2a01c4bde531bfe98d53551f263305246429b71effc8f`, tested on the phone;
later upstream versions used to hang in UfsDxe on this phone). Builds of `main` are not
tested on the phone yet.

## The fixes

- `../Library/MemoryMapLib/MemoryMapLib.c`: the RAM that Samsung's ABL gives the kernel
  and the table left out becomes RAM, so Linux gets 4.92 GiB instead of 4.2;
- `ArmMmuLib-keep-live-blocks.patch` (for `Mu_Basecore`): ArmMmuLib no longer splits a
  live 2 MiB block with the MMU off, which crashed the UEFI after a software restart.

`build-release.sh` applies the patch and runs upstream's `build_uefi.py -d r9qb2 -r RELEASE`.
This branch's FD runs at 0x9FD00000 (2 MiB): give `dualboot-patch.py` `R9Q_FD_BASE=0x9FD00000
R9Q_FD_SIZE=0x200000` (the default, 0x9FC00000 and 3 MiB, is the v3.0.1 FD's).

Earlier alarm-r9qb2 releases used the official v3.0.1 FD changed with two scripts that check
every byte they touch: `fix-uefi-memmap.py` (68 bytes, the same memory table) and
`fix-uefi-mmu.py` (one instruction in ArmCpuDxe and in DynamicRamDxe, inside the LZMA
volume). They only apply to that FD.

## The dual boot pieces

| File | What it is |
|---|---|
| `shellcode-r9q.S` | the selector, at offset 0x40 of the kernel `Image` in `boot.img`: it looks for the mark in DRAM and boots Android, otherwise it copies this FD to 0x9FC00000 and runs it |
| `reboot2android.c` | `Reboot2Android.efi`, the "Android" menu entry: it writes the mark and resets through PSCI |
| `dualboot-patch.py` | builds the `boot.img` on a PC: `patch` (Android + selector + FD), `patch-uefi` (selector + FD alone), `info`. Any Android `boot` of this phone: header v3/v4, kernel raw or gz/lz4/bz2/xz, its AVB vbmeta moved after the new image |
| `Makefile` | builds the selector (binutils) and `Reboot2Android.efi` (clang + lld-link, no libraries) |

The mark is the 4 KiB page at 0x17FE00000 filled with an xorshift64 pattern. Every reset
of this phone is a PMIC hard reset, in which DRAM keeps most but not all of its bits, so
the selector accepts the page while fewer than 3/8 of its bits differ.

Licenses: the Mu-Silicium changes as Mu-Silicium (see LICENSE); the files in this folder were
written for the alarm-r9qb2 port and are MIT, like that repository.
