#!/usr/bin/env bash
# download-hyperiumos.sh — download, reassemble, and verify HyperiumOS 1.0.0 Installer ISO.
set -euo pipefail

RELEASE_BASE="${HYPERIUMOS_RELEASE_BASE:-https://github.com/futurelordisbadatcoding/futurelordisbadatcoding.github.io/releases/download/v1.0.0}"
ISO_NAME="HyperiumOS-1.0.0-installer-amd64.iso"
PARTS=("part00" "part01" "part02")
DEST_DIR="./HyperiumOS-Download"
KEEP_PARTS=0
WITH_BURNER=0

usage() {
    cat <<'EOF'
Usage: download-hyperiumos.sh [options]

Options:
  --dir <path>     Download directory (default: ./HyperiumOS-Download)
  --with-burner    Also download HyperiumOS-USB-Burner-1.0.0.tar.gz
  --keep-parts     Keep .part00/.part01/.part02 files after reassembling
  -h, --help       Show help
EOF
}

while [ $# -gt 0 ]; do
    case "$1" in
        --dir)         DEST_DIR="${2:?--dir requires a path}"; shift 2 ;;
        --with-burner) WITH_BURNER=1; shift ;;
        --keep-parts)  KEEP_PARTS=1; shift ;;
        -h|--help)     usage; exit 0 ;;
        *)             echo "ERROR: unknown argument: $1" >&2; usage >&2; exit 2 ;;
    esac
done

fetch() {
    local url="$1"
    local out="$2"
    if command -v curl >/dev/null 2>&1; then
        curl -fL --retry 3 --retry-delay 2 -C - -o "${out}" "${url}"
    elif command -v wget >/dev/null 2>&1; then
        wget -c -O "${out}" "${url}"
    else
        echo "ERROR: neither curl nor wget is installed." >&2
        exit 1
    fi
}

mkdir -p "${DEST_DIR}"
cd "${DEST_DIR}"

echo "==> Downloading SHA-256 manifest..."
fetch "${RELEASE_BASE}/${ISO_NAME}.sha256" "${ISO_NAME}.sha256"

for p in "${PARTS[@]}"; do
    part_file="${ISO_NAME}.${p}"
    echo "==> Downloading ${part_file}..."
    fetch "${RELEASE_BASE}/${part_file}" "${part_file}"
done

if [ "${WITH_BURNER}" -eq 1 ]; then
    echo "==> Downloading HyperiumOS-USB-Burner-1.0.0.tar.gz..."
    fetch "${RELEASE_BASE}/HyperiumOS-USB-Burner-1.0.0.tar.gz" "HyperiumOS-USB-Burner-1.0.0.tar.gz"
fi

echo "==> Reassembling ${ISO_NAME}..."
cat "${ISO_NAME}".part* > "${ISO_NAME}"

echo "==> Verifying SHA-256 checksum..."
if command -v sha256sum >/dev/null 2>&1; then
    sha256sum -c "${ISO_NAME}.sha256"
elif command -v shasum >/dev/null 2>&1; then
    expected="$(awk '{print $1}' "${ISO_NAME}.sha256")"
    actual="$(shasum -a 256 "${ISO_NAME}" | awk '{print $1}')"
    [ "${expected}" = "${actual}" ] || { echo "ERROR: checksum mismatch (${actual} != ${expected})" >&2; exit 1; }
    echo "${ISO_NAME}: OK"
else
    echo "WARN: sha256sum/shasum unavailable; skipping checksum verification." >&2
fi

if [ "${KEEP_PARTS}" -eq 0 ]; then
    rm -f "${ISO_NAME}".part*
fi

echo "==> Ready: $(pwd)/${ISO_NAME}"
