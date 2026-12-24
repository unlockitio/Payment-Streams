#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
: "${CONCORDIA_SOURCE:?Set CONCORDIA_SOURCE to the clean Concordia checkout at c85bd905703a2e4d7f02ab4ff62a5fdcbb488154}"
: "${CONCORDIA_TEST_WORK:?Set CONCORDIA_TEST_WORK to a fresh per-run directory under the approved scratch root}"
export DPM_SDK_VERSION=3.5.11
WORK="$CONCORDIA_TEST_WORK"
if [ -e "$WORK" ]; then
  echo "Refusing to overwrite existing scratch directory: $WORK" >&2
  exit 1
fi
mkdir -p "$WORK/concordia" "$WORK/payment"
(cd "$CONCORDIA_SOURCE" && tar --exclude='.daml' --exclude='.lib' -cf - cap-core cap-governance) | (cd "$WORK/concordia" && tar -xf -)
cp -R "$CONCORDIA_SOURCE/lib" "$WORK/concordia/"
# Copy only package manifests and sources. Ignored .lib and .daml outputs in
# the worktree must not reach the reproduction.
for package in interfaces main test concordia-interfaces concordia; do
  mkdir -p "$WORK/payment/$package"
  cp "$ROOT/packages/daml/$package/daml.yaml" "$WORK/payment/$package/"
  cp -R "$ROOT/packages/daml/$package/daml" "$WORK/payment/$package/"
done
cp "$ROOT/multi-package.concordia.yaml" "$WORK/"

for package in cap-core/authentic-id/types cap-core/fraction/types cap-core/utils cap-governance/execution cap-governance/vote cap-governance/voting cap-governance/voting-rights cap-governance/utils; do
  (cd "$WORK/concordia/$package" && dpm build --enable-multi-package=no)
done
mkdir -p "$WORK/payment/main/.lib" "$WORK/payment/concordia/.lib"
cp "$WORK/concordia/lib/"*.dar "$WORK/payment/main/.lib/"
for package in cap-core/authentic-id/types cap-core/fraction/types cap-core/utils cap-governance/execution cap-governance/vote cap-governance/voting cap-governance/voting-rights cap-governance/utils; do
  cp "$WORK/concordia/$package/.daml/dist/"*.dar "$WORK/payment/concordia/.lib/"
done
cp "$WORK/payment/concordia/.lib/cap-core-authentic-id-v1-0.1.0.dar" "$WORK/payment/concordia/.lib/cap-governance-execution-v1-0.1.0.dar" "$WORK/payment/main/.lib/"
(cd "$WORK/payment/interfaces" && dpm build --enable-multi-package=no)
(cd "$WORK/payment/main" && dpm build --enable-multi-package=no)
(cd "$WORK/payment/test" && dpm test)
GEN="$WORK/payment/concordia/.daml/generated-multi-package"
mkdir -p "$GEN"
sed -E 's#^(  - )packages/daml/#\1../../../#' "$WORK/multi-package.concordia.yaml" > "$GEN/multi-package.yaml"
DPM_MULTI_PACKAGE="$GEN" dpm build --all --multi-package-path "$GEN"
(cd "$WORK/payment/concordia" && DPM_MULTI_PACKAGE="$GEN" dpm test)
shasum -a 256 "$WORK/payment/main/.daml/dist/"*.dar "$WORK/payment/concordia-interfaces/.daml/dist/"*.dar "$WORK/payment/concordia/.daml/dist/"*.dar
echo "Dependency inventory:"
shasum -a 256 "$WORK/payment/main/.lib/"*.dar "$WORK/payment/concordia/.lib/"*.dar
if ls "$WORK/payment/main/.lib" "$WORK/payment/concordia/.lib" | grep -q 'cap-example'; then
  echo "Unexpected Concordia example DAR in the reproduction" >&2
  exit 1
fi
