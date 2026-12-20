#!/usr/bin/env bash
# Source: zqx-platform `scripts/install.sh`. It is copied to zqxnet/releases
# (`install.sh`), where the one-line install reads it.
#
# Installs the latest ZQX release on a Linux x86-64 machine, runs zqxd as a
# systemd service, and joins the xnet with an auth key that it asks for.
#
# Run on the machine (as root, or as a user with sudo):
#   curl -fsSL https://raw.githubusercontent.com/zqxnet/releases/main/install.sh | bash
#
# A hosted xnet needs only the key: the node finds its controller from the
# key. For a self-hosted controller, give its address:
#   curl -fsSL https://raw.githubusercontent.com/zqxnet/releases/main/install.sh | ZQX_SERVER=<address> bash
# ZQX_VERSION=<x.y.z> installs that release instead of the latest: the one
# that matches a self-hosted controller (its Add a node command sets it).
#
# - The download is checked against the release's SHA-256 digest.
# - The key is read without echo, passed to `zqx up` in the environment (not
#   on the command line), and never written to disk or shell history.
# - The service uses the `zqx` operator group; the user who runs this is
#   added to it (log in again to use `zqx up` and `zqx down` without sudo).

set -euo pipefail

REPO=zqxnet/releases
ASSET=zqx-linux-amd64.tar.gz
SERVER=${ZQX_SERVER:-}
VERSION=${ZQX_VERSION:-}

[ "$(uname -s)" = Linux ] || { echo "This script is for Linux."; exit 1; }
[ "$(uname -m)" = x86_64 ] || { echo "Only x86-64 Linux has a release build ($(uname -m) found)."; exit 1; }
for tool in curl tar sha256sum python3 systemctl; do
  command -v "$tool" >/dev/null || { echo "Missing: $tool"; exit 1; }
done
SUDO=""; [ "$(id -u)" -eq 0 ] || SUDO=sudo
TARGET_USER=${SUDO_USER:-$(id -un)}

WORK=$(mktemp -d); trap 'rm -rf "$WORK"' EXIT
cd "$WORK"

if [ -n "$VERSION" ]; then
  [[ "$VERSION" =~ ^v?[0-9]+\.[0-9]+\.[0-9]+$ ]] || { echo "ZQX_VERSION must be a version such as 0.36.19 ($VERSION given)."; exit 1; }
  echo "== Finding release v${VERSION#v}"
  curl -fsSL "https://api.github.com/repos/$REPO/releases/tags/v${VERSION#v}" -o release.json \
    || { echo "No release v${VERSION#v} in $REPO. Install the release that matches your controller."; exit 1; }
else
  echo "== Finding the latest release"
  curl -fsSL "https://api.github.com/repos/$REPO/releases/latest" -o release.json
fi
read -r TAG DIGEST < <(python3 -I -c '
import json, sys
r = json.load(open("release.json"))
a = [x for x in r["assets"] if x["name"] == sys.argv[1]]
print(r["tag_name"], (a[0].get("digest") or "").removeprefix("sha256:") if a else "")
' "$ASSET")
[ -n "$DIGEST" ] || { echo "No SHA-256 digest published for $ASSET in $TAG."; exit 1; }
echo "   $TAG"

echo "== Downloading and checking $ASSET"
curl -fsSL "https://github.com/$REPO/releases/download/$TAG/$ASSET" -o "$ASSET"
echo "$DIGEST  $ASSET" | sha256sum -c --quiet - || { echo "Checksum mismatch: not installing."; exit 1; }
mkdir pkg && tar -xzf "$ASSET" -C pkg
BIN_DIR=$(dirname "$(find pkg -type f -name zqxd | head -1)")
[ -x "$BIN_DIR/zqxd" ] && [ -x "$BIN_DIR/zqx" ] || { echo "The archive has no zqx/zqxd."; exit 1; }

echo "== Installing to /usr/local/bin"
for b in zqx zqxd; do
  [ -f "$BIN_DIR/$b" ] && $SUDO install -m 0755 "$BIN_DIR/$b" /usr/local/bin/$b
done
# The relay (zqx-stir) is not part of a node: earlier releases installed it.
$SUDO rm -f /usr/local/bin/zqx-stir
NOTICES=$(find pkg -type f -name THIRD-PARTY-NOTICES.txt | head -1)
if [ -n "$NOTICES" ]; then
  $SUDO install -d /usr/local/share/doc/zqx
  $SUDO install -m 0644 "$NOTICES" /usr/local/share/doc/zqx/THIRD-PARTY-NOTICES.txt
fi

echo "== Operator group zqx"
getent group zqx >/dev/null || $SUDO groupadd --system zqx
[ "$TARGET_USER" = root ] || $SUDO usermod -aG zqx "$TARGET_USER"

echo "== systemd service zqxd"
$SUDO tee /etc/systemd/system/zqxd.service >/dev/null <<'UNIT'
[Unit]
Description=ZQX Zero-Trust Fabric Network Daemon
After=network-online.target
Wants=network-online.target

[Service]
Type=simple
ExecStart=/usr/local/bin/zqxd --state auto --operator-group zqx
Restart=always
RestartSec=5
LimitNOFILE=65536

[Install]
WantedBy=multi-user.target
UNIT
$SUDO systemctl daemon-reload
$SUDO systemctl enable --now zqxd >/dev/null
$SUDO systemctl restart zqxd
for _ in $(seq 1 20); do [ -S /var/run/zqx/zqxd.sock ] && break; sleep 0.5; done
[ -S /var/run/zqx/zqxd.sock ] || { echo "zqxd did not start: run 'sudo journalctl -u zqxd'."; exit 1; }
echo "   $(/usr/local/bin/zqxd --version), active"

echo "== Join your xnet"
if [ -n "$SERVER" ]; then
  echo "   Make a key on your controller (Keys & admission), or in the console"
  echo "   (Add node: the part after --auth-key, including any .suffix)."
else
  echo "   In the console: Add node. Copy the key from the command"
  echo "   (the part after --auth-key, including any .suffix)."
fi
[ -z "$SERVER" ] || echo "   Controller: $SERVER"
SERVER_ARG=${SERVER:+--server $SERVER }
read -r -s -p "   Auth key (hidden): " KEY < /dev/tty; echo
if [ -z "$KEY" ]; then
  if $SUDO test -s /var/lib/zqx/zqxd.state; then
    echo "== Done: upgraded. The node keeps its identity and its xnet."
    exit 0
  fi
  echo "No key given. Join later with: sudo zqx up ${SERVER_ARG}--auth-key <key>"
  exit 1
fi
read -r -p "   Node name [$(hostname); it follows the hostname]: " NAME < /dev/tty

# The key reaches `zqx up` on standard input, then in its environment: never
# on a command line (visible to other users in `ps`).
# With no server, `zqx up` asks fabric.zqxnet.com which controllers hold the
# key's xnet (it sends only a hash of the key).
# A name typed here is fixed; with none, the name follows the hostname.
JOIN='IFS= read -r ZQX_AUTH_TOKEN; export ZQX_AUTH_TOKEN; exec /usr/local/bin/zqx up ${1:+--server "$1"} ${2:+--hostname "$2"}'
if $SUDO bash -c "$JOIN" join "$SERVER" "$NAME" <<< "$KEY"; then
  unset KEY
  echo "== Done"
  /usr/local/bin/zqx status | sed -n 2,8p
  [ "$TARGET_USER" = root ] || echo "   Log in again as $TARGET_USER to use zqx up / zqx down without sudo."
else
  unset KEY
  echo "Joining failed. A key can be used up or expired: make a new one in the console and run:"
  echo "   sudo zqx up ${SERVER_ARG}--auth-key <key>"
  exit 1
fi
