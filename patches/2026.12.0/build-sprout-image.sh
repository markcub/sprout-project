#!/usr/bin/env bash
set -euo pipefail
umask 077
bundle=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
if (( $# > 1 )); then
    printf 'Usage: %s [arm64|amd64]\n' "$0" >&2
    exit 2
fi
architecture=${1-arm64}
case "$architecture" in
    arm64)
        stock_sha=1e012167d650898aed39e087eeeee982cb1a40122286400e5e11b54ece702a12
        result=home-assistant-sprout-local:2026.12.0-sprout
        ;;
    amd64)
        stock_sha=6bdeff76dcd53d628418b33bc58864c21cf908bedafdec045de0e9802fd431d1
        result=home-assistant-sprout-local:2026.12.0-sprout-amd64
        ;;
    *)
        printf 'Usage: %s [arm64|amd64]\n' "$0" >&2
        exit 2
        ;;
esac
platform="linux/$architecture"
digest="ghcr.io/home-assistant/home-assistant@sha256:$stock_sha"
(cd "$bundle" && sha256sum -c SHA256SUMS)
docker pull --platform "$platform" "$digest"
context=$(mktemp -d)
container=
cleanup() {
    if [[ -n "$container" ]]; then docker rm "$container" >/dev/null || true; fi
    rm -rf -- "$context"
}
trap cleanup EXIT
container=$(docker create --platform "$platform" --network none "$digest")
mkdir -p "$context/source/homeassistant/components" "$context/source/src" "$context/overlay/core" "$context/overlay/lib"
docker cp "$container:/usr/src/homeassistant/homeassistant/components/vesync" "$context/source/homeassistant/components/"
library=$(docker run --platform "$platform" --rm --network none --entrypoint python "$digest" -c 'from importlib.util import find_spec; from pathlib import Path; print(Path(find_spec("pyvesync").origin).parent)')
docker cp "$container:$library" "$context/source/src/"
cd "$context/source"
for patch in core-2026.12.0-sprout.patch pyvesync-3.5.1-sprout.patch; do
    git apply --check "$bundle/$patch"
    git apply "$bundle/$patch"
done
copy_modified() {
    local patch=$1 prefix=$2 destination=$3 path
    while IFS=$'\t' read -r _added _removed path; do
        [[ "$path" == "$prefix/"* && -f "$path" ]]
        install -D -m 0644 "$path" "$destination/${path#"$prefix/"}"
    done < <(git apply --numstat "$bundle/$patch")
}
copy_modified core-2026.12.0-sprout.patch homeassistant/components/vesync "$context/overlay/core"
copy_modified pyvesync-3.5.1-sprout.patch src/pyvesync "$context/overlay/lib"
install -D -m 0644 "$bundle/vesync-en.json" "$context/overlay/core/translations/en.json"
printf 'FROM %s\n' "$digest" > "$context/overlay/Dockerfile"
cat >> "$context/overlay/Dockerfile" <<'DOCKERFILE'
COPY . /tmp/sprout-overlay/
RUN python /tmp/sprout-overlay/install.py && rm -rf /tmp/sprout-overlay
DOCKERFILE
cat > "$context/overlay/install.py" <<'PY'
from importlib.util import find_spec
from pathlib import Path

overlay = Path("/tmp/sprout-overlay")
for directory, package, subdirectory in (
    ("core", "homeassistant", "components/vesync"),
    ("lib", "pyvesync", ""),
):
    source = overlay / directory
    target = Path(find_spec(package).origin).parent / subdirectory
    for path in source.rglob("*"):
        if path.is_file():
            destination = target / path.relative_to(source)
            destination.parent.mkdir(parents=True, exist_ok=True)
            destination.write_bytes(path.read_bytes())
            if destination.suffix == ".py":
                for bytecode in (destination.parent / "__pycache__").glob(f"{destination.stem}.*.pyc"):
                    bytecode.unlink()
PY
docker build --platform "$platform" --network none -t "$result" "$context/overlay"
docker run --platform "$platform" --rm --network none --entrypoint python "$result" -c 'from importlib.metadata import version; from homeassistant.components.vesync.common import supports_tunable_nightlight; from pyvesync.devices.vesyncpurifier import VeSyncAirSprout; assert version("homeassistant") == "2026.12.0"; assert version("pyvesync") == "3.5.1"; assert hasattr(VeSyncAirSprout, "supports_efficient_room_size"); from homeassistant.components.vesync.number import VeSyncEfficientRoomSizeEntity; entity = object.__new__(VeSyncEfficientRoomSizeEntity); assert (entity.native_min_value, entity.native_max_value) == (9, 59); print("Patched Core and pyvesync verified")'
printf 'Built %s. The running Compose service was untouched.\n' "$result"
