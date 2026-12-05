#!/usr/bin/env bash
# Dijalankan otomatis oleh devcontainer (postStartCommand).
set -u
LOG=/tmp/lunar-poststart.log
exec > >(tee -a "$LOG") 2>&1
echo "=== lunar post-start $(date -u) ==="

# Docker daemon (docker-in-docker) kadang belum siap saat postStart jalan.
for i in $(seq 1 60); do
  if docker info >/dev/null 2>&1; then
    echo "docker siap (percobaan $i)"
    break
  fi
  sleep 2
done

docker pull ghcr.io/hiurakiyowoo/xianscan:cpu-latest
docker rm -f lunar >/dev/null 2>&1 || true
docker run -d --init --restart unless-stopped --name lunar \
  -e XIANSCAN_BIND=lan \
  -p 8124:8124 \
  -v lunar-config:/config \
  ghcr.io/hiurakiyowoo/xianscan:cpu-latest

for i in $(seq 1 60); do
  code=$(curl -s -o /dev/null -w '%{http_code}' http://127.0.0.1:8124/health || true)
  if [ "$code" = "200" ] || [ "$code" = "303" ] || [ "$code" = "401" ]; then
    echo "lunar sehat (HTTP $code)"
    break
  fi
  sleep 3
done

echo "TOKEN: $(docker exec lunar /app/xianscan --print-token 2>/dev/null || echo '(belum siap)')"
echo "=== selesai ==="
