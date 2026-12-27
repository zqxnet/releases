# ZQX installation and deployment guide

This guide tells how to install ZQX on Windows, macOS and Linux.

The files are on the [releases page](https://github.com/zqxnet/releases/releases/latest). The Windows installer `zqx-setup.exe` has its own link in the table.

| System | Use | Download |
| --- | --- | --- |
| Windows | Install for all users, with the service and the tray (recommended) | [`zqx-setup.exe`](https://zqxnet.com/download/windows) |
| Windows | The full setup, for a PC with no internet access and for scripts | `zqx-setup-x86_64.exe` or `zqx-setup-arm64.exe` |
| Windows | Portable, without the setup wizard | `zqx-windows-x86_64.zip` or `zqx-windows-arm64.zip` |
| macOS | Full fabric IP routing (recommended) | `zqx-macos-arm64.dmg` (open `Install ZQX.pkg` in it), or `zqx-macos-arm64.pkg` |
| macOS | The app only | `zqx-macos-arm64-app.zip` (move `ZQX.app` to `Applications`) |
| macOS | The command line only | `zqx-macos-arm64.tar.gz` |
| Linux | The binaries and a systemd service | `zqx-linux-amd64.tar.gz` |
| Docker, Kubernetes | A node in a container | The image `ghcr.io/zqxnet/zqx:<version>` |

## Windows

### Option 1: setup wizard (recommended)

1. Download [`zqx-setup.exe`](https://zqxnet.com/download/windows). It is the same file for Intel, AMD and ARM.
2. Open it. It downloads the newest full setup, checks its signature and starts it.

The PC must reach `github.com` and `release-assets.githubusercontent.com` over HTTPS. The installer uses the proxy settings of Windows. If it can't connect, it tells you why, and links to the full setup.

**The full setup:** use `zqx-setup-x86_64.exe` (Intel and AMD) or `zqx-setup-arm64.exe` (Windows on ARM) for a PC with no internet access, and for [scripts](#silent-installation). It is the same setup that the installer downloads.

**What the setup does:**
- It installs the binaries (`zqx.exe`, `zqxd.exe`, `zqx-tray.exe`) and the Wintun adapter driver, with its licence (`WINTUN-LICENSE.txt`), in `C:\Program Files\ZQX`. The open-source notices (`THIRD-PARTY-NOTICES.txt`) are in the same folder.
- It adds `C:\Program Files\ZQX` to the system `PATH`.
- It registers and starts the Windows service `ZQXD` (`zqxd install-service`). The service restarts if it fails. The setup tells you if the service cannot start.
- It adds a Windows Firewall rule (group `ZQX`) that lets peers reach `zqxd.exe` over UDP. Thus nodes can connect directly, not through the relay. Uninstallation removes the rule.
- It keeps the persistent state in `C:\ProgramData\ZQX`.
- It adds shortcuts in the Start menu and on the desktop, and starts the tray app `zqx-tray.exe`.

**Access to the service:**
- The CLI and the tray talk to the service through the protected named pipe `\\.\pipe\ProtectedPrefix\Administrators\ZQX\zqxd`.
- All local users who are logged in can read the status, on the desktop and over SSH.
- Changes (`zqx up`, `zqx down`, profile changes) need a member of the Administrators group. The command prompt does not have to be elevated.
- A `zqxd.exe` that you start without elevation cannot make that pipe. Set `ZQX_PIPE` (for example `\\.\pipe\zqxd-dev`) for both `zqxd` and `zqx`.

**To add the PC to your xnet:**
- **With your account:** select **Log in…** from the ZQX tray icon. Your browser opens: log in, and that is all.
- **With a key:** in the console, choose **Add node** > **A server**, and copy the line. Then select **Join with a key…** from the tray icon. The tray offers to join with the copied key.
- A user who is not an administrator can log in a PC that has not joined, from the PC's own screen (not over Remote Desktop). **Log out** in the tray menu logs out the person: the PC stays in its xnet. **Log in…** also shows on a PC that joined with a key and has no person. **Reset…** makes the PC leave its xnet.
- A PC with no label and no person shows, in the tray menu, when it loses access. After that time it shows **Needs identity**. **Log in…**, or a label from an admin, gives the access back.
- **Login expiry:** from 14 days before your login on the PC expires, the tray menu shows "Log in again before `<date>`" and **Log in again…**, with a notice at 14, 3 and 1 days. After the expiry the PC is logged out and keeps the access of its labels: **Log in again…** gives your access back.
- **Node expiry** (if your xnet uses it): from 14 days before the date, the tray menu says when the PC expires. An administrator renews it in the console; after the date the PC has no access until then.

**The tray icon:**
- Four corner dots and a green Q: connected.
- A Z between the corners, with a dimmed Q: connecting.
- A grey Q: disconnected.
- Each peer in its menu can copy its IP or name, or open its web service.

**To check the service,** run `sc.exe query ZQXD` or `zqx status`. In PowerShell, use `sc.exe`, because `sc` is a different command. If the service is missing or stopped, open PowerShell as administrator and run `zqx service install`. This registers and starts the service.

### Silent installation

For Microsoft Intune, SCCM or Group Policy, use the full setup. `zqx-setup.exe` has no silent mode.

```cmd
zqx-setup-x86_64.exe /VERYSILENT /SUPPRESSMSGBOXES /NORESTART
```

### Option 2: portable archive

Download `zqx-windows-x86_64.zip` or `zqx-windows-arm64.zip`. Extract it to a directory, and run the installer script:

```powershell
powershell -ExecutionPolicy Bypass -File .\install.ps1
```

## macOS

### Option 1: installer package (recommended)

1. Download `zqx-macos-arm64.dmg`, and open it.
2. Open `Install ZQX.pkg`. The macOS Installer starts.

The disk image holds the same package as `zqx-macos-arm64.pkg`. When the package opens from the disk image, macOS does not ask for access to the Downloads folder.

**What the package does:**
- It installs `ZQX.app` in `/Applications`.
- It makes links to the CLI binaries (`zqx`, `zqxd`) in `/usr/local/bin`.
- It adds `/usr/local/bin` to the system `PATH` (`/etc/paths.d/zqx`).
- It installs the `zqxd` LaunchDaemon (`/Library/LaunchDaemons/com.zqxnet.zqxd.plist`).
  - The daemon runs as root, so that it can make the `utun` virtual adapter.
  - It starts at boot, and restarts if it stops.
  - Its log is `/var/log/zqxd.log`. The system rotates the log.
- It keeps the node identity and state in `/Library/Application Support/ZQX`. Only root can read this directory.
- It starts the menu bar app.

**The menu bar icon:**
- Four corner dots and a Q: connected.
- A badge on the icon: connected, but something needs attention. The menu says what, and the next item fixes it.
- A Z drawn between the corners: connecting, or waiting for an administrator to approve this Mac.
- A dimmed icon: switched off, or not joined to a fabric.
- A slash through the icon: the ZQX service (`zqxd`) is not running.

**The menu:**
- The switch at the top connects and disconnects this Mac.
- **This Mac** shows the node's fabric address. Click it to copy the address.
- **Peers** opens a submenu of the other nodes: a green dot when a node is online, a ring when it is offline. Each node has its own submenu, with **Open** for a web service, **Copy IP Address** and **Copy Name**.
- **Log In…** opens your browser: log in, and that is all. A user who is not an administrator can log in this Mac from its own screen. The menu shows **Connected** and, on the next line, **Logged in as** you or **Not logged in**.
- **Join with Auth Key…** opens a window for a pre-auth key, the controller and the node name. The app sends the key to `zqxd` once, and does not save it.
- **Log Out…** (a Mac that a person logged in) logs out the person: the Mac stays in its xnet, with its fabric IP and labels. After a login from another computer, the menu shows who logged in, with **Log Out…**.
- **Log In…** also shows on a Mac that joined with a key and has no person: it adds the person.
- **Login expiry:** from 14 days before your login on this Mac expires, the icon has a badge, and the menu shows "Log in again before `<date>`" with **Log In Again…**. After the expiry the Mac is logged out and keeps the access of its labels; **Log In Again…** gives your access back.
- **Node expiry** (if your xnet uses it): from 14 days before the date, the menu says when this Mac expires. An administrator renews it in the console.
- A Mac with no label and no person shows, at the top of the menu, when it loses access. After that time it shows **This Mac needs identity**. **Log In…**, or a label from an admin, gives the access back.
- **Reset…** makes the Mac leave its xnet. A login or a new key adds it again, as a new node.
- **Restart ZQX Service…** restarts the LaunchDaemon. macOS asks for an administrator's password.
- **Settings…** (⌘,) has three tabs: **General** (open ZQX at login), **Fabric** (the controller, the node name, the web console) and **Service** (the daemon's status, socket and log).
- **Quit ZQX** closes the app only. This Mac stays connected, because the service keeps running.

**No menu bar icon:** macOS hides icons that do not fit in the menu bar, for example beside the notch. Open ZQX.app again from Finder, Spotlight or Launchpad. This opens Settings.

**Access to the daemon:** `zqx` and the menu bar app use `/var/run/zqx/zqxd.sock` (`root:admin`, mode `0666`).
- All local users can read the status (`zqx status`, `zqx peers`, `zqx ping`, `zqx netcheck`).
- Members of the `admin` group can change it (`zqx up`, `zqx down`, profiles).

**To check the daemon,** run `sudo launchctl print system/com.zqxnet.zqxd` or `zqx status`.

**To install from the command line:**

```bash
sudo installer -pkg zqx-macos-arm64.pkg -target /
```

### Option 2: app only

1. Download `zqx-macos-arm64-app.zip`, and open it.
2. Move `ZQX.app` into the `Applications` folder.

The app alone does not install the LaunchDaemon. The menu bar app then starts `zqxd` as your user. This gives the SOCKS5 proxy and Fabric DNS, but `zqxd` cannot make the virtual adapter. For full fabric IP routing, use the `.pkg`.

### Option 3: command-line binaries

Download `zqx-macos-arm64.tar.gz`. Extract it, and move the binaries:

```bash
tar -xzf zqx-macos-arm64.tar.gz
sudo mv zqx zqxd /usr/local/bin/
```

### Uninstall from macOS

```bash
sudo zqx-uninstall           # keeps the node identity
sudo zqx-uninstall --purge   # also removes the identity, the state and the logs
```

## Linux

The Linux binaries are static: they run on any x86-64 Linux with kernel 3.2 or later, with or without glibc. This includes older systems and network appliances, and distributions such as Alpine.

### Option 1: one-line install (recommended)

Run this on the machine, as root or as a user with `sudo` (x86-64):

```bash
curl -fsSL https://raw.githubusercontent.com/zqxnet/releases/main/install.sh | bash
```

The script:
- downloads the latest release and checks it against the release's SHA-384 digest;
- installs `zqx` and `zqxd` to `/usr/local/bin`;
- makes the `zqx` operator group and adds you to it;
- installs and starts the `zqxd` systemd service (below);
- joins your xnet: it prints a login link. Open it in any browser, on any computer.

To join with a key, copy the line from the console (**Add node** > **A server**). It has the key in it, and the script asks nothing:

```bash
curl -fsSL https://raw.githubusercontent.com/zqxnet/releases/main/install.sh | ZQX_AUTH_KEY=<key> bash
```

The key works one time, for 24 hours. The line stays in the history of your shell.

A self-hosted controller also needs its address:

```bash
curl -fsSL https://raw.githubusercontent.com/zqxnet/releases/main/install.sh | ZQX_AUTH_KEY=<key> ZQX_SERVER=<address> bash
```

On a node that has already joined, run the first line again: the script installs the new release, and the node keeps its identity and its xnet.

### Option 2: by hand

Download `zqx-linux-amd64.tar.gz`. Extract it, and move the binaries:

```bash
tar -xzf zqx-linux-amd64.tar.gz
sudo mv zqx zqxd /usr/local/bin/
```

### Run zqxd as a systemd service

Make the operator group. Its members can change the daemon without `sudo`:

```bash
sudo groupadd --system zqx
```

Make the file `/etc/systemd/system/zqxd.service`:

```ini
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
```

Enable and start the service:

```bash
sudo systemctl daemon-reload
sudo systemctl enable --now zqxd
```

**Access to the daemon:** the service listens on `/var/run/zqx/zqxd.sock` (`root:zqx`, mode `0666`). The table shows who can do what.

| Who | Can do |
| --- | --- |
| All local users | Read: `zqx status`, `zqx peers`, `zqx ip`, `zqx ping`, `zqx netcheck`, `zqx dns status` |
| Members of the `zqx` group | Read, and change: `zqx up`, `zqx down`, `zqx share`, `zqx forward`, profiles |
| root (`sudo`) | Everything |

To let a user change the daemon without `sudo`, add the user to the group. The user must then log in again:

```bash
sudo usermod -aG zqx <user>
```

The daemon checks each change against the user that the kernel reports. Read replies hold no keys or secrets.

Users from a directory (LDAP or Active Directory) can be in the group too, in the directory or in `/etc/group`. The daemon checks the groups of their login session, so they must log in again after the change.

## Containers

The node image is `ghcr.io/zqxnet/zqx:<version>` (Linux x86-64). It holds `zqxd` and the `zqx` command line. Use the version of the latest release, for example `0.21.3`.

**What it does by default:**
- It runs as the user `zqx`, with no extra capabilities.
- It has no virtual adapter (`ZQX_TUN=false`). Apps in the container reach peers through the SOCKS5 proxy on port 1080, or through `--forward`. Peers reach the container's services that you publish with `--service`. `zqx ping` works.
- It keeps its keys and its fabric IP in the volume `/var/lib/zqx`. After a restart it connects again with no key.

**To start a node with Docker,** make a pre-auth key in the console (**Nodes**, **Add a node**), then run:

```bash
docker run -d --name zqx --restart unless-stopped -v zqx-state:/var/lib/zqx -e ZQX_SERVER=fabric.zqxnet.com -e ZQX_AUTH_TOKEN=<key> ghcr.io/zqxnet/zqx:<version>
```

**To check it:**

```bash
docker exec zqx zqx status
```

**With Docker Compose:**

```yaml
services:
  zqx:
    image: ghcr.io/zqxnet/zqx:<version>
    restart: unless-stopped
    environment:
      ZQX_SERVER: fabric.zqxnet.com
      ZQX_AUTH_TOKEN: <key>
    volumes:
      - zqx-state:/var/lib/zqx
volumes:
  zqx-state:
```

**With the virtual adapter** (whole IP packets, the operating system's `ping`), the container runs as root with one capability and the TUN device:

```bash
docker run -d --name zqx --restart unless-stopped --user 0 --cap-add NET_ADMIN --device /dev/net/tun -v zqx-state:/var/lib/zqx -e ZQX_TUN=true -e ZQX_SERVER=fabric.zqxnet.com -e ZQX_AUTH_TOKEN=<key> ghcr.io/zqxnet/zqx:<version>
```

**For a fixed peer port** (direct connections through a firewall), add `-e ZQX_LISTEN=0.0.0.0:<port> -p <port>:<port>/udp`.

Each release also has the image as a file (`zqx-image-linux-amd64.tar.gz`, with its `.sha256`), for a machine that loads images from files with `docker load`.

## Direct connections

Nodes connect directly over UDP when they can. When they cannot, they connect through the ZQX relay. All functions work in both cases.

- **The peer port:** each node selects a random peer port (from 20000 to 32767) when it starts for the first time, and keeps it. Thus the port does not collide with ports that routers often use for themselves.
- **To see the port,** run `zqx netcheck`. It shows the port and how it appears outside your network.
- **On cloud machines,** let your nodes receive UDP from each other. For example, add a security-group rule that permits UDP from the group itself. Or set a fixed port with `ZQX_LISTEN=0.0.0.0:<port>`, and permit that port only.

## Ping and health checks

- **`ping` reaches all peers.**
  - A peer with the virtual adapter replies from its operating system.
  - A peer without it (`--tun false`, a container, a `zqxnode` app) replies from its daemon, if the access rules permit ICMP.
- **Other whole IP packets** need the virtual adapter on both nodes.
- **`zqx ping <peer>`** works from all nodes. It exits with status 1 when no reply comes. Thus you can use it as a health check.

## Open-source notices

ZQX includes open-source components. Their licences are in `THIRD-PARTY-NOTICES.txt`. The table shows where each package puts the file.

| Package | Location |
| --- | --- |
| Windows setup and portable archive | `C:\Program Files\ZQX\THIRD-PARTY-NOTICES.txt`, or the archive root |
| macOS `.pkg` and `.dmg` | `/Applications/ZQX.app/Contents/Resources/THIRD-PARTY-NOTICES.txt` |
| Linux one-line install | `/usr/local/share/doc/zqx/THIRD-PARTY-NOTICES.txt` |
| `.tar.gz` archives | The archive root |

The apps also open it:
- **Windows:** the tray menu, **Open-source notices**.
- **macOS:** the menu bar menu, **About ZQX**, then **Open-Source Notices**.
- **The web console:** the **Open-source notices** link, at `/third-party-notices.txt`.
