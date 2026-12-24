#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
: "${CONCORDIA_SOURCE:?Provide Concordia source pinned to c85bd905703a2e4d7f02ab4ff62a5fdcbb488154; source acquisition is separate}"
: "${CONCORDIA_BUILD_WORK:?Provide a fresh build directory under your approved scratch root}"
if [ -e "$CONCORDIA_BUILD_WORK" ]; then
  echo "Refusing existing build directory: $CONCORDIA_BUILD_WORK" >&2
  exit 1
fi
export DPM_SDK_VERSION=3.5.11

verify() {
  local actual
  [ -f "$CONCORDIA_SOURCE/$1" ] && [ ! -L "$CONCORDIA_SOURCE/$1" ] || { echo "Invalid source input: $1" >&2; exit 1; }
  actual="$(shasum -a 256 "$CONCORDIA_SOURCE/$1")"
  [ "${actual%% *}" = "$2" ] || { echo "Pinned source mismatch: $1" >&2; exit 1; }
}
verify cap-core/authentic-id/types/daml.yaml e13039d4cebf1426406f07161bb18c3676596b612d8dc295673a197389e53fa3
verify cap-core/authentic-id/types/daml/Cap/Core/AuthenticIdV1.daml e6be6afeb66831be69d6e714e1bb322150fa871ac203dceb83e292655dad2219
verify cap-governance/execution/daml.yaml b912d6d5dc6078d5995c58f6c7087d626e9921155ab4f2ce246e758f5e657b00
verify cap-governance/execution/daml/Cap/Governance/ExecutionV1.daml 99a1afe0d346bbeaa9cfb776fb9f3828a5393e1af57b9281d5fe688333406900
verify lib/splice-api-token-metadata-v1-1.0.0.dar 455eb160cb5abd4ae9918a6fbb9dad471f721adda39f0e5c76feef08d05637fc

mkdir -p "$CONCORDIA_BUILD_WORK/cap-core/authentic-id/types/daml/Cap/Core" "$CONCORDIA_BUILD_WORK/cap-governance/execution/daml/Cap/Governance" "$CONCORDIA_BUILD_WORK/lib"
cp "$CONCORDIA_SOURCE/cap-core/authentic-id/types/daml.yaml" "$CONCORDIA_BUILD_WORK/cap-core/authentic-id/types/"
cp "$CONCORDIA_SOURCE/cap-core/authentic-id/types/daml/Cap/Core/AuthenticIdV1.daml" "$CONCORDIA_BUILD_WORK/cap-core/authentic-id/types/daml/Cap/Core/"
cp "$CONCORDIA_SOURCE/cap-governance/execution/daml.yaml" "$CONCORDIA_BUILD_WORK/cap-governance/execution/"
cp "$CONCORDIA_SOURCE/cap-governance/execution/daml/Cap/Governance/ExecutionV1.daml" "$CONCORDIA_BUILD_WORK/cap-governance/execution/daml/Cap/Governance/"
cp "$CONCORDIA_SOURCE/lib/splice-api-token-metadata-v1-1.0.0.dar" "$CONCORDIA_BUILD_WORK/lib/"
(cd "$CONCORDIA_BUILD_WORK/cap-core/authentic-id/types" && dpm build --enable-multi-package=no)
(cd "$CONCORDIA_BUILD_WORK/cap-governance/execution" && dpm build --enable-multi-package=no)

DEST="$ROOT/packages/daml/main/.lib"
mkdir -p "$DEST"
for entry in \
  'cap-core/authentic-id/types cap-core-authentic-id-v1-0.1.0 f9d22c9f3fa5a72abc0a4db38c1148ed86ee88cb1df57657938ec1d39324e1d5' \
  'cap-governance/execution cap-governance-execution-v1-0.1.0 cc925db1f2085b3c7199417d971a3802f730da3fb2d43e470fe306ffe85c0d63'; do
  read -r package name package_id <<< "$entry"
  dar="$CONCORDIA_BUILD_WORK/$package/.daml/dist/$name.dar"
  inspection="$(dpm inspect-dar "$dar")"
  grep -F "$package_id" <<< "$inspection" >/dev/null
  cp "$dar" "$DEST/"
done
printf '%s\n' 'Concordia source: c85bd905703a2e4d7f02ab4ff62a5fdcbb488154; SDK override: 3.5.11'
shasum -a 256 "$DEST/cap-core-authentic-id-v1-0.1.0.dar" "$DEST/cap-governance-execution-v1-0.1.0.dar"
