#!/usr/bin/env bash
# Look up versions and declared dependencies of an Android (Maven) artifact or an iOS CocoaPod.
# Read-only, needs curl + network. Works on Git Bash, macOS and Linux.
#
# Usage:
#   bash lookup_dep.sh maven <group:artifact[:version]> [extra-repo-url]
#   bash lookup_dep.sh pod   <PodName[@version]>
#
# Examples:
#   bash lookup_dep.sh maven com.google.ads.mediation:applovin            # latest + its dependencies
#   bash lookup_dep.sh maven com.applovin.mediation:google-adapter:25.5.0.0
#   bash lookup_dep.sh maven com.unity3d.ads-mediation:admob-adapter
#   bash lookup_dep.sh pod   IronSourceMolocoAdapter
#   bash lookup_dep.sh pod   GoogleMobileAdsMediationMoloco@4.12.0.0
#
# Without a version it shows the latest one plus the most recent versions, so you can walk back
# through versions to find one whose dependency matches another adapter (conflict resolution).

set -u
KIND="${1:-}"; COORD="${2:-}"; EXTRA_REPO="${3:-}"
[ -z "$KIND" ] || [ -z "$COORD" ] && { sed -n '2,17p' "$0"; exit 1; }

CURL="curl -sL -m 40 -A unity-ads-skill"
N_VERSIONS="${N_VERSIONS:-15}"

# Version sort. `sort -V` is missing on older macOS (GNU sort 5.93), so fall back to numeric
# sort on dot-separated fields, which orders versions like 8.4.0.5 / 13.13.0.0 correctly.
vsort() {
  if printf '1\n' | sort -V >/dev/null 2>&1; then sort -V
  else sort -t. -k1,1n -k2,2n -k3,3n -k4,4n -k5,5n -k6,6n; fi
}

# Maven repositories, tried in order. mvnrepository.com is only a search UI (blocks scripts);
# these are the actual repositories behind it.
REPOS="https://repo1.maven.org/maven2
https://dl.google.com/dl/android/maven2
https://artifact.bytedance.com/repository/pangle
https://dl-maven-android.mintegral.com/repository/mbridge_android_sdk_oversea
https://cboost.jfrog.io/artifactory/chartboost-ads
https://artifactory.bidmachine.io/bidmachine
https://repo.pubmatic.com/artifactory/public-repos
https://verve.jfrog.io/artifactory/verve-gradle-release
https://android-sdk.is.com
https://imobile-maio.github.io/maven
https://imobile.github.io/adnw-sdk-android
https://jitpack.io"
[ -n "$EXTRA_REPO" ] && REPOS="$EXTRA_REPO
$REPOS"

pom_deps() { # prints group:artifact:version (scope) for each <dependency> in a POM
  tr -d '\r' | tr '\n' ' ' | sed 's#</dependency>#</dependency>\n#g' | grep '<dependency>' | while IFS= read -r d; do
    g=$(printf '%s' "$d" | sed -nE 's#.*<groupId>[[:space:]]*([^<[:space:]]+).*#\1#p')
    a=$(printf '%s' "$d" | sed -nE 's#.*<artifactId>[[:space:]]*([^<[:space:]]+).*#\1#p')
    v=$(printf '%s' "$d" | sed -nE 's#.*<version>[[:space:]]*([^<[:space:]]+).*#\1#p')
    s=$(printf '%s' "$d" | sed -nE 's#.*<scope>[[:space:]]*([^<[:space:]]+).*#\1#p')
    case "$s" in test) continue ;; esac
    printf '  %s:%s:%s%s\n' "$g" "$a" "${v:-<managed>}" "${s:+  ($s)}"
  done
}

lookup_maven() {
  IFS=':' read -r G A V <<EOF
$COORD
EOF
  [ -z "${G:-}" ] || [ -z "${A:-}" ] && { echo "Expected group:artifact[:version]" >&2; exit 1; }
  GP=$(printf '%s' "$G" | tr '.' '/')
  found=""
  while IFS= read -r repo; do
    [ -z "$repo" ] && continue
    meta=$($CURL "$repo/$GP/$A/maven-metadata.xml" 2>/dev/null)
    if printf '%s' "$meta" | grep -q '<versioning>'; then found="$repo"; break; fi
  done <<EOF
$REPOS
EOF
  if [ -z "$found" ]; then
    echo "Not found in known repositories: $G:$A"
    echo "Search manually: https://mvnrepository.com/artifact/$G/$A  or https://central.sonatype.com/search?q=$A"
    echo "Network SDKs often live in the network's own repo - check the adapter's Dependencies.xml <repository> tags."
    exit 2
  fi
  latest=$(printf '%s' "$meta" | sed -nE 's#.*<release>([^<]+)</release>.*#\1#p' | head -1)
  [ -z "$latest" ] && latest=$(printf '%s' "$meta" | sed -nE 's#.*<latest>([^<]+)</latest>.*#\1#p' | head -1)
  echo "Artifact : $G:$A"
  echo "Repo     : $found"
  echo "Latest   : $latest"
  echo "Recent   : $(printf '%s' "$meta" | grep -oE '<version>[^<]+' | cut -d'>' -f2 | vsort | tail -n "$N_VERSIONS" | tr '\n' ' ')"
  V="${V:-$latest}"
  pom=$($CURL "$found/$GP/$A/$V/$A-$V.pom")
  if ! printf '%s' "$pom" | grep -q '<project'; then echo "POM for $V not found"; exit 2; fi
  echo "Dependencies of $G:$A:$V"
  deps=$(printf '%s' "$pom" | pom_deps)
  if [ -n "$deps" ]; then printf '%s\n' "$deps"; else echo "  (none declared)"; fi
  echo "Note: Gradle picks the HIGHEST requested version unless it is a strict range like [x.y.z]."
}

md5_3() { # first 3 hex chars of md5(name) -> CocoaPods CDN shard
  if command -v md5sum >/dev/null 2>&1; then printf '%s' "$1" | md5sum | cut -c1-3
  else printf '%s' "$1" | md5 -q | cut -c1-3; fi
}

lookup_pod() {
  NAME="${COORD%@*}"; VER=""; case "$COORD" in *@*) VER="${COORD#*@}" ;; esac
  h=$(md5_3 "$NAME"); a=${h:0:1}; b=${h:1:1}; c=${h:2:1}
  line=$($CURL "https://cdn.cocoapods.org/all_pods_versions_${a}_${b}_${c}.txt" | grep "^$NAME/" | head -1)
  if [ -z "$line" ]; then
    echo "Pod not found on CocoaPods trunk: $NAME (check spelling/case, or it may be distributed via a private spec repo / SPM)"
    exit 2
  fi
  versions=$(printf '%s' "$line" | tr '/' '\n' | tail -n +2 | vsort)
  latest=$(printf '%s\n' "$versions" | tail -1)
  echo "Pod      : $NAME"
  echo "Latest   : $latest"
  echo "Recent   : $(printf '%s\n' "$versions" | tail -n "$N_VERSIONS" | tr '\n' ' ')"
  VER="${VER:-$latest}"
  spec=$($CURL "https://cdn.cocoapods.org/Specs/$a/$b/$c/$NAME/$VER/$NAME.podspec.json")
  if ! printf '%s' "$spec" | grep -q '"name"'; then echo "Podspec for $VER not found"; exit 2; fi
  flat=$(printf '%s' "$spec" | tr -d '\n\r' | sed -E 's/[[:space:]]+/ /g')
  echo "Podspec $NAME $VER"
  echo "  platforms : $(printf '%s' "$flat" | grep -oE '"platforms":[[:space:]]*\{[^}]*\}' | head -1 | sed 's/"platforms"://')"
  sw=$(printf '%s' "$flat" | grep -oE '"swift_versions?":[[:space:]]*("[^"]*"|\[[^]]*\])' | head -1); [ -n "$sw" ] && echo "  swift     : $sw"
  echo "  dependencies (incl. subspecs):"
  pdeps=$(printf '%s' "$flat" | grep -oE '"dependencies":[[:space:]]*\{[^}]*\}' | sed -E 's/"dependencies":[[:space:]]*//' | sort -u | grep -E '"[=~<>]* ?[0-9]')
  if [ -n "$pdeps" ]; then printf '%s\n' "$pdeps" | sed 's/^/    /'; else echo "    (no versioned external dependencies)"; fi
  echo "Note: CocoaPods fails if two pods pin the same dependency to non-overlapping versions."
}

case "$KIND" in
  maven) lookup_maven ;;
  pod)   lookup_pod ;;
  *) sed -n '2,17p' "$0"; exit 1 ;;
esac
