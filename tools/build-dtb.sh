#!/bin/sh
# Compile a device tree against a kernel source tree without building a kernel.
# Usage: build-dtb.sh KERNEL_TREE FILE.dts OUT.dtb
set -eu
k=$1; src=$2; out=$3
tmp=$(mktemp); trap 'rm -f "$tmp"' EXIT
cpp -nostdinc -undef -D__DTS__ -x assembler-with-cpp \
	-I "$k/arch/arm64/boot/dts/qcom" -I "$k/arch/arm64/boot/dts" \
	-I "$k/include" "$src" "$tmp"
dtc -@ -I dts -O dtb -i "$k/arch/arm64/boot/dts/qcom" \
	-Wno-unit_address_vs_reg -Wno-avoid_unnecessary_addr_size \
	-Wno-graph_child_address -Wno-simple_bus_reg -Wno-interrupt_provider \
	-Wno-unique_unit_address -o "$out" "$tmp"
