#!/bin/sh
# Install a built qm2mod-dkms .deb, check that DKMS builds the module for
# every installed kernel headers tree, then remove the package again.
# For CI containers: they run the runner's kernel, so the module is built
# for the distribution's packaged headers instead.
#
# Usage: packaging/debian/test-install.sh DEB
set -eu

deb=$(cd "$(dirname "$1")" && pwd)/$(basename "$1")
version=$(dpkg-deb -f "$deb" Version)
version=${version%-*}

apt-get install -y "$deb"

found=0
for kdir in /lib/modules/*/build; do
    [ -d "$kdir" ] || continue
    found=1
    kver=$(basename "$(dirname "$kdir")")
    echo "== $kver"
    dkms status -m qm2mod -v "$version" -k "$kver" | grep -q installed ||
        dkms install -m qm2mod -v "$version" -k "$kver"
    modinfo -F vermagic "$(find "/lib/modules/$kver" -name 'qm2mod.ko*' |
        head -n 1)"
done
[ "$found" = 1 ] || { echo "no kernel headers under /lib/modules" >&2; exit 1; }

apt-get remove -y qm2mod-dkms
if [ -n "$(dkms status -m qm2mod)" ]; then
    echo "qm2mod is still registered with DKMS after removal" >&2
    exit 1
fi
echo "install, build and removal OK"
