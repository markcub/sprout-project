#!/usr/bin/env bash
set -euo pipefail
umask 077
bundle=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
stock=ghcr.io/home-assistant/home-assistant:2026.11.3
digest=ghcr.io/home-assistant/home-assistant@sha256:24e541ddae5818bf8eb27898b9ba00d0c344a655aa5097e9e9bd4b19356be847
result=home-assistant-sprout-local:2026.11.3-rc3
(cd "$bundle" && sha256sum -c SHA256SUMS)
docker image inspect --format '{{range .RepoDigests}}{{println .}}{{end}}' "$stock" | grep -Fxq "$digest"
context=$(mktemp -d)
container=
cleanup() {
    if [[ -n "$container" ]]; then docker rm "$container" >/dev/null || true; fi
    rm -rf -- "$context"
}
trap cleanup EXIT
container=$(docker create --network none "$stock")
mkdir -p "$context/source/homeassistant/components" "$context/source/src" "$context/overlay/core" "$context/overlay/lib"
docker cp "$container:/usr/src/homeassistant/homeassistant/components/vesync" "$context/source/homeassistant/components/"
library=$(docker run --rm --network none --entrypoint python "$stock" -c 'from importlib.util import find_spec; from pathlib import Path; print(Path(find_spec("pyvesync").origin).parent)')
docker cp "$container:$library" "$context/source/src/"
cd "$context/source"
for patch in core-2026.11.3-sprout.patch pyvesync-3.5.1-sprout.patch; do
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
copy_modified core-2026.11.3-sprout.patch homeassistant/components/vesync "$context/overlay/core"
copy_modified pyvesync-3.5.1-sprout.patch src/pyvesync "$context/overlay/lib"
install -D -m 0644 "$bundle/vesync-en.json" "$context/overlay/core/translations/en.json"
cat > "$context/overlay/Dockerfile" <<'DOCKERFILE'
FROM ghcr.io/home-assistant/home-assistant@sha256:24e541ddae5818bf8eb27898b9ba00d0c344a655aa5097e9e9bd4b19356be847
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
docker build --network none -t "$result" "$context/overlay"
docker run --rm --network none --entrypoint python "$result" -c 'from importlib.metadata import version; from homeassistant.components.vesync.common import supports_tunable_nightlight; from pyvesync.devices.vesyncpurifier import VeSyncAirSprout; assert version("homeassistant") == "2026.11.3"; assert version("pyvesync") == "3.5.1"; assert hasattr(VeSyncAirSprout, "supports_efficient_room_size"); from homeassistant.components.vesync.number import VeSyncEfficientRoomSizeEntity; entity = object.__new__(VeSyncEfficientRoomSizeEntity); assert (entity.native_min_value, entity.native_max_value) == (9, 59); print("Patched Core and pyvesync verified")'
printf 'Built %s. The running Compose service was untouched.\n' "$result"
