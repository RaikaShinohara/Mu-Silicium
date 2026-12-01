#!/bin/bash
# Build the r9q UEFI from this branch (upstream Mu-Silicium with the r9q
# memory table fix) in RELEASE mode, with ArmMmuLib-keep-live-blocks.patch
# applied to Mu_Basecore. Run from anywhere inside a checkout of this branch
# after upstream's ./setup_env.sh. Output:
#   Build/r9qb2Pkg/RELEASE_CLANGPDB/FV/SILICIUM_UEFI.fd  (base 0x9FD00000, 2 MiB)
# For the dual boot: R9Q_FD_BASE=0x9FD00000 R9Q_FD_SIZE=0x200000 dualboot-patch.py ...
# Not tested on the phone yet; the alarm-r9qb2 releases ship branch r9q-dualboot
# (v3.0.1, FD f288bf8e...).
set -euo pipefail
cd "$(git -C "$(dirname "$0")" rev-parse --show-toplevel)"
P=$PWD/Platforms/Samsung/r9qb2Pkg/DualBoot/ArmMmuLib-keep-live-blocks.patch
git submodule update --init --recursive --depth 1
git -C Mu_Basecore apply -R --check "$P" 2>/dev/null || git -C Mu_Basecore apply "$P"
python3 build_uefi.py -d r9qb2 -r RELEASE
sha256sum Build/r9qb2Pkg/RELEASE_CLANGPDB/FV/SILICIUM_UEFI.fd
