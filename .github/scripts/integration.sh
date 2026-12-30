#!/usr/bin/env bash
# Runs live_tests.blood on a real broker, and those with TLS on both TLS layers.
# Run from the package root: integration.sh {mosquitto|emqx} [test flags]
# Everything it starts is temporary, bound to loopback, and stopped at the end.
set -euo pipefail
umask 077
export BLOOD_NO_VERDICT_CACHE=1
broker=${1:-}
shift || true
work=$(mktemp -d)
container=
proxy=
cleanup() {
    if [[ -n "$proxy" ]]; then kill "$proxy" 2>/dev/null && wait "$proxy" 2>/dev/null || true; fi
    if [[ -n "$container" ]]; then docker stop -t 3 "$container" >/dev/null || true; fi
    rm -rf -- "$work"
}
trap cleanup EXIT

# A certificate authority of our own, and a certificate for localhost.
(
    cd "$work"
    openssl req -x509 -newkey ec -pkeyopt ec_paramgen_curve:P-256 -nodes -subj /CN=BloodLocalTestCA -days 2 \
        -keyout ca.key -out ca.crt -addext 'basicConstraints=critical,CA:TRUE' -addext 'keyUsage=critical,keyCertSign,cRLSign'
    openssl req -newkey ec -pkeyopt ec_paramgen_curve:P-256 -nodes -subj /CN=localhost -keyout server.key -out server.csr
    printf '%s\n' 'subjectAltName=DNS:localhost' 'basicConstraints=critical,CA:FALSE' 'keyUsage=critical,digitalSignature' \
        'extendedKeyUsage=serverAuth' > extensions
    openssl x509 -req -in server.csr -days 2 -CA ca.crt -CAkey ca.key -CAcreateserial -out server.crt -extfile extensions
) 2>"$work/openssl.log" || { cat "$work/openssl.log" >&2; exit 1; }
chmod 755 "$work"
chmod 644 "$work"/server.* "$work/ca.crt"

wait_for_port() {
    for ((i=0; i<120; i++)); do
        # A broker in a container only listens once it answers a connect request.
        if python3 - "$1" <<'PY' 2>/dev/null; then return 0; fi
import socket, sys
s = socket.create_connection(("127.0.0.1", int(sys.argv[1])), 1)
s.settimeout(1)
s.sendall(bytes.fromhex("100d00044d5154540402003c0001") + b"w")
sys.exit(0 if s.recv(4)[:1] == b"\x20" else 1)
PY
        sleep 0.5
    done
    echo "port $1 doesn't answer" >&2
    docker logs "$container" >&2 || true
    return 1
}

case "$broker" in
    mosquitto)
        base=38880
        password=$(openssl rand -hex 16)
        cat > "$work/mosquitto.conf" <<CONF
allow_anonymous true
password_file /tmp/passwords
listener 1883
listener 8883
certfile /work/server.crt
keyfile /work/server.key
listener 8083
protocol websockets
listener 8084
protocol websockets
certfile /work/server.crt
keyfile /work/server.key
CONF
        chmod 644 "$work/mosquitto.conf"
        container=$(docker run --rm -d --name "mqtt-blood-mosquitto" -v "$work:/work:ro" \
            -p "127.0.0.1:$((base+3)):1883" -p "127.0.0.1:$((base+5)):8883" \
            -p "127.0.0.1:$((base+6)):8083" -p "127.0.0.1:$((base+7)):8084" \
            eclipse-mosquitto:2.1.4-alpine sh -c "mosquitto_passwd -b -c /tmp/passwords tester $password && chown mosquitto /tmp/passwords && exec mosquitto -c /work/mosquitto.conf")
        export MQTT_TEST_LOGIN="mqtt://tester:$password@127.0.0.1:$((base+3))"
        path=/
        ;;
    emqx)
        base=38890
        container=$(docker run --rm -d --name "mqtt-blood-emqx" -v "$work:/work:ro" \
            -e EMQX_LISTENERS__SSL__DEFAULT__SSL_OPTIONS__CERTFILE=/work/server.crt -e EMQX_LISTENERS__SSL__DEFAULT__SSL_OPTIONS__KEYFILE=/work/server.key \
            -e EMQX_LISTENERS__WSS__DEFAULT__SSL_OPTIONS__CERTFILE=/work/server.crt -e EMQX_LISTENERS__WSS__DEFAULT__SSL_OPTIONS__KEYFILE=/work/server.key \
            -p "127.0.0.1:$((base+3)):1883" -p "127.0.0.1:$((base+5)):8883" -p "127.0.0.1:$((base+6)):8083" -p "127.0.0.1:$((base+7)):8084" \
            emqx/emqx:6.2.4)
        path=/mqtt
        ;;
    *) echo "Usage: bash $0 {mosquitto|emqx} [blood test flags]" >&2; exit 2 ;;
esac

wait_for_port "$((base+3))"
python3 .github/scripts/faults.py "$((base+8))" "$((base+3))" &
proxy=$!
export MQTT_TEST_BROKER="$broker"
export MQTT_TEST_URL="mqtt://127.0.0.1:$((base+3))"
export MQTT_TEST_TLS="mqtts://localhost:$((base+5))"
export MQTT_TEST_WS="ws://127.0.0.1:$((base+6))$path"
export MQTT_TEST_WSS="wss://localhost:$((base+7))$path"
export MQTT_TEST_CA="$work/ca.crt"
export MQTT_TEST_FAULTS="mqtt://127.0.0.1:$((base+8))"
wait_for_port "$((base+8))"
if [[ -n "${MQTT_TEST_RUN:-}" ]]; then
    bash -c "$MQTT_TEST_RUN"
else
    blood test live_tests.blood --timeout 100 "$@"
    # The tests that use TLS, again on AWS-LC. In a copy, because Blood only takes C code from `deps`, and there
    # everyone who installs mqtt would have to allow it.
    mkdir "$work/awslc"
    tar cf - --exclude .blood --exclude .git --exclude bench --exclude docs . | tar xf - -C "$work/awslc"
    cd "$work/awslc"
    perl -pi -e 's/^    deps: \[\n/$&        Dep { name: "tls.awslc", source: .Blood, allow_ffi: true, caps: [.Fs, .Random] }\n/' package.blood
    perl -pi -e 's/tls\.Unaudited/tls.awslc.Sys, tls.awslc.Live/' live_tests.blood
    grep -q 'tls\.awslc' package.blood
    grep -q 'tls\.awslc\.Live' live_tests.blood
    blood pkg lock
    for name in "every transport" "refused logins and certificates"; do
        blood test live_tests.blood --timeout 100 -k "$name"
    done
fi
