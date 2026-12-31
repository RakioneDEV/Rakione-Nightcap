#!/usr/bin/env bash
# Replaces the GPL libraries of the AppImage build container, so that the package
# can be shipped with closed-source programs:
#   FFmpeg       built here under the LGPL 2.1, with only the decoders that
#                stubs/libmediandk_stub.cc asks for
#   JBIG-KIT, LZO  packaging/gpl_library_stubs.c
#   pciutils     left out; nothing in the package needs it
# Run in the container, after every pacman install and before the build.
set -Eeuo pipefail

readonly VERSION=9.1
readonly SHA256=1a4d394ae63d190a526cd052eb4415c156b5c5e2df37efab41a7de0b8fde2433

[[ "${EUID}" == 0 && ( -f /.dockerenv || -f /run/.containerenv ) ]] || {
  echo "[closed-source] run this only in the disposable build container" >&2
  exit 1
}
root="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
work="$(mktemp -d)"
trap 'rm -rf -- "${work}"' EXIT

pacman -S --noconfirm --needed nasm
for file in libavcodec.so libjbig.so liblzo2.so libpci.so; do
  if owner="$(pacman -Qqo "/usr/lib/${file}" 2>/dev/null)"; then
    pacman -Rdd --noconfirm "${owner}"
  fi
done

curl --fail --location --retry 3 --output "${work}/ffmpeg.tar.xz" \
  "https://ffmpeg.org/releases/ffmpeg-${VERSION}.tar.xz"
echo "${SHA256}  ${work}/ffmpeg.tar.xz" | sha256sum --check --strict
mkdir "${work}/src" "${work}/build"
tar -xf "${work}/ffmpeg.tar.xz" -C "${work}/src" --strip-components=1
options=(--prefix=/usr --disable-everything --disable-autodetect
  --disable-programs --disable-doc --disable-debug --disable-static
  --enable-shared --disable-avformat --disable-avfilter --disable-avdevice
  --disable-swscale --disable-swresample
  --enable-decoder=h264,hevc,vp8,vp9,aac)
(cd "${work}/build" && ../src/configure "${options[@]}")
grep -Fxq '#define FFMPEG_LICENSE "LGPL version 2.1 or later"' "${work}/build/config.h"
make -C "${work}/build" -j"${JOBS:-4}"
make -C "${work}/build" install

cflags=(-shared -fPIC -O2 -Wall -Wextra -Werror)
cc "${cflags[@]}" -DSTUB_JBIG -Wl,-soname,libjbig.so.2.2 \
  -o /usr/lib/libjbig.so.2.2 "${root}/packaging/gpl_library_stubs.c"
cc "${cflags[@]}" -DSTUB_LZO -Wl,-soname,liblzo2.so.2 \
  -o /usr/lib/liblzo2.so.2 "${root}/packaging/gpl_library_stubs.c"
ldconfig

# package_anylinux.sh adds this to the package's licenses.
licenses=/usr/share/licenses/ffmpeg-lgpl
mkdir -p "${licenses}"
cp "${work}/src/COPYING.LGPLv2.1" "${work}/src/LICENSE.md" "${licenses}/"
cat >"${licenses}/README.txt" <<TEXT
FFmpeg ${VERSION}, unmodified, under the LGPL version 2.1 or later.
Source: https://ffmpeg.org/releases/ffmpeg-${VERSION}.tar.xz
SHA-256: ${SHA256}
Configured with: ${options[*]}
TEXT
