#!/usr/bin/env bash
# Isolated V2 feasibility tests. Provision only hash-pinned vendored DARs;
# never build or write Concordia, or depend on the ordinary workspace outputs.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
: "${CONCORDIA_SOURCE:?Set CONCORDIA_SOURCE to the clean Concordia checkout at c85bd905703a2e4d7f02ab4ff62a5fdcbb488154}"
export DPM_SDK_VERSION=3.5.11
PKG="$ROOT/packages/daml/concordia-v2-test"
mkdir -p "$PKG/.lib"

# name | source relative to the verified checkout | SHA-256 | main LF package id
# Utils 2.0.1 is the test token's dependency, not the ordinary fetcher's 1.0.0.
while IFS='|' read -r name source expected_hash expected_id; do
  dar="$CONCORDIA_SOURCE/$source"
  actual_hash="$(shasum -a 256 "$dar" | cut -c1-64)"
  if [ "$actual_hash" != "$expected_hash" ]; then
    echo "Unexpected dependency hash for $name: $actual_hash (expected $expected_hash)" >&2
    exit 1
  fi
  entries="$(unzip -Z1 "$dar")"
  if ! printf '%s\n' "$entries" | grep -Eq "(^|/)${name}-${expected_id}\.dalf$"; then
    echo "Missing expected package id for $name: $expected_id" >&2
    exit 1
  fi
  cp "$dar" "$PKG/.lib/$name.dar"
  echo "$actual_hash  $name  package-id=$expected_id"
done <<'DEPENDENCIES'
splice-api-token-metadata-v1-1.0.0|lib/splice-api-token-metadata-v1-1.0.0.dar|455eb160cb5abd4ae9918a6fbb9dad471f721adda39f0e5c76feef08d05637fc|4ded6b668cb3b64f7a88a30874cd41c75829f5e064b3fbbadf41ec7e8363354f
splice-api-token-holding-v2-1.0.0|lib/splice-api-token-holding-v2-1.0.0.dar|f044b34d7a28c2b6c8a540af720297d55450a889b451dc4eed64a9914f1d6b00|4b7ecfc366d79ccc5ed07c80f26fe489cf2dfd43ce2856c06a78e6a048db7032
splice-api-token-allocation-v2-1.0.0|lib/splice-api-token-allocation-v2-1.0.0.dar|e349d3a1952cdd52ed55333bef35e9ba40e6e0379521d65556c6aa2f50d9a1fd|051a3b0563a6fa4df4cb34448081e48b061e555aa1a265abf6ae8f3f4cafe439
splice-api-token-allocation-instruction-v2-1.0.0|lib/splice-api-token-allocation-instruction-v2-1.0.0.dar|31de6be30385936105b24c8ea544bb25f6eede0d0c008154a11462bb6d14a17b|9818a0b5b827109de03a04c8f6151cde9d1e7fe5123dbb2dfeb0e52d7271287c
splice-api-token-transfer-instruction-v2-1.0.0|lib/splice-api-token-transfer-instruction-v2-1.0.0.dar|720e766456b33abdd26bfc21e54d19413559f0a7ee52000e12d3b6c308199faa|29317e3b7b165d2bbf16721bcca0ec4869e53eddb2738bddf790d61af28e0099
splice-api-token-transfer-events-v2-1.0.0|lib/splice-api-token-transfer-events-v2-1.0.0.dar|9a1ebe5aece0a7f1a49069fd7aba0ced92c4ae94e5e3d49cdb097733a87dddbc|5c1097a9bad0af4bcfe6d3fb0fe55112d3d11f18eae57ddfb14c20836fee226c
splice-token-standard-utils-2.0.1|lib/splice-token-standard-utils-2.0.1.dar|771a986d67d72996464017c9e3214b1e07406f54d62b44c16c2602fe11ed7450|5b4294e3059cb8ed4152b06bcbd46c922e4425b21efe3642aa1f52b78894410e
splice-test-token-v2-1.0.2|cap-auctions/tests/lib/splice-test-token-v2-1.0.2.dar|06fb024bfebb649861e68dc5eb89a2ab7da45783d5d2bf9841d2cdce0ac85fd2|eb77df925c1a27cc4bbbcf0972ea15fdf8b0f4f022319e36f18d5605f9de4ff9
DEPENDENCIES

# DPM expects a directory containing multi-package.yaml.
GEN="$PKG/.daml/generated-multi-package"
mkdir -p "$GEN"
sed -E 's#^(  - )packages/daml/#\1../../../#' "$ROOT/multi-package.concordia-v2.yaml" > "$GEN/multi-package.yaml"
cd "$ROOT"
DPM_MULTI_PACKAGE="$GEN" dpm build --all --multi-package-path "$GEN"
(cd "$PKG" && DPM_MULTI_PACKAGE="$GEN" dpm test)
shasum -a 256 "$PKG/.daml/dist/"*.dar
