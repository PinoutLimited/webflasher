#!/usr/bin/env bash
# Put the Altruist application images from altruist-firmware releases into the
# site and stamp the manifests with their versions. Runs in the Pages build, so
# firmware updates never need a commit to this repository.
#
#   Stable  = the latest published release of altruist-firmware
#   Testing = the rolling pre-release tagged `testing` (rebuilt on every
#             esp32-dev push)
#
# Bootloader, partition table and boot_app0 images stay in git: they belong to
# the flash layout, not to a firmware version.
#
# Needs: gh (GH_TOKEN set in CI), python3. Usage: scripts/fetch_altruist_firmware.sh
set -euo pipefail

REPO="${FIRMWARE_REPO:-PinoutLimited/altruist-firmware}"
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
DEST="$ROOT/firmware/Altruist"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT

download() { # <tag> <dir>
	gh release download "$1" -R "$REPO" -D "$2" \
		-p 'latest32c*.bin' -p 'latest32c*.bin.md5' -p 'latest32c*.version' -p 'build-info.json'
}

md5of() { if command -v md5sum >/dev/null; then md5sum "$1" | cut -d' ' -f1; else md5 -q "$1"; fi; }

# The md5 next to every image must match it, otherwise we would publish a
# half-uploaded release.
verify() { # <dir>
	local f expected actual
	for f in "$1"/*.bin; do
		expected="$(tr -d '[:space:]' < "$f.md5")"
		actual="$(md5of "$f")"
		[[ "$expected" == "$actual" ]] || { echo "md5 mismatch for $(basename "$f")" >&2; exit 1; }
	done
}

field() { python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))[sys.argv[2]])' "$1" "$2"; }

stamp() { # <channel> <dir> <tag>
	local channel="$1" dir="$2" tag="$3" urban insight commit
	if [[ -f "$dir/build-info.json" ]]; then
		urban="$(field "$dir/build-info.json" urban_version)"
		insight="$(field "$dir/build-info.json" insight_version)"
		commit="$(field "$dir/build-info.json" commit)"
	else
		# Releases made before build-info.json existed: tag v_R_2026-11.01
		# carries the version, the tag's commit is the source.
		local base="${tag#v_}"
		urban="R-URB_${base#R_}"
		insight="R-INS_${base#R_}"
		commit="$(gh api "repos/$REPO/commits/$tag" -q .sha)"
	fi
	python3 "$ROOT/scripts/update_altruist_manifests.py" \
		--channel "$channel" --urban-version "$urban" --insight-version "$insight" --commit "$commit"
	echo "$channel: $tag urban=$urban insight=$insight commit=${commit:0:7}"
}

stable_tag="$(gh release view -R "$REPO" --json tagName -q .tagName)"
mkdir -p "$WORK/stable" "$WORK/testing"
download "$stable_tag" "$WORK/stable"
download testing "$WORK/testing"
verify "$WORK/stable"
verify "$WORK/testing"

cp "$WORK"/stable/latest32c*.bin* "$WORK"/testing/latest32c*.bin* "$DEST/"
# Older releases have no .version files; the manifests carry the version anyway.
shopt -s nullglob
for f in "$WORK"/stable/latest32c*.version "$WORK"/testing/latest32c*.version; do cp "$f" "$DEST/"; done
shopt -u nullglob

stamp stable "$WORK/stable" "$stable_tag"
stamp testing "$WORK/testing" testing
