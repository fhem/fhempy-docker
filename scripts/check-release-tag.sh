#!/bin/bash
# Fails if a release tag doesn't fit to the pinned fhempy version.
#
# Usage: scripts/check-release-tag.sh <tag> <fhempy version> <prerelease: true|false>
#
# A stable release is tagged vX.Y.Z or vX.Y.Z.N (X.Y.Z = fhempy version).
# A prerelease needs a suffix, otherwise it would publish (and overwrite) the
# image tag X.Y.Z of the stable releases.

set -euo pipefail

tag="$1"
version="$2"
prerelease="$3"

if [ "$prerelease" == "true" ]; then
  if [[ "$tag" =~ ^v[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
    echo "::error::Prerelease ${tag} needs a suffix (e.g. ${tag}.0), otherwise it publishes the image tag ${tag#v}"
    exit 1
  fi
elif [[ "$tag" != "v${version}" && ! "$tag" =~ ^v${version//./\\.}\.[1-9][0-9]*$ ]]; then
  echo "::error::Release tag ${tag} doesn't fit to fhempy ${version}, expected v${version} or v${version}.N"
  exit 1
fi
