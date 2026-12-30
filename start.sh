#!/usr/bin/env bash
# Unified one-command launcher for aistudio-api (Linux / macOS / Android Termux).

set -euo pipefail

PROJECT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]:-$0}")" && pwd)"
cd "$PROJECT_ROOT"

PORT="${AISTUDIO_PORT:-8080}"
HOST="${AISTUDIO_HOST:-127.0.0.1}"
while [ "$#" -gt 0 ]; do
  case "$1" in
    --host)
      if [ "$#" -lt 2 ] || [ -z "${2:-}" ]; then
        echo "错误: --host 需要指定监听地址" >&2
        exit 1
      fi
      HOST="$2"
      shift 2
      ;;
    --port)
      if [ "$#" -lt 2 ] || [ -z "${2:-}" ]; then
        echo "错误: --port 需要指定端口号" >&2
        exit 1
      fi
      PORT="$2"
      shift 2
      ;;
    -h|--help)
      echo "用法: bash start.sh [--host 127.0.0.1] [--port 8080]"
      exit 0
      ;;
    *)
      shift
      ;;
  esac
done

# Verify local IPC signer supports stdio IPC mode (catches missing or stale HTTP-mode binaries)
signer_ready() {
  local bin="${PROJECT_ROOT}/waa-signer/bin/waa-signer"
  [ -x "$bin" ] || return 1
  local check_out
  check_out="$("$bin" -check 2>/dev/null || true)"
  [[ "$check_out" == *'"mode":"ipc"'* ]]
}

# Auto-heal: if virtual env or local IPC signer is missing/incompatible, run install.sh first
if [ ! -x "${PROJECT_ROOT}/.venv/bin/python" ]; then
  echo "[start] 检测到尚未完成初始化，正在自动执行安装..."
  bash "${PROJECT_ROOT}/install.sh"
elif ! signer_ready; then
  echo "[start] 检测到本地 WAA IPC 签名器缺失或为旧版/不兼容二进制，正在自动重新构建..."
  bash "${PROJECT_ROOT}/waa-signer/build.sh"
fi

if [ -n "${PREFIX:-}" ] && [[ "${PREFIX}" == *"/com.termux"* ]]; then
  case ":$PATH:" in
    *":${PREFIX}/bin:"*) ;;
    *) export PATH="${PREFIX}/bin:$PATH" ;;
  esac
else
  for d in "${HOME}/.local/bin" "${HOME}/.cargo/bin"; do
    if [ -d "$d" ]; then
      case ":$PATH:" in
        *":$d:"*) ;;
        *) export PATH="$d:$PATH" ;;
      esac
    fi
  done
fi

echo "[start] 正在启动 aistudio-api (监听: ${HOST}:${PORT}, 管理面板: http://localhost:${PORT})..."
if [ -z "${AISTUDIO_WEB_PASSWORD:-}" ] && [ -z "${AISTUDIO_ADMIN_PASSWORD:-}" ]; then
  echo "[start] 错误: 未设置管理控制台密码 (AISTUDIO_WEB_PASSWORD)。" >&2
  echo "[start] 出于安全考虑，本服务不再允许无鉴权启动，且不会自动生成密码。" >&2
  echo "[start] 请设置后再启动，例如: AISTUDIO_WEB_PASSWORD=your-secret bash start.sh" >&2
  exit 1
fi
exec uv run --no-sync python main.py server --host "${HOST}" --port "${PORT}"
