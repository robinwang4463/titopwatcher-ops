#!/usr/bin/env bash
# prepare 只生成已校验的版本目录，register 才创建软链接和系统服务。
set -euo pipefail
export LC_ALL=C
umask 022
release=TiTopWatcher-0.1.0
digest=722117faa5677085a7758053b8336df0c24a8833ff9d8ada498872c4c4eef9d1
fail() { echo "$*" >&2; exit 1; }
[[ $# == 2 || $# == 3 ]] || fail "Usage: bash install.sh prepare DIR [ARCHIVE] | register DIR"
action=$1
base=$2
[[ $action == prepare || ( $action == register && $# == 2 ) ]] || fail "Invalid action or arguments"
[[ $EUID == 0 && $(uname -sm) == 'Linux x86_64' && -d /run/systemd/system ]] || fail "Requires root on Linux x86_64 with systemd"
[[ $(getconf GNU_LIBC_VERSION) == glibc* ]] || fail "Requires glibc"
[[ $base =~ ^/[a-zA-Z0-9_./+-]+$ && -d $base && $(realpath -e -- "$base") == "$base" ]] || fail "Use an existing, canonical absolute directory"
# systemd 以 root 启动程序，目录及祖先不能允许其他用户替换其中的文件。
parent=$base
while :; do
    [[ $(stat -c %u "$parent") == 0 ]] && (( (8#$(stat -c %a "$parent") & 0022) == 0 )) || fail "Unsafe directory: $parent"
    [[ $parent != / ]] || break
    parent=$(dirname "$parent")
done
exec 9>/run/titopwatcher-ops.lock
flock -n 9 || fail "Another installation is in progress"
cd "$base"
[[ ! -e TiTopWatcher && ! -L TiTopWatcher ]] || fail "TiTopWatcher already exists"
if [[ $action == prepare ]]; then
    [[ ! -e $release && ! -L $release ]] || fail "Version directory already exists"
    tmp=$(mktemp -d "$base/.ttw.XXXXXXXX")
    trap 'rm -rf -- "$tmp"' EXIT
    if [[ $# == 3 ]]; then
        [[ $3 == /* && -f $3 ]] || fail "Supply an absolute archive path"
        cp -- "$3" "$tmp/package.tar.gz"
    else
        # 官网 HTTPS 入口可能重定向到 HTTP 分发地址，解包前必须核对固定摘要。
        curl -q -fSL --silent --show-error --connect-timeout 12 --max-time 300 --retry 2 \
            --proto '=https,http' --proto-redir '=https,http' --max-redirs 3 --max-filesize 76991002 \
            -o "$tmp/package.tar.gz" "https://www.ttstream.com/download/$release.tar.gz"
    fi
    (cd "$tmp" && echo "$digest  package.tar.gz" | sha256sum -c -)
    tar -xzf "$tmp/package.tar.gz" --no-same-owner -C "$tmp"
    (cd "$tmp/$release/model/preset" && sha256sum -c SHA256SUMS)
    mv -Tn "$tmp/$release" "$release"
    [[ ! -e $tmp/$release ]] || fail "Destination changed during preparation"
    echo "Prepared $base/$release"
    exit 0
fi

[[ -d $release && ! -L $release && -x $release/bin/ttw && -x $release/bin/tts ]] || fail "Missing prepared version"
for unit in TiTopWatcher.service TiTopStreamer.service; do
    state=$(systemctl show -p LoadState --value "$unit")
    [[ $state == not-found ]] || fail "Existing unit: $unit ($state)"
    for root in /etc /run /usr/local/lib /usr/lib /lib; do
        path="$root/systemd/system/$unit"
        [[ ! -e $path && ! -L $path ]] || fail "Existing file: $path"
    done
done
ln -sT "$release" TiTopWatcher
cd TiTopWatcher/bin
bash ./installsystemd.sh
for unit in TiTopWatcher TiTopStreamer; do
    systemctl is-enabled --quiet "$unit"
    [[ $(systemctl show -p WorkingDirectory --value "$unit") == "$base/TiTopWatcher" ]] || fail "Unexpected service directory"
done
echo "Registered. Verify readiness with service.sh status."
