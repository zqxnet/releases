<picture>
  <source media="(prefers-color-scheme: dark)" srcset="assets/zqx-logo.svg">
  <img alt="ZQX" src="assets/zqx-logo-light.svg" height="44">
</picture>

**Zero Trust. Quantum Safe. Universal eXchange.**

[ZQX](https://zqxnet.com) is a zero-trust fabric network. It connects your computers, servers and cloud workloads securely, from all locations.

- Each connection uses pinned mutual TLS 1.3 with the hybrid post-quantum `X25519MLKEM768` key exchange (X25519 and FIPS 203 ML-KEM-768).
- Nodes connect directly when they can, and through a ZQX relay when they cannot.
- Access rules decide who can reach what. A new network starts with one rule that allows every connection inside it. When you replace that rule, a request that no rule permits is refused.

This repository has the official ZQX installers, packages and user guides. To manage your network, users and access rules, log in to the ZQX console at [console.zqxnet.com](https://console.zqxnet.com).

## Downloads

The installers and packages for Windows, macOS and Linux are on the [releases page](https://github.com/zqxnet/releases/releases/latest).

| Platform | Download | Contents |
| :--- | :--- | :--- |
| **Windows (installer, recommended)** | [`zqx-setup.exe`](https://zqxnet.com/download/windows) | One small file for Intel, AMD and ARM: it downloads the newest full setup, checks its signature and starts it |
| **Windows (full setup)** | [`zqx-setup-x86_64.exe`](https://github.com/zqxnet/releases/releases/latest/download/zqx-setup-x86_64.exe) | Setup wizard and silent installer: tray app, service, CLI, Wintun |
| **Windows on ARM (full setup)** | [`zqx-setup-arm64.exe`](https://github.com/zqxnet/releases/releases/latest/download/zqx-setup-arm64.exe) | The same setup, for ARM64 nodes |
| **Windows (portable)** | [`zqx-windows-x86_64.zip`](https://github.com/zqxnet/releases/releases/latest/download/zqx-windows-x86_64.zip) | Zip archive: tray app (`zqx-tray.exe`), service, CLI, Wintun driver |
| **macOS (installer)** | [`zqx-macos-arm64.pkg`](https://github.com/zqxnet/releases/releases/latest/download/zqx-macos-arm64.pkg) | Installer package: `ZQX.app`, the `zqxd` LaunchDaemon (virtual adapter) and the CLI in `/usr/local/bin` |
| **macOS (disk image)** | [`zqx-macos-arm64.dmg`](https://github.com/zqxnet/releases/releases/latest/download/zqx-macos-arm64.dmg) | Disk image with the installer package (`Install ZQX.pkg`) |
| **macOS (app)** | [`zqx-macos-arm64-app.zip`](https://github.com/zqxnet/releases/releases/latest/download/zqx-macos-arm64-app.zip) | The menu bar app bundle (`ZQX.app`) |
| **macOS (CLI)** | [`zqx-macos-arm64.tar.gz`](https://github.com/zqxnet/releases/releases/latest/download/zqx-macos-arm64.tar.gz) | Command-line binaries (`zqx`, `zqxd`) |
| **Linux** | [`zqx-linux-amd64.tar.gz`](https://github.com/zqxnet/releases/releases/latest/download/zqx-linux-amd64.tar.gz) | Static x86_64 binaries (`zqx`, `zqxd`) for any Linux with kernel 3.2 or later, with or without glibc |

For the installation steps, refer to the [installation guide](docs/installation.md). For the commands, refer to the [CLI reference](docs/cli-reference.md).

To run your own controller, free, refer to [Run your own controller](docs/self-hosted-controller.md).

## Quick start

### 1. Add a node to your network

In the [console](https://console.zqxnet.com), choose **Nodes** > **Add node**. The dialog has two tabs:

- **This computer:** download the installer for your system, install it, and log in.
- **A server** (Linux): copy one line and run it on the server. It installs ZQX and joins your network.

On a node that has ZQX, run `sudo zqx up`, or select **Log in…** from the ZQX icon in the menu bar or the tray. With a key from the console:

```bash
sudo zqx up --auth-key zqx_key_...
```

### 2. Check the node and its peers

```bash
zqx status                      # this node
zqx peers                       # the other nodes
zqx ping <peer name or IP>      # a ping over the network
zqx netcheck                    # UDP, the relay and the NAT
```

## Plans and licence

ZQX is proprietary software, with free and paid plans. The price is per **user**. The Personal plan's hosted xnet holds up to 50 nodes. The xnets on your own controller have no node limit.

| Plan | Users | Controller | Main features |
| :--- | :--- | :--- | :--- |
| **Personal** | **Free, up to 10 users** | ZQX hosted (`console.zqxnet.com`), and one controller of your own | Fabric DNS; 50 nodes in the hosted xnet, no limit in the xnets on your own controller |
| **Starter** | Per user, per month | ZQX hosted | Team SSO, detailed access rules, Fabric DNS |
| **Premium** | Per user, per month | ZQX hosted | SIEM audit log streaming, sharing across xnets |
| **Enterprise** | Per user and **per controller** | **Self-hosted controllers** and ZQX hosted | Sovereign, on-premises and air-gapped controllers (14-day evaluation mode), 100G throughput, custom SLA |

For the full terms, refer to the [End-User License Agreement](LICENSE), the [Terms of Service](https://zqxnet.com/terms) and the [Privacy Policy](https://zqxnet.com/privacy). For Enterprise controller licences, write to [sales@zqxnet.com](mailto:sales@zqxnet.com).

ZQX includes open-source components. Their licences are in [THIRD-PARTY-NOTICES.txt](THIRD-PARTY-NOTICES.txt).
