#!/usr/bin/env bash
set -euo pipefail

KERNEL_DIR="${1:?usage: build.sh /path/to/kernel/source [jobs]}"
JOBS="${2:-$(nproc)}"
PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

cd "$KERNEL_DIR"

version_line="$(sed -n '1,5p' Makefile | tr '\n' ' ')"
case "$version_line" in
  *'VERSION = 6'*'PATCHLEVEL = 6'*'SUBLEVEL = 118'*) ;;
  *) echo "Expected Linux 6.6.118, found: $version_line" >&2; exit 1 ;;
esac

for patch_file in "$PROJECT_DIR"/patches/*.patch; do
  echo "Applying $(basename "$patch_file")"
  patch -p1 --forward --batch < "$patch_file"
done

export ARCH=arm64
export LLVM=1
export LLVM_IAS=1
make gki_defconfig

# Droidspaces GKI settings documented for kernels 5.4 and newer.
# CFS_BANDWIDTH and CGROUP_PIDS remain disabled because they break kABI.
./scripts/config --enable SYSVIPC \
  --enable POSIX_MQUEUE \
  --enable IPC_NS \
  --enable PID_NS \
  --enable DEVTMPFS \
  --enable NETFILTER_XT_MATCH_ADDRTYPE \
  --enable USER_NS \
  --enable IP6_NF_NAT \
  --enable IP6_NF_TARGET_MASQUERADE \
  --enable MACVLAN \
  --enable IP_NF_TARGET_REJECT \
  --enable IP6_NF_TARGET_REJECT \
  --enable NETFILTER_XT_TARGET_LOG \
  --enable NETFILTER_XT_MATCH_RECENT \
  --enable IP_SET \
  --enable IP_SET_HASH_IP \
  --enable IP_SET_HASH_NET \
  --enable NETFILTER_XT_SET \
  --enable TMPFS_POSIX_ACL \
  --enable TMPFS_XATTR
make olddefconfig

required_symbols=(
  CONFIG_SYSVIPC CONFIG_POSIX_MQUEUE CONFIG_IPC_NS CONFIG_PID_NS
  CONFIG_DEVTMPFS CONFIG_NETFILTER_XT_MATCH_ADDRTYPE CONFIG_USER_NS
  CONFIG_IP6_NF_NAT CONFIG_IP6_NF_TARGET_MASQUERADE CONFIG_MACVLAN
  CONFIG_IP_NF_TARGET_REJECT CONFIG_IP6_NF_TARGET_REJECT
  CONFIG_NETFILTER_XT_TARGET_LOG CONFIG_NETFILTER_XT_MATCH_RECENT
  CONFIG_IP_SET CONFIG_IP_SET_HASH_IP CONFIG_IP_SET_HASH_NET
  CONFIG_NETFILTER_XT_SET CONFIG_TMPFS_POSIX_ACL CONFIG_TMPFS_XATTR
)
for symbol in "${required_symbols[@]}"; do
  if ! grep -qx "${symbol}=y" .config; then
    echo "Required Droidspaces option did not resolve to y: $symbol" >&2
    exit 1
  fi
done
for symbol in CONFIG_CFS_BANDWIDTH CONFIG_CGROUP_PIDS; do
  if grep -qx "${symbol}=y" .config; then
    echo "$symbol must remain disabled to preserve GKI ABI" >&2
    exit 1
  fi
done

make -j"$JOBS" Image.lz4

mkdir -p "$PROJECT_DIR/dist"
cp arch/arm64/boot/Image.lz4 "$PROJECT_DIR/dist/"
cp .config "$PROJECT_DIR/dist/kernel.config"
printf '%s\n' \
  "kernel_repo=https://github.com/OnePlusOSS/android_kernel_common_oneplus_sm8750" \
  "kernel_ref=oneplus/sm8750_b_16.0.0_oneplus_13" \
  "kernel_version=6.6.118" \
  "kernel_commit=$(git -C "$KERNEL_DIR" rev-parse HEAD)" \
  "kernel_patches=$(cd "$PROJECT_DIR/patches" && printf '%s ' *.patch | sed 's/ $//')" \
  "artifact=Image.lz4 (generic arm64 kernel image; not a flashable boot.img)" \
  > "$PROJECT_DIR/dist/build-info.txt"
