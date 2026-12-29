# OpenDesign Releases

Official prebuilt binary distribution for **OpenDesign** (Rust-powered AI Design Agent TUI & CLI).

This repository hosts release binaries and the installer only.

## Quick Install (macOS & Linux)

```bash
curl -fsSL https://raw.githubusercontent.com/fihaaade/open-design-releases/main/install.sh | sh
```

Install a specific version or custom directory:

```bash
OPEN_DESIGN_VERSION=v0.1.0 OPEN_DESIGN_INSTALL_DIR="$HOME/.local/bin" \
  curl -fsSL https://raw.githubusercontent.com/fihaaade/open-design-releases/main/install.sh | sh
```

## Supported Targets

- `aarch64-apple-darwin` (macOS Apple Silicon)
- `x86_64-apple-darwin` (macOS Intel)
- `x86_64-unknown-linux-gnu` (Linux x86_64)

## Getting Started

```bash
# Launch the 1.0 full-screen TUI (offline demo mode)
open-design tui --demo-mock

# Launch with a real model API key
export DEEPSEEK_API_KEY=...
open-design tui --model deepseek-flash --provider deepseek

# Or authenticate via OAuth
open-design auth login codex
open-design tui --oauth codex
```

## Updating

OpenDesign automatically checks this repository for new releases on startup and notifies you in the TUI header. To upgrade in place:

```bash
open-design update
```

Or run `/update` directly inside the TUI.
