#!/usr/bin/env sh
set -eu

REPO="${OPEN_DESIGN_RELEASE_REPO:-fihaaade/open-design-releases}"
INSTALL_DIR="${OPEN_DESIGN_INSTALL_DIR:-$HOME/.local/bin}"
REQUESTED_VERSION="${OPEN_DESIGN_VERSION:-}"

need_cmd() {
    if ! command -v "$1" >/dev/null 2>&1; then
        echo "Error: required command '$1' not found." >&2
        exit 1
    fi
}

need_cmd curl
need_cmd tar

detect_target() {
    os="$(uname -s)"
    arch="$(uname -m)"

    case "$os" in
        Darwin)
            case "$arch" in
                arm64|aarch64) echo "aarch64-apple-darwin" ;;
                x86_64) echo "x86_64-apple-darwin" ;;
                *) echo "Error: unsupported macOS architecture: $arch" >&2; exit 1 ;;
            esac
            ;;
        Linux)
            case "$arch" in
                x86_64|amd64) echo "x86_64-unknown-linux-gnu" ;;
                *) echo "Error: unsupported Linux architecture: $arch" >&2; exit 1 ;;
            esac
            ;;
        *)
            echo "Error: unsupported operating system: $os" >&2
            exit 1
            ;;
    esac
}

verify_sha256() {
    archive_path="$1"
    expected="$2"
    if command -v sha256sum >/dev/null 2>&1; then
        actual="$(sha256sum "$archive_path" | awk '{print $1}')"
    elif command -v shasum >/dev/null 2>&1; then
        actual="$(shasum -a 256 "$archive_path" | awk '{print $1}')"
    else
        echo "Warning: neither sha256sum nor shasum found; skipping checksum verification." >&2
        return 0
    fi

    if [ "$actual" != "$expected" ]; then
        echo "Error: SHA-256 mismatch for $archive_path" >&2
        echo "  expected: $expected" >&2
        echo "  actual:   $actual" >&2
        exit 1
    fi
}

TARGET="$(detect_target)"

resolve_latest_tag() {
    # Prefer the web redirect on github.com to avoid unauthenticated api.github.com
    # rate limits (60 req/hr per IP) and proxies that restrict api.github.com.
    location="$(curl -fsSI "https://github.com/${REPO}/releases/latest" 2>/dev/null \
        | tr -d '\r' \
        | sed -n 's/^[Ll]ocation:[[:space:]]*//p' \
        | head -n 1 || true)"
    case "$location" in
        */releases/tag/*)
            printf '%s\n' "${location##*/releases/tag/}"
            return 0
            ;;
    esac

    effective_url="$(curl -fsSL -o /dev/null -w '%{url_effective}' \
        "https://github.com/${REPO}/releases/latest" 2>/dev/null || true)"
    case "$effective_url" in
        */releases/tag/*)
            printf '%s\n' "${effective_url##*/releases/tag/}"
            return 0
            ;;
    esac

    api_json="$(curl -fsSL -H "Accept: application/vnd.github+json" -H "User-Agent: open-design-installer" \
        "https://api.github.com/repos/${REPO}/releases/latest")"
    printf '%s\n' "$api_json" \
        | sed -n 's/.*"tag_name"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' \
        | head -n 1
}

if [ -n "$REQUESTED_VERSION" ]; then
    TAG="$REQUESTED_VERSION"
else
    echo "Fetching latest release from $REPO..."
    TAG="$(resolve_latest_tag)"
    if [ -z "$TAG" ]; then
        echo "Error: could not determine latest release tag from $REPO." >&2
        exit 1
    fi
fi

ARCHIVE="open-design-${TAG}-${TARGET}.tar.gz"
BASE_URL="https://github.com/${REPO}/releases/download/${TAG}"

TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT INT TERM

echo "Downloading ${ARCHIVE}..."
curl -fsSL -o "${TMP_DIR}/${ARCHIVE}" "${BASE_URL}/${ARCHIVE}"

echo "Verifying SHA-256 checksum..."
if curl -fsSL -o "${TMP_DIR}/SHA256SUMS.txt" "${BASE_URL}/SHA256SUMS.txt" 2>/dev/null; then
    EXPECTED="$(grep " ${ARCHIVE}\$" "${TMP_DIR}/SHA256SUMS.txt" | awk '{print $1}' | head -n 1 || true)"
    if [ -n "$EXPECTED" ]; then
        verify_sha256 "${TMP_DIR}/${ARCHIVE}" "$EXPECTED"
    else
        echo "Warning: ${ARCHIVE} not listed in SHA256SUMS.txt; skipping verification." >&2
    fi
else
    echo "Warning: SHA256SUMS.txt not found on release; skipping verification." >&2
fi

tar -xzf "${TMP_DIR}/${ARCHIVE}" -C "${TMP_DIR}"

if [ ! -f "${TMP_DIR}/open-design" ]; then
    echo "Error: extracted archive did not contain 'open-design' binary." >&2
    exit 1
fi

mkdir -p "$INSTALL_DIR"
DEST="${INSTALL_DIR}/open-design"
cp "${TMP_DIR}/open-design" "${DEST}.tmp"
chmod +x "${DEST}.tmp"
mv "${DEST}.tmp" "${DEST}"

echo ""
echo "Installed open-design ${TAG} to ${DEST}"
case ":${PATH}:" in
    *":${INSTALL_DIR}:"*) ;;
    *)
        echo ""
        echo "Note: ${INSTALL_DIR} is not in your PATH. Add this to your shell profile:"
        echo "  export PATH=\"${INSTALL_DIR}:\$PATH\""
        ;;
esac
echo "Run 'open-design --version' to verify."
