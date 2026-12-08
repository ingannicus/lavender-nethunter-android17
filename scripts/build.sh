#!/usr/bin/env bash
# Build riproducibile del kernel NetHunter per Redmi Note 7 / 7S (lavender)
# Base: crdroidandroid/android_kernel_xiaomi_sdm660 branch 17.0 (Android 17 / crDroid 13.1)
#
# Uso:
#   ./scripts/build.sh            # compila vanilla + nethunter e crea i due zip
#   ./scripts/build.sh nethunter  # solo NetHunter
#   ./scripts/build.sh vanilla    # solo controllo "solo ROM"
#
# Richiede: git, curl, unzip, zip, python3, make, bison, flex, bc, libssl-dev,
#           gcc/g++ dell'host, ~15 GB liberi.
set -euo pipefail

# ---------------------------------------------------------------- parametri ---
KERNEL_REPO="https://github.com/crdroidandroid/android_kernel_xiaomi_sdm660"
KERNEL_BRANCH="17.0"
KERNEL_COMMIT="b684c466c"          # commit usato per le build pubblicate
DEFCONFIG="vendor/xiaomi/sdm660_defconfig"
DEVICE_CONFIG="arch/arm64/configs/vendor/xiaomi/lavender.config"
CLANG_VER="r416183b"               # dichiarata in build.config.common del repo kernel
CLANG_TAG="android-12.0.0_r1"      # tag AOSP che contiene quella cartella
AK3_REPO="https://github.com/osm0sis/AnyKernel3"

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
WORK="${WORK:-$ROOT/.work}"
SRC="$WORK/kernel"
TC="$WORK/clang-$CLANG_VER"
MODES=("$@"); [ ${#MODES[@]} -eq 0 ] && MODES=(vanilla nethunter)

export JOBS="${JOBS:-$(nproc)}"

log() { printf '\n\033[1m== %s\033[0m\n' "$*"; }

# ------------------------------------------------------------ toolchain ------
if [ ! -x "$TC/bin/clang" ]; then
  log "scarico clang-$CLANG_VER (toolchain ufficiale del kernel)"
  mkdir -p "$TC"
  curl -fL -o "$WORK/clang.tar.gz" \
    "https://android.googlesource.com/platform/prebuilts/clang/host/linux-x86/+archive/refs/tags/$CLANG_TAG/clang-$CLANG_VER.tar.gz"
  tar xzf "$WORK/clang.tar.gz" -C "$TC"
fi
export PATH="$TC/bin:$PATH"
export LD_LIBRARY_PATH="$TC/lib:$TC/lib64"
"$TC/bin/clang" --version | head -1

# ------------------------------------------------------------ sorgente -------
if [ ! -d "$SRC/.git" ]; then
  log "clono il kernel (circa 1,5 GB)"
  git clone --depth 50 -b "$KERNEL_BRANCH" "$KERNEL_REPO" "$SRC"
fi
( cd "$SRC" && git checkout -q "$KERNEL_COMMIT" 2>/dev/null || git fetch -q --depth 50 origin "$KERNEL_BRANCH" )

log "applico le patch NetHunter"
for p in "$ROOT"/patches/*.patch; do
  if ( cd "$SRC" && git apply --check "$p" 2>/dev/null ); then
    ( cd "$SRC" && git apply "$p" ) && echo "applicata: $(basename "$p")"
  elif ( cd "$SRC" && git apply --reverse --check "$p" 2>/dev/null ); then
    echo "già applicata: $(basename "$p")"
  else
    echo "ATTENZIONE: $(basename "$p") non applicabile" >&2; exit 1
  fi
done

# ------------------------------------------------------------ firmware ------
# ath9k_htc chiede ath9k_htc/htc_9271-1.4.0.fw (fallback htc_9271.fw): senza,
# la chiavetta non parte. Lo incorporiamo nel kernel con CONFIG_EXTRA_FIRMWARE,
# cosi' il pacchetto non dipende dal firmware scritto in /vendor dalla ROM.
log "preparo il firmware AR9271"
FW_URL="https://git.kernel.org/pub/scm/linux/kernel/git/firmware/linux-firmware.git/plain/ath9k_htc/htc_9271-1.4.0.fw"
mkdir -p "$SRC/firmware/ath9k_htc"
if [ ! -s "$SRC/firmware/ath9k_htc/htc_9271-1.4.0.fw" ]; then
  curl -fL -o "$SRC/firmware/ath9k_htc/htc_9271-1.4.0.fw" "$FW_URL"
fi
cp -f "$SRC/firmware/ath9k_htc/htc_9271-1.4.0.fw" "$SRC/firmware/htc_9271.fw"

# ------------------------------------------------------------ AnyKernel3 -----
if [ ! -d "$WORK/AnyKernel3/.git" ]; then
  git clone --depth 1 "$AK3_REPO" "$WORK/AnyKernel3"
fi
cp "$ROOT/anykernel/anykernel.sh" "$WORK/AnyKernel3/anykernel.sh"

MFLAGS=(ARCH=arm64 CC=clang CLANG_TRIPLE=aarch64-linux-gnu- CROSS_COMPILE=aarch64-linux-gnu- LLVM=1 LLVM_IAS=1)

build_one() {
  local mode=$1 out="$WORK/out-$1" lv
  case "$mode" in
    vanilla)   lv="-SouthWest-NG-0.17.3-dynamic" ;;     # identica alla ROM: serve da controllo
    nethunter) lv="-nethunter-by-drhacker-0.17.4" ;;
    *) echo "modo sconosciuto: $mode" >&2; exit 1 ;;
  esac
  rm -rf "$out"; mkdir -p "$out"

  log "[$mode] config"
  ( cd "$SRC" && make O="$out" "${MFLAGS[@]}" "$DEFCONFIG" >/dev/null )
  ( cd "$SRC" && ./scripts/kconfig/merge_config.sh -m -O "$out" "$out/.config" "$DEVICE_CONFIG" >/dev/null )
  if [ "$mode" = nethunter ]; then
    ( cd "$SRC" && ./scripts/kconfig/merge_config.sh -m -O "$out" "$out/.config" "$ROOT/configs/nethunter.config" >/dev/null )
  fi
  ( cd "$SRC" && make O="$out" "${MFLAGS[@]}" olddefconfig >/dev/null )
  # la stringa di versione deve restare compatibile con la ROM (nessun modulo esterno)
  sed -i "s|^CONFIG_LOCALVERSION=.*|CONFIG_LOCALVERSION=\"$lv\"|" "$out/.config"
  if [ "$mode" = nethunter ]; then
    sed -i 's|^CONFIG_ANDROID_PARANOID_NETWORK=y|# CONFIG_ANDROID_PARANOID_NETWORK is not set|' "$out/.config"
  fi

  log "[$mode] compilo (LTO + CFI attivi come nel kernel della ROM)"
  ( cd "$SRC" && make O="$out" "${MFLAGS[@]}" -j"$JOBS" Image.gz-dtb )

  log "[$mode] pacchetto con AnyKernel3"
  rm -rf "$WORK/ak-$mode"; cp -a "$WORK/AnyKernel3" "$WORK/ak-$mode"
  rm -rf "$WORK/ak-$mode/.git"
  cp "$out/arch/arm64/boot/Image.gz-dtb" "$WORK/ak-$mode/Image.gz-dtb"
  local name="kernel-lavender-$mode-$(date +%Y%m%d).zip"
  ( cd "$WORK/ak-$mode" && rm -f "$ROOT/$name" && zip -r9 "$ROOT/$name" . >/dev/null )
  ( cd "$ROOT" && sha256sum "$name" )
}

for m in "${MODES[@]}"; do build_one "$m"; done
log "fatto: zip nella root del repo (non committarli: vanno nelle release)"
