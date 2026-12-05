#!/usr/bin/env bash
set -euo pipefail

VERSION="${1:?usage: build-native-packages.sh <version> <tag> <ofscc> <runtime> <out-dir>}"
TAG="${2:?usage: build-native-packages.sh <version> <tag> <ofscc> <runtime> <out-dir>}"
OFSCC_BIN="${3:?usage: build-native-packages.sh <version> <tag> <ofscc> <runtime> <out-dir>}"
RUNTIME_OBJ="${4:?usage: build-native-packages.sh <version> <tag> <ofscc> <runtime-object> <out-dir>}"
OUT_DIR="${5:?usage: build-native-packages.sh <version> <tag> <ofscc> <runtime> <out-dir>}"
# runtime sem libc (o `ofs build` liga sem libc por padrao no Linux): pasta com magma_nolibc.o
# (x86-64, obrigatorio) e magma_nolibc_aarch64.o, gerados por regen_magma_nolibc.sh. Sem eles o
# pacote instalado cai sempre para a libc (e --nolibc falha com "runtime nao encontrado").
NOLIBC_DIR="${NOLIBC_DIR:?defina NOLIBC_DIR (pasta com magma_nolibc.o, de src/packaging/linux/regen_magma_nolibc.sh)}"
for nl in magma_nolibc.o magma_nolibc_aarch64.o; do
  [ -s "$NOLIBC_DIR/$nl" ] || { echo "falta $NOLIBC_DIR/$nl (rode src/packaging/linux/regen_magma_nolibc.sh)" >&2; exit 1; }
done
mkdir -p "$OUT_DIR"
OUT_DIR="$(cd "$OUT_DIR" && pwd)"

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)"
PKG_NAME="obsidian-fault-script"
SUMMARY="Obsidian Fault Script self-hosted compiler and standard library"
DESCRIPTION="Obsidian Fault Script (OFS) language toolchain: command wrapper, self-hosted native compiler, runtime library, standard library, and compiler sources."
LICENSE_NAME="Apache-2.0"
ARCH_DEB="amd64"
ARCH_RPM="x86_64"
ARCH_ARCH="x86_64"

need() {
  if ! command -v "$1" >/dev/null 2>&1; then
    echo "missing required tool: $1" >&2
    exit 1
  fi
}

install_payload() {
  local dest="$1"
  install -d "$dest/usr/bin"
  install -d "$dest/usr/lib/ofs"
  install -d "$dest/usr/share/ofs/stdlib"
  install -d "$dest/usr/share/ofs/tools"
  install -d "$dest/usr/share/ofs/ofscc"
  install -d "$dest/usr/share/ofs/ofscc-src"
  install -d "$dest/usr/share/doc/$PKG_NAME"
  install -d "$dest/usr/share/licenses/$PKG_NAME"

  sed "s/__OFS_VERSION__/${VERSION}/g" "$ROOT/src/packaging/linux/ofs" > "$dest/usr/bin/ofs"
  install -m 0755 "$OFSCC_BIN" "$dest/usr/lib/ofs/ofscc"
  install -m 0644 "$RUNTIME_OBJ" "$dest/usr/lib/ofs/magma.o"
  install -m 0644 "$NOLIBC_DIR/magma_nolibc.o" "$dest/usr/lib/ofs/magma_nolibc.o"
  install -m 0644 "$NOLIBC_DIR/magma_nolibc_aarch64.o" "$dest/usr/lib/ofs/magma_nolibc_aarch64.o"
  install -m 0644 "$ROOT/src/packaging/linux/ir_hoist.awk" "$dest/usr/lib/ofs/ir_hoist.awk"
  ln -s ../lib/ofs/ofscc "$dest/usr/bin/ofscc"
  chmod 0755 "$dest/usr/bin/ofs"

  cp "$ROOT"/ofs/stdlib/*.ofs "$dest/usr/share/ofs/stdlib/"
  cp "$ROOT"/ofs/tools/*.ofs "$dest/usr/share/ofs/tools/"
  cp "$ROOT"/ofs/ofscc/fileio.ofs "$dest/usr/share/ofs/ofscc/"
  cp -r "$ROOT"/ofs/bootstrap/* "$dest/usr/share/ofs/ofscc-src/"
  install -m 0644 "$ROOT/docs/legal/LICENSE" "$dest/usr/share/licenses/$PKG_NAME/LICENSE"
  install -m 0644 "$ROOT/README.md" "$dest/usr/share/doc/$PKG_NAME/README.md" 2>/dev/null || true
}

build_deb() {
  need dpkg-deb
  local work="$OUT_DIR/deb-root"
  rm -rf "$work"
  install_payload "$work"
  install -d "$work/DEBIAN"
  cat > "$work/DEBIAN/control" <<EOF
Package: $PKG_NAME
Version: $VERSION
Section: devel
Priority: optional
Architecture: $ARCH_DEB
Maintainer: Obsidian Fault Script <noreply@github.com>
Depends: clang, libc6
Description: $SUMMARY
 $DESCRIPTION
EOF
  dpkg-deb --build --root-owner-group "$work" "$OUT_DIR/ofs-debian-ubuntu-x64-installer-${TAG}.deb"
}

build_rpm() {
  need rpmbuild
  local top="$OUT_DIR/rpmbuild"
  local payload="$OUT_DIR/rpm-payload"
  rm -rf "$top" "$payload"
  install_payload "$payload"
  mkdir -p "$top/BUILD" "$top/BUILDROOT" "$top/RPMS" "$top/SOURCES" "$top/SPECS" "$top/SRPMS"
  tar czf "$top/SOURCES/$PKG_NAME-$VERSION.tar.gz" -C "$payload" .
  cat > "$top/SPECS/$PKG_NAME.spec" <<EOF
Name:           $PKG_NAME
Version:        $VERSION
Release:        1%{?dist}
Summary:        $SUMMARY
License:        $LICENSE_NAME
URL:            https://github.com/Samwns/Obsidian-Fault-Script
Source0:        %{name}-%{version}.tar.gz
Requires:       clang
# o strip do host nao le o objeto AArch64 (magma_nolibc_aarch64.o) e os .o sao runtime: sem strip
%global __strip /bin/true
%global __os_install_post %{nil}

%description
$DESCRIPTION

%prep

%build

%install
mkdir -p %{buildroot}
tar xzf %{SOURCE0} -C %{buildroot}

%files
/usr/bin/ofs
/usr/bin/ofscc
/usr/lib/ofs/ofscc
/usr/lib/ofs/magma.o
/usr/lib/ofs/magma_nolibc.o
/usr/lib/ofs/magma_nolibc_aarch64.o
/usr/lib/ofs/ir_hoist.awk
/usr/share/ofs/stdlib
/usr/share/ofs/tools
/usr/share/ofs/ofscc
/usr/share/ofs/ofscc-src
/usr/share/doc/$PKG_NAME
/usr/share/licenses/$PKG_NAME/LICENSE
EOF
  rpmbuild --define "_topdir $top" -bb "$top/SPECS/$PKG_NAME.spec"
  cp "$top/RPMS/$ARCH_RPM"/*.rpm "$OUT_DIR/ofs-fedora-x64-installer-${TAG}.rpm"
}

build_arch() {
  need bsdtar
  need zstd
  local work="$OUT_DIR/arch-root"
  rm -rf "$work"
  install_payload "$work"
  local installed_size
  installed_size="$(du -sb "$work" | awk '{print $1}')"
  cat > "$work/.PKGINFO" <<EOF
pkgname = $PKG_NAME
pkgbase = $PKG_NAME
pkgver = $VERSION-1
pkgdesc = $SUMMARY
url = https://github.com/Samwns/Obsidian-Fault-Script
builddate = $(date +%s)
packager = Obsidian Fault Script CI
size = $installed_size
arch = $ARCH_ARCH
license = $LICENSE_NAME
depend = clang
EOF
  # Igual ao makepkg: o pacman le os membros pelo nome exato (".PKGINFO", "usr/bin/ofs"), entao o
  # tar recebe os nomes um a um, SEM o "./" que `bsdtar -cf pacote .` poe em todos (com ele o
  # pacman dava "faltando metadados do pacote"). Donos root (uid/gid 0), .MTREE em gzip com
  # md5 e sha256, e .MTREE/.PKGINFO como primeiros membros.
  local own=(--uid 0 --gid 0 --uname root --gname root)
  (cd "$work" && find . -mindepth 1 ! -name .MTREE -print0 | LC_ALL=C sort -z \
    | LANG=C bsdtar "${own[@]}" -cnf - --format=mtree \
        --options='!all,use-set,type,uid,gid,mode,time,size,md5,sha256,link' --null --files-from - \
    | gzip -c -f -n > .MTREE)
  # lista completa (pastas e arquivos) sem o "./"; -n: so o que esta na lista, sem recursao
  (cd "$work" && { printf '.MTREE\0.PKGINFO\0'; find . -mindepth 1 ! -name .MTREE ! -name .PKGINFO -printf '%P\0' | LC_ALL=C sort -z; } \
    | LANG=C bsdtar "${own[@]}" -cnf - --null --files-from - \
    | zstd -c -q -T0 -19 > "$OUT_DIR/ofs-arch-x64-installer-${TAG}.pkg.tar.zst")
}

mkdir -p "$OUT_DIR"
build_deb
build_rpm
build_arch
ls -lh "$OUT_DIR"/*"${TAG}"*
