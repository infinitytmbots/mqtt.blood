#!/usr/bin/env bash
# Installs the package the way README.md says, from a temporary Git copy, and runs its first program
# against a broker started with README.md's command, on another port. With --public it installs from GitHub.
set -euo pipefail
export GIT_TERMINAL_PROMPT=0
root=$(cd "$(dirname "$0")/../.." && pwd)
work=$(mktemp -d)
container=
cleanup() {
    if [[ -n "$container" ]]; then docker stop -t 3 "$container" >/dev/null || true; fi
    rm -rf -- "$work"
}
trap cleanup EXIT
mkdir "$work/app" "$work/cache"
source_url="https://github.com/infinitytmbots/mqtt.blood"
if [[ "${1:-}" != "--public" ]]; then
    mkdir "$work/repo"
    tar --exclude .blood --exclude .git -C "$root" -cf - . | tar -C "$work/repo" -xf -
    git -C "$work/repo" init -q
    git -C "$work/repo" add -A
    git -C "$work/repo" -c user.name=ci -c user.email=ci@example.invalid commit -qm copy
    git -C "$work/repo" tag v0.1.1
    source_url="file://$work/repo"
    export BLOOD_PKG_ALLOW_LOCAL=1
fi
cd "$work/app"
start=$(python3 - "$root" "$source_url" <<'PY'
import re, sys
from pathlib import Path
readme = Path(sys.argv[1], "README.md").read_text()
toolchain = re.search(r'toolchain: "[^"]+"', Path(sys.argv[1], "package.blood").read_text())[0]
code = re.findall(r"```rust\n(.*?)```", readme, re.S)
manifest = code[0].replace("https://github.com/infinitytmbots/mqtt.blood", sys.argv[2])
Path("package.blood").write_text(manifest.replace('name: "app"\n', f'name: "app"\n    {toolchain}\n'))
Path("main.blood").write_text(code[1].replace("localhost:1883", "localhost:38863"))
print(re.search(r"docker run --rm (.*)", readme)[0].replace("run --rm", "run --rm -d").replace("127.0.0.1:1883:", "127.0.0.1:38863:"))
PY
)
container=$($start)
sleep 2
export BLOOD_PKG_CACHE="$work/cache"
blood pkg lock
blood check
blood run app.main | tee out.txt
grep -qx "home/kitchen/temperature: 21.5" out.txt
