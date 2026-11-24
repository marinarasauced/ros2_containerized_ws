#!/usr/bin/env bash
set -euo pipefail

USERNAME=${USERNAME:-dev}
DEV_ROOT=${DEV_ROOT:-/home/dev}
U=$(id -u "${USERNAME}")
G=$(id -g "${USERNAME}")

while read -r target; do
    target=$(printf '%b' "${target}")
    case "${target}" in "${DEV_ROOT}"/*) ;; *) continue ;; esac
    d=${target}
    while [ "${d}" != ${DEV_ROOT} ] && [ "${d}" != / ]; do
        [ "$(stat -c %u "${d}")" = 0 ] && chown "${U}:${G}" "${d}"
        d=$(dirname "${d}")
    done
done < <(findmnt -rn -o TARGET)

shopt -s nullglob
for gid in $(stat -c %g /dev/dri/card* /dev/dri/renderD* 2>/dev/null | sort -u); do
    name=$(getent group "${gid}" | cut -d: -f1 || true)
    if [ -z "${name}" ]; then
        name="dri${gid}"
        groupadd -g "${gid}" "${name}"
    fi
    usermod -aG "${name}" "${USERNAME}"
done
shopt -u nullglob

export HOME="${DEV_ROOT}"
as_user() { setpriv --reuid "${U}" --regid "${G}" --init-groups -- "$@"; }

if [ "${1:-}" = "--blueprint" ]; then
    shift
    as_user workspace ${WORKSPACE_ARGS:-} || echo "entrypoint : blueprint failed (the command starts anyway)" >&2
fi


if [ "${MPS:-0}" = 1 ]; then
    as_user sh -c 'mkdir -p /tmp/nvidia-mps-log && CUDA_MPS_LOG_DIRECTORY=/tmp/nvidia-mps-log nvidia-cuda-mps-control -d' \
        || echo "entrypoint : the MPS daemon did not start" >&2
fi

[ "$#" -gt 0 ] || set -- zsh -i
exec setpriv --reuid "${U}" --regid "${G}" --init-groups -- "$@"
