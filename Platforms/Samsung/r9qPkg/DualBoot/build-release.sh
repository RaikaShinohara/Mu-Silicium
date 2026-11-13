#!/bin/bash
# Build the r9q UEFI as the alarm-r9qb2 releases ship it: this branch
# (Mu-Silicium v3.0.1 + the r9q memory table fix) in RELEASE mode (no debug
# log on the screen), with ArmMmuLib-keep-live-blocks.patch applied to
# Silicon/Arm/Mu_Tiano. Run from anywhere inside a checkout of this branch.
# Output: Build/r9qPkg/RELEASE_CLANGPDB/FV/R9Q_UEFI.fd; the one tested on the
# phone has SHA-256 f288bf8e09f0546394d2a01c4bde531bfe98d53551f263305246429b71effc8f
# (a rebuild gave the same bytes).
# Notes for this 2024 tree: its Python tools need setuptools < 70
# (pkg_resources); the unit-test submodule Zeex/subhook no longer exists and
# is skipped; stuart's --setup is not used (it left Mu_Basecore's nested
# submodules at the wrong commits): plain `git submodule update` instead.
# Needs: clang/lld (CLANGPDB), aarch64-linux-gnu binutils/gcc for the BootShim.
set -euo pipefail
cd "$(git -C "$(dirname "$0")" rev-parse --show-toplevel)"
M=$PWD V=${VENV:-$PWD/.venv-r9q}
git submodule update --init --depth 1
B=Mu_Basecore SH=UnitTestFrameworkPkg/Library/SubhookLib/subhook
git -C $B config "submodule.$SH.update" none
git -C $B config "submodule.$SH.active" false
git -C $B submodule update --init --force --depth 50
apply() { # apply DIR PATCH: once
	git -C "$1" apply -R --check "$2" 2>/dev/null || git -C "$1" apply "$2"
}
apply Silicon/Arm/Mu_Tiano "$M/Platforms/Samsung/r9qPkg/DualBoot/ArmMmuLib-keep-live-blocks.patch"
for p in UsbBus BdsWait Tools-Conf PdbPointer PageDebug; do apply $B "$M/Resources/MuPatches/$p.patch"; done
for p in Timer GcdAttribute; do apply Silicon/Arm/Mu_Tiano "$M/Resources/MuPatches/$p.patch"; done
[ -x "$V/bin/python3" ] || { python3 -m venv "$V"; "$V/bin/pip" install -q -r pip-requirements.txt "setuptools<70"; }
export PATH=$V/bin:$PATH
(cd BootShim/AARCH64 && make -s CREATE_FDT_POINTER=0 FDT_POINTER_ADDRESS=0x0 UEFI_BASE=0x9FC00000 UEFI_SIZE=0x00300000)
python3 Platforms/Samsung/r9qPkg/PlatformBuild.py --update -t RELEASE
python3 Platforms/Samsung/r9qPkg/PlatformBuild.py TARGET=RELEASE FD_BASE=0x9FC00000 FD_SIZE=0x00300000 FD_BLOCKS=0x300 DEVICE_MODEL=
sha256sum Build/r9qPkg/RELEASE_CLANGPDB/FV/R9Q_UEFI.fd
