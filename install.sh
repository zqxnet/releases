#!/usr/bin/env bash
# Source: zqx-platform `scripts/install.sh`. It is copied to zqxnet/releases
# (`install.sh`), where the one-line install reads it.
#
# Installs the latest ZQX release on a Linux x86-64 machine, runs zqxd as a
# systemd service, and joins your xnet.
#
# Run on the machine (as root, or as a user with sudo):
#   curl -fsSL https://raw.githubusercontent.com/zqxnet/releases/main/install.sh | bash
# It prints a login link: open it in any browser.
#
# With a join key (the console, Add node, A server gives this line), it asks
# nothing:
#   curl -fsSL https://raw.githubusercontent.com/zqxnet/releases/main/install.sh | ZQX_AUTH_KEY=<key> bash
#
# On a machine that joined before, it installs the new release: the node
# keeps its identity and its xnet.
#
# ZQX_AUTH_KEY=<key>      a join key, for a machine with no browser login.
# ZQX_NODE_NAME=<name>    a fixed node name (default: it follows the hostname).
# ZQX_SERVER=<address>    a self-hosted controller. A hosted xnet needs none:
#                         the node finds its controller from the key.
# ZQX_VERSION=<x.y.z>     that release instead of the latest: the one that
#                         matches a self-hosted controller.
#
# - The download is checked against the release's SHA-384 digest.
#   Everything comes from github.com, not from its API: the API answers only
#   60 anonymous requests in an hour from one address.
# - The key goes to `zqx up` in the environment: not on the command line,
#   which other users can see, and it is not written to disk.
# - The service uses the `zqx` operator group; the user who runs this is
#   added to it (log in again to use `zqx up` and `zqx down` without sudo).

set -euo pipefail

# The whole script is read before it runs: a download that stops half way
# runs nothing.
main() {
  REPO=zqxnet/releases
  ASSET=zqx-linux-amd64.tar.gz
  STATE=/var/lib/zqx/zqxd.state
  SERVER=${ZQX_SERVER:-}
  VERSION=${ZQX_VERSION:-}
  NAME=${ZQX_NODE_NAME:-}
  KEY=${ZQX_AUTH_KEY:-}
  # Only `zqx up` gets the key, not every program that this script starts.
  unset ZQX_AUTH_KEY

  [ "$(uname -s)" = Linux ] || { echo "This script is for Linux. For macOS and Windows: https://github.com/zqxnet/releases/releases/latest"; exit 1; }
  [ "$(uname -m)" = x86_64 ] || { echo "Only x86-64 Linux has a release build ($(uname -m) found)."; exit 1; }
  for tool in curl tar sha384sum systemctl; do
    command -v "$tool" >/dev/null || { echo "This script needs $tool. Install it, then run the script again."; exit 1; }
  done
  SUDO=""
  if [ "$(id -u)" -ne 0 ]; then
    SUDO=sudo
    command -v sudo >/dev/null || { echo "Run this script as root: this machine has no sudo."; exit 1; }
  fi
  TARGET_USER=${SUDO_USER:-$(id -un)}

  WORK=$(mktemp -d); trap 'rm -rf "$WORK"' EXIT
  cd "$WORK"

  if [ -n "$VERSION" ]; then
    [[ "$VERSION" =~ ^v?[0-9]+\.[0-9]+\.[0-9]+$ ]] || { echo "ZQX_VERSION must be a version such as 0.36.19 ($VERSION given)."; exit 1; }
    echo "== Finding release v${VERSION#v}"
    curl -fsSL "https://github.com/$REPO/releases/download/v${VERSION#v}/zqx-release.json" -o release.json \
      || { echo "Couldn't read release v${VERSION#v} of $REPO. Install the release that matches your controller, and check this machine's network."; exit 1; }
  else
    echo "== Finding the latest release"
    curl -fsSL "https://github.com/$REPO/releases/latest/download/zqx-release.json" -o release.json \
      || { echo "Couldn't read the latest release from github.com. Check this machine's network, then run the script again."; exit 1; }
  fi
  TAG=$(release_tag release.json)
  DIGEST=$(file_digest release.json "$ASSET")
  [ -n "$TAG" ] && [ -n "$DIGEST" ] || { echo "No SHA-384 digest published for $ASSET${TAG:+ in $TAG}."; exit 1; }
  echo "   $TAG"

  echo "== Downloading and checking $ASSET"
  curl -fsSL "https://github.com/$REPO/releases/download/$TAG/$ASSET" -o "$ASSET"
  echo "$DIGEST  $ASSET" | sha384sum -c --quiet - || { echo "Checksum mismatch: not installing."; exit 1; }
  mkdir pkg && tar -xzf "$ASSET" -C pkg
  # -f, not -x: a /tmp mounted noexec makes no file executable.
  BIN_DIR=$(dirname "$(find pkg -type f -name zqxd | head -1)")
  [ -f "$BIN_DIR/zqxd" ] && [ -f "$BIN_DIR/zqx" ] || { echo "The archive has no zqx/zqxd."; exit 1; }

  # Before the service starts, which writes a state file on every machine.
  HAD_STATE=
  if $SUDO test -s "$STATE"; then HAD_STATE=1; fi

  echo "== Installing to /usr/local/bin"
  for b in zqx zqxd; do
    $SUDO install -m 0755 "$BIN_DIR/$b" "/usr/local/bin/$b"
  done
  # The relay (zqx-stir) is not part of a node: earlier releases installed it.
  $SUDO rm -f /usr/local/bin/zqx-stir
  NOTICES=$(find pkg -type f -name THIRD-PARTY-NOTICES.txt | head -1)
  if [ -n "$NOTICES" ]; then
    $SUDO install -d /usr/local/share/doc/zqx
    $SUDO install -m 0644 "$NOTICES" /usr/local/share/doc/zqx/THIRD-PARTY-NOTICES.txt
  fi

  getent group zqx >/dev/null || $SUDO groupadd --system zqx
  [ "$TARGET_USER" = root ] || $SUDO usermod -aG zqx "$TARGET_USER"

  echo "== Starting the zqxd service"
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
  $SUDO systemctl enable -q zqxd || { echo "Couldn't turn on the zqxd service: systemd says why above."; exit 1; }
  $SUDO systemctl restart zqxd
  for _ in $(seq 1 20); do [ -S /var/run/zqx/zqxd.sock ] && break; sleep 0.5; done
  [ -S /var/run/zqx/zqxd.sock ] || { echo "zqxd did not start: run 'sudo journalctl -u zqxd'."; exit 1; }
  echo "   $(/usr/local/bin/zqxd --version), active"

  if [ -z "$KEY" ] && [ -n "$HAD_STATE" ] && joined; then
    echo "== Done: upgraded. The node keeps its identity and its xnet."
    exit 0
  fi

  echo "== Joining your xnet"
  if [ -z "$KEY" ] && [ -n "$SERVER" ] && { : > /dev/tty; } 2>/dev/null; then
    printf 'Join key (from Keys & admission on your controller): ' > /dev/tty
    IFS= read -rs KEY < /dev/tty || true
    echo > /dev/tty
  fi
  if [ -z "$KEY" ] && [ -n "$SERVER" ]; then
    echo "A self-hosted controller needs a join key. Make one on it (Keys & admission), then run:"
    echo "   sudo zqx up --server '$SERVER' --auth-key <key>"
    exit 1
  fi
  # The key reaches `zqx up` on standard input, then in its environment:
  # never on a command line (visible to other users in `ps`). With no key,
  # `zqx up` prints a login link and waits for the login.
  # shellcheck disable=SC2016 # expanded by the inner shell
  JOIN='IFS= read -r ZQX_AUTH_TOKEN || true; if [ -n "$ZQX_AUTH_TOKEN" ]; then export ZQX_AUTH_TOKEN; else unset ZQX_AUTH_TOKEN; fi; exec /usr/local/bin/zqx up ${1:+--server "$1"} ${2:+--hostname "$2"}'
  if $SUDO bash -c "$JOIN" join "$SERVER" "$NAME" <<< "$KEY"; then
    [ "$TARGET_USER" = root ] || echo "(Log in again as $TARGET_USER to use zqx up and zqx down without sudo.)"
  else
    echo
    echo "ZQX is installed, but this node has not joined an xnet. To try again:"
    if [ -n "$SERVER" ]; then
      echo "   sudo zqx up --server '$SERVER' --auth-key <key>"
    else
      echo "   sudo zqx up                      to log in with a browser"
      echo "   sudo zqx up --auth-key <key>     with a new key from the console"
    fi
    exit 1
  fi
}

# The fields of zqx-release.json, one on each line: no JSON tool is needed.
json_lines() { tr ',{}[]' '\n\n\n\n\n' < "$1" | sed 's/^[[:space:]]*//'; }

release_tag() {
  json_lines "$1" | sed -n 's/^"version"[[:space:]]*:[[:space:]]*"\([0-9][0-9.]*\)".*/v\1/p' | sed -n 1p
}

# The SHA-384 digest of the file with exactly that name: the first digest
# after its name, and before the next name (its binaries follow it).
file_digest() {
  json_lines "$1" | awk -v want="\"$2\"" '
    /^"name"[ \t]*:/ { v = $0; sub(/^"name"[ \t]*:[ \t]*/, "", v); sub(/[ \t\r]*$/, "", v); on = (v == want) }
    on && !done && match($0, /^"sha384"[ \t]*:[ \t]*"[0-9a-f]+"/) {
      d = $0; sub(/^"sha384"[ \t]*:[ \t]*"/, "", d); sub(/".*$/, "", d); if (length(d) == 96) { print d; done = 1 }
    }'
}

# Whether this node belongs to an xnet: it runs, starts or waits, and does
# not ask for a login. A node that reconnects gets a moment for it.
joined() {
  local s
  for _ in 1 2 3 4 5 6 7 8 9 10; do
    s=$($SUDO /usr/local/bin/zqx status --json 2>/dev/null | tr ',{}' '\n\n\n' | sed -n 's/^[[:space:]]*"backend_state"[[:space:]]*:[[:space:]]*"\([a-z-]*\)".*/\1/p' | sed -n 1p)
    case "$s" in
      needs-login | logging-in) return 1 ;;
      running | waiting-approval | stopped) return 0 ;;
    esac
    sleep 1
  done
  # Still starting: it has a controller to reach, so it joined before.
  [ "$s" = starting ]
}

main "$@"
