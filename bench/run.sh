#!/usr/bin/env bash
# Compares mqtt.blood with MQTT.js and rumqttc on one local Mosquitto. Needs Docker, Node.js and Rust.
# Usage: bench/run.sh [ROUNDS]
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
work=$(mktemp -d)
container=
cleanup() {
    if [[ -n "$container" ]]; then docker stop -t 3 "$container" >/dev/null || true; fi
    rm -rf -- "$work"
}
trap cleanup EXIT

# The library and the benchmark, side by side in a workspace.
mkdir "$work/blood"
(cd "$here/.." && tar cf - --exclude .blood --exclude .git --exclude bench --exclude docs .) | (mkdir "$work/blood/mqtt" && cd "$work/blood/mqtt" && tar xf -)
cp -R "$here/blood" "$work/blood/bench"
toolchain=$(sed -n 's/^ *toolchain: //p' "$here/../package.blood")
sed '/^ *toolchain:/d' "$here/../package.blood" > "$work/blood/mqtt/package.blood"
rm "$work/blood/mqtt/package.lock"
cat > "$work/blood/workspace.blood" <<W
Workspace {
    members: ["mqtt", "bench"]
    toolchain: $toolchain
}
W
(cd "$work/blood" && blood pkg lock >/dev/null && blood build bench.main -o "$work/bench-blood")
cp -R "$here/js" "$work/js" && (cd "$work/js" && npm install --silent --no-audit --no-fund)
cp -R "$here/rust" "$work/rust" && (cd "$work/rust" && cargo build --release --quiet)

printf 'listener 1883\nallow_anonymous true\nmax_queued_messages 0\nmax_inflight_messages 1000\nset_tcp_nodelay true\n' > "$work/mosquitto.conf"
chmod 755 "$work" && chmod 644 "$work/mosquitto.conf"
container=$(docker run --rm -d --name mqtt-blood-bench -v "$work/mosquitto.conf:/mosquitto/config/mosquitto.conf:ro" -p 127.0.0.1:38873:1883 eclipse-mosquitto:2.1.4-alpine)
sleep 2
export MQTT_BENCH_URL=mqtt://127.0.0.1:38873
for ((i = 0; i < ${1:-5}; i++)); do
    # In a new order each time: whoever runs later meets a busier broker and a warmer computer.
    for who in $(printf 'blood\njs\nrust\n' | sort -R); do
        case "$who" in
            blood) "$work/bench-blood" ;;
            js) node "$work/js/bench.js" ;;
            rust) "$work/rust/target/release/mqtt-bench" ;;
        esac | tee -a "$work/results"
    done
done
echo
python3 - "$work/results" <<'PY'
import collections, json, statistics, sys
rows = collections.defaultdict(list)
for line in open(sys.argv[1]):
    r = json.loads(line)
    for key in ("per_second", "p50_us", "p99_us"):
        if key in r:
            rows[(r["workload"], key, r["client"])].append(r[key])
clients = ["mqtt.blood", "mqtt.blood, one task", "MQTT.js", "rumqttc"]
print("| Median of", len(next(iter(rows.values()))), "rounds |", " | ".join(clients), "|")
print("|---|" + "---:|" * len(clients))
for workload, key in dict.fromkeys((w, k) for w, k, _ in rows):
    unit = {"per_second": "messages/s", "p50_us": "median, µs", "p99_us": "99th percentile, µs"}[key]
    print(f"| {workload}, {unit} |", " | ".join(f"{statistics.median(rows[(workload, key, c)]):,.0f}" if rows[(workload, key, c)] else "" for c in clients), "|")
PY
