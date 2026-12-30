#!/bin/bash
# Check an image: ./test.sh [image]
set -euo pipefail

IMAGE=${1:-localhost/gh-ci-runner:26.04}
id=$(podman run -d --systemd=always "$IMAGE")
trap 'podman rm -f -t 5 "$id" >/dev/null' EXIT

# "degraded" is accepted: some units cannot start in a container.
state=
for _ in $(seq 60); do
    state=$(podman exec "$id" timeout 60 systemctl is-system-running --wait 2>/dev/null || true)
    [[ $state = running || $state = degraded ]] && break
    sleep 1
done
echo "systemd: $state"
[[ $state = running || $state = degraded ]]

podman exec -i -u runner -w /home/runner "$id" bash -euo pipefail <<'EOF'
. /etc/os-release
echo "$PRETTY_NAME"
[ "$VERSION_ID" = 26.04 ]
[ "$(sudo -n id -u)" = 0 ]
node --version
npm --version
corepack --version
composer --version
php --version | head -1
git --version
python3 -c 'import yaml'
for command in curl file unzip xz zip; do command -v "$command"; done
# Installing a package and starting its service is what most jobs begin with.
sudo apt-get update -qq
sudo apt-get install -y -qq cron >/dev/null
sudo systemctl restart cron
systemctl is-active cron
EOF
echo "OK"
