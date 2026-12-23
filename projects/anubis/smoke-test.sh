#!/usr/bin/env bash
set -euo pipefail

image="${1:?usage: smoke-test.sh IMAGE}"

docker run --rm --platform linux/arm/v7 "${image}" --version

cid="$(docker run -d --rm --platform linux/arm/v7 \
	-p 127.0.0.1:18923:8923 \
	-p 127.0.0.1:19090:9090 \
	"${image}")"
trap 'docker rm -f "${cid}" >/dev/null 2>&1 || true' EXIT

ready=0
for _ in $(seq 1 30); do
	if curl -fsS --max-time 2 http://127.0.0.1:19090/healthz >/dev/null 2>&1; then
		ready=1
		break
	fi
	sleep 1
done

if [ "${ready}" != "1" ]; then
	echo "anubis healthz did not become ready" >&2
	docker logs "${cid}" >&2 || true
	exit 1
fi

code="$(curl -sS --max-time 5 -o /dev/null -w '%{http_code}' http://127.0.0.1:18923/ || true)"
if [ "${code}" = "000" ] || [ -z "${code}" ]; then
	echo "anubis main port did not respond" >&2
	docker logs "${cid}" >&2 || true
	exit 1
fi

echo "smoke ok: healthz=200 main_http=${code}"
