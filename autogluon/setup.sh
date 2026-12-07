#!/usr/bin/env bash
set -euo pipefail

cd -- "$(dirname -- "${BASH_SOURCE[0]}")"
export UV_PROJECT_ENVIRONMENT="$PWD/.venv"

action=${1:-install}
if (($#)); then
    shift
fi
case "$action" in
    lock) ;;
    install) (($# == 0)) || exit 2 ;;
    *) printf '%s\n' 'Usage: bash setup.sh [install | lock [uv lock options]]' >&2; exit 2 ;;
esac

if [[ $(uname -s) != Linux || $(uname -m) != x86_64 ]]; then
    printf '%s\n' 'This configuration targets Linux x86_64.' >&2
    exit 1
fi

uv_version=$(sed -nE 's/^required-version = "==([0-9]+\.[0-9]+\.[0-9]+)"$/\1/p' pyproject.toml)
uv_bin="$PWD/../.tools/uv-$uv_version/uv"
if [[ ! -x $uv_bin ]]; then
    installer=$(mktemp)
    trap 'rm -f -- "$installer"' EXIT
    curl -fsSL "https://astral.sh/uv/$uv_version/install.sh" -o "$installer"
    UV_UNMANAGED_INSTALL="$(dirname -- "$uv_bin")" sh "$installer"
fi

if [[ $action == lock ]]; then
    "$uv_bin" lock --managed-python --no-build "$@"
else
    "$uv_bin" sync --managed-python --locked --no-build
    "$UV_PROJECT_ENVIRONMENT/bin/python" -m ipykernel install --user \
        --name wsl-autogluon-tabular --display-name 'AutoGluon Tabular'
fi
