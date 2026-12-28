#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
# Programs for the simulation; on Linux or in WSL, from any folder. The results are kept with the
# sources, so this is needed only after a change.
#   sw/build.sh hello    hello.S -> hello.hex, the default program
#   sw/build.sh bios     the project's boot code and BIOS with super.S in place of Linux -> bios.bin
#   sw/build.sh          both
# Needs riscv64-unknown-elf-gcc (Debian: gcc-riscv64-unknown-elf), and make, dtc and python3 for bios.
# CROSS selects another tool prefix. The project's own build folder is not touched.
set -e
SW=$(cd "$(dirname "$0")" && pwd)
ROOT=$(cd "$SW/../.." && pwd)
CROSS=${CROSS:-riscv64-unknown-elf-}
case "${1:-all}" in all|hello|bios) ;; *) echo "Usage: sw/build.sh [hello|bios]" >&2; exit 2 ;; esac
command -v "${CROSS}gcc" > /dev/null || { echo "Cannot find ${CROSS}gcc" >&2; exit 1; }
T=$(mktemp -d)
trap 'rm -r "$T"' EXIT
LINK="-mabi=ilp32 -nostdlib -static -Wl,--build-id=none"

if [ "${1:-all}" != bios ]; then
    ${CROSS}gcc -march=rv32i_zicsr_zifencei $LINK -Wl,-Ttext=0x20720000 "$SW/hello.S" -o "$T/hello.elf"
    ${CROSS}objcopy -O binary -j .text "$T/hello.elf" "$T/hello.bin"
    { echo "@720000"; od -An -v -tx1 "$T/hello.bin"; } > "$SW/hello.hex"
    echo "hello.hex: $(wc -c < "$T/hello.bin") bytes"
fi

if [ "${1:-all}" != hello ]; then
    for d in Makefile boards firmware programmer scripts; do cp -r "$ROOT/$d" "$T/"; done
    make -s -C "$T" CROSS="$CROSS" build/boot.bin build/kianv_angstrom_bios.bin build/hx1k.dtb
    ${CROSS}gcc -march=rv32ima_zicsr_zifencei $LINK -Wl,-Ttext=0x80000000 "$SW/super.S" -o "$T/super.elf"
    ${CROSS}objcopy -O binary -j .text "$T/super.elf" "$T/super.bin"
    printf 'none' > "$T/none.romfs"
    python3 "$T/scripts/pack_flash.py" "$SW/bios.bin" "$T/build/kianv_angstrom_bios.bin" \
        "$T/build/hx1k.dtb" "$T/super.bin" "$T/none.romfs" "$T/build/boot.bin"
fi
