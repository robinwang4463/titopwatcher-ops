#!/usr/bin/env bash
set -euo pipefail
fail() { echo "$*" >&2; exit 1; }
[[ $# == 1 && $1 =~ ^(start|stop|status)$ ]] || fail "Usage: bash service.sh start|stop|status"
action=$1
[[ $action == status || $EUID == 0 ]] || fail "Requires root"
watcher=TiTopWatcher.service
streamer=TiTopStreamer.service
for unit in "$watcher" "$streamer"; do
    systemctl show "$unit" -p Id -p LoadState -p ActiveState -p SubState -p WorkingDirectory -p UnitFileState
done
dir=$(systemctl show "$watcher" -p WorkingDirectory --value)
other=$(systemctl show "$streamer" -p WorkingDirectory --value)
[[ -n $dir && $dir == "$other" && -d $dir ]] || fail "Missing services or mismatched working directories"
if [[ $action == stop ]]; then
    for unit in "$streamer" "$watcher"; do
        systemctl stop "$unit"
        [[ $(systemctl show "$unit" -p ActiveState --value) == inactive ]] || fail "$unit did not stop"
        echo "$unit inactive"
    done
    exit 0
fi
# 只读取管理台地址，不输出整份配置或引擎的授权回调。
url=$(python3 -I - "$dir/conf/server.json" <<'PY'
import json,sys
with open(sys.argv[1], encoding="utf-8") as file:
    web=json.load(file)["web_server"]
host=web["host"]
if host in ("0.0.0.0","::"): host="127.0.0.1" if host=="0.0.0.0" else "::1"
if ":" in host: host="["+host+"]"
scheme="https" if web.get("ssl",{}).get("enable") else "http"
print(f"{scheme}://{host}:{int(web['port'])}")
PY
)
ready() {
    systemctl is-active --quiet "$watcher" &&
        curl -q -fsS --noproxy '*' --max-time 2 "$url/api/v1/appName" 2>/dev/null |
        python3 -I -c 'import json,sys; r=json.load(sys.stdin); sys.exit(not (r["code"]==200 and "appName" in r["data"]))' 2>/dev/null
}
if [[ $action == start ]]; then
    systemctl start "$watcher"
    deadline=$((SECONDS+30))
    until ready; do
        (( SECONDS < deadline )) || fail "Management API unavailable: $url"
        sleep 1
    done
    systemctl start "$streamer"
    sleep 2
fi
ready || fail "Management API unavailable: $url"
echo "Management API ready: $url"
systemctl is-active --quiet "$streamer" || fail "TiTopStreamer not running; check logs and license"
echo "Both services active"
