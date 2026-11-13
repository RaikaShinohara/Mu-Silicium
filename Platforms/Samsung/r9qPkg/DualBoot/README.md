# Galaxy S21 FE (r9q) dual boot

Android and Linux on the Samsung Galaxy S21 FE 5G Snapdragon (SM-G990B2), Xiaomi Pad 5
style: this UEFI and a small boot selector go into Android's own `boot.img`, and the
systemd-boot menu on an ESP offers Arch Linux ARM or Android. Or, with Linux on the
whole storage, `boot` holds only the selector and this UEFI.
Installer, Linux port and releases: <https://github.com/RaikaShinohara/alarm-r9qb2>.

This branch (`r9q-dualboot`) starts at the **v3.0.1** release of Mu-Silicium, the one
that boots on this phone's bootloader (the r9q builds of later versions hang in UfsDxe).

## What the releases use

The release ZIP is built from the **official v3.0.1 FD** (`Mu-r9q.tar`), changed with two
scripts that check every byte they touch:

| Script | Change |
|---|---|
| `fix-uefi-memmap.py` | four entries of the memory table become RAM: Linux gets 4.92 GiB instead of 4.2 (68 bytes) |
| `fix-uefi-mmu.py` | ArmCpuDxe and DynamicRamDxe no longer split a live 2 MiB block with the MMU off, which crashed the UEFI after a software restart (one instruction each, inside the LZMA volume) |

The same changes as source, in this branch:

- `../Library/DeviceMemoryMapLib/DeviceMemoryMapLib.c`: the memory table (entry for entry
  what `fix-uefi-memmap.py` writes);
- `ArmMmuLib-keep-live-blocks.patch`: for `Silicon/Arm/Mu_Tiano`
  (`git -C Silicon/Arm/Mu_Tiano apply ../../../Platforms/Samsung/r9qPkg/DualBoot/ArmMmuLib-keep-live-blocks.patch`).

The FD that was tested on the phone is the official one plus the two scripts; a build of
this branch from source has not been tested.

## The dual boot pieces

| File | What it is |
|---|---|
| `shellcode-r9q.S` | the selector, at offset 0x40 of the kernel `Image` in `boot.img`: it looks for the mark in DRAM and boots Android, otherwise it copies this FD to 0x9FC00000 and runs it |
| `reboot2android.c` | `Reboot2Android.efi`, the "Android" menu entry: it writes the mark and resets through PSCI |
| `dualboot-patch.py` | builds the `boot.img` on a PC: `patch` (Android + selector + FD), `patch-uefi` (selector + FD alone), `info` |
| `Makefile` | builds the selector (binutils) and `Reboot2Android.efi` (clang + lld-link, no libraries) |

The mark is the 4 KiB page at 0x17FE00000 filled with an xorshift64 pattern. Every reset
of this phone is a PMIC hard reset, in which DRAM keeps most but not all of its bits, so
the selector accepts the page while fewer than 3/8 of its bits differ.

Licenses: the Mu-Silicium changes as Mu-Silicium (see LICENSE); the files in this folder were
written for the alarm-r9qb2 port and are MIT, like that repository.
