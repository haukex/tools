#!/bin/bash
set -euo pipefail

# Intended to be run *inside* the Docker images to install packages

# shellcheck source=/dev/null
source /etc/os-release

case "${VERSION_CODENAME:-$VERSION_ID}" in
    stretch|9)
        sed -i '/stretch-updates/d' /etc/apt/sources.list
        ;&
    buster|bullseye|10|11)
        sed -Ei 's#(https?://)(deb|security)\.debian\.org/#\1archive.debian.org/#g' \
            /etc/apt/sources.list
        ;;
esac

apt-get update
if (( $# )); then
    DEBIAN_FRONTEND=noninteractive apt-get install -y "$@"
fi
