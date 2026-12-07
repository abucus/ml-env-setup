#!/usr/bin/env bash
set -euo pipefail

cd -- "$(dirname -- "${BASH_SOURCE[0]}")"

usage() {
    printf '%s\n' "Usage: bash setup.sh [install | lock [uv lock options] | check]"
}

action=${1:-install}
if (($#)); then
    shift
fi
case "$action" in
    lock) ;;
    install|check)
        if (($#)); then
            usage >&2
            exit 2
        fi
        ;;
    -h|--help) usage; exit 0 ;;
    *) usage >&2; exit 2 ;;
esac

if [[ $(uname -s) != Linux || $(uname -m) != x86_64 ]]; then
    printf '%s\n' "This configuration targets Linux x86_64 (WSL2 Ubuntu on your PC)." >&2
    exit 1
fi

# Keep an active Conda/venv or a user-wide uv override from redirecting sync.
export UV_PROJECT_ENVIRONMENT="$PWD/.venv"

if [[ $action == check ]]; then
    exec "$UV_PROJECT_ENVIRONMENT/bin/python" verify.py --require-cuda
fi

uv_version=$(sed -nE 's/^required-version = "==([0-9]+\.[0-9]+\.[0-9]+)"$/\1/p' pyproject.toml)
if [[ -z $uv_version ]]; then
    printf '%s\n' "Set an exact [tool.uv] required-version in pyproject.toml." >&2
    exit 1
fi

uv_bin=$(command -v uv || true)
installed_uv_version=
if [[ -n $uv_bin ]]; then
    installed_uv_version=$("$uv_bin" --version | cut -d ' ' -f 2)
fi
if [[ $installed_uv_version != "$uv_version" ]]; then
    uv_bin="$PWD/.tools/uv-$uv_version/uv"
    if [[ ! -x $uv_bin ]]; then
        installer=$(mktemp)
        trap 'rm -f -- "$installer"' EXIT
        curl -fsSL "https://astral.sh/uv/$uv_version/install.sh" -o "$installer"
        UV_UNMANAGED_INSTALL="$(dirname -- "$uv_bin")" sh "$installer"
    fi
fi

case "$action" in
    lock)
        "$uv_bin" lock --managed-python --no-build "$@"
        ;;
    install)
        "$uv_bin" sync --managed-python --locked --no-build
        "$UV_PROJECT_ENVIRONMENT/bin/python" verify.py --require-cuda
        ;;
esac
