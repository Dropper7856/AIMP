#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "$(readlink -f -- "${BASH_SOURCE[0]}")")" && pwd)"
ELECTRON_DIR="${SCRIPT_DIR}/AIMP.Electron"
ELECTRON_BIN="${ELECTRON_DIR}/node_modules/.bin/electron"

if [[ ! -x "${ELECTRON_BIN}" ]]; then
  echo "Error: Electron binary not found at ${ELECTRON_BIN}" >&2
  exit 1
fi

if [[ ! -f "${ELECTRON_DIR}/api/AIMP.Launcher.exe" ]]; then
  echo "Error: AIMP.Launcher.exe not found at ${ELECTRON_DIR}/api/AIMP.Launcher.exe" >&2
  exit 1
fi

unset ELECTRON_RUN_AS_NODE
export PATH="/usr/bin:${PATH}"

# When launched via Steam/Aurora Launch Options (`aimp-linux -- %command%`),
# strip the trailing `%command%` arguments so Electron doesn't receive them,
# and reuse the configured Proton binary if AIMP_PROTON_BIN isn't set.
ELECTRON_ARGS=()
AFTER_SEP=0
for arg in "$@"; do
  if [[ ${AFTER_SEP} -eq 0 ]]; then
    if [[ "${arg}" == "--" ]]; then
      AFTER_SEP=1
      continue
    fi
    ELECTRON_ARGS+=("${arg}")
  else
    if [[ -z "${AIMP_PROTON_BIN:-}" && -x "${arg}" && "$(basename -- "${arg}")" == "proton" ]]; then
      export AIMP_PROTON_BIN="${arg}"
    fi
  fi
done

if [[ -z "${SteamClientLaunch:-}" && -z "${AURORA_OVERLAY_PORT:-}" ]]; then
  if pgrep -x aurora >/dev/null 2>&1 && ! pgrep -x steamhost >/dev/null 2>&1 && ! pgrep -x steam >/dev/null 2>&1; then
    echo "Note: Aurora is running without an active steamhost. For Steam features under Aurora, either launch Alien: Isolation through Aurora (Launch Options: aimp-linux -- %command%) or start Steam." >&2
  fi
fi

cd "${ELECTRON_DIR}"
exec "${ELECTRON_BIN}" . "${ELECTRON_ARGS[@]}"
