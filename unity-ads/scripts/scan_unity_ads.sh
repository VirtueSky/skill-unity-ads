#!/usr/bin/env bash
# Read-only scan of a Unity project's ads setup.
# Usage: bash scan_unity_ads.sh <unity-project-root> [ios-build-dir]
# Works with bash 3.2+ (macOS), Git Bash (Windows) and Linux. Does not modify anything.

set -u
ROOT="${1:-.}"
IOS_BUILD="${2:-}"

if [ ! -d "$ROOT/Assets" ]; then
  echo "ERROR: '$ROOT' does not look like a Unity project (no Assets/ folder)." >&2
  exit 1
fi
cd "$ROOT" || exit 1

TMP="$(mktemp -d 2>/dev/null || mktemp -d -t unityads)"
trap 'rm -rf "$TMP"' EXIT

section() { printf '\n=== %s ===\n' "$1"; }

# Search roots: project assets, embedded/local packages, resolved UPM cache.
SEARCH_DIRS="Assets"
[ -d Packages ] && SEARCH_DIRS="$SEARCH_DIRS Packages"
[ -d Library/PackageCache ] && SEARCH_DIRS="$SEARCH_DIRS Library/PackageCache"

# ---------------------------------------------------------------------------
section "Mediation SDKs detected"
found=0
check() { # label, path-or-pattern
  if ls -d $2 >/dev/null 2>&1; then echo "  [x] $1  ($(ls -d $2 2>/dev/null | head -1))"; found=1; fi
}
check "Google Mobile Ads (AdMob) - Assets"      "Assets/GoogleMobileAds"
check "AppLovin MAX - Assets"                   "Assets/MaxSdk"
check "LevelPlay / ironSource - Assets"         "Assets/LevelPlay"
check "ironSource (legacy) - Assets"            "Assets/IronSource"
check "EDM4U - Assets"                          "Assets/ExternalDependencyManager"
if [ -f Packages/manifest.json ]; then
  grep -oE '"(com\.google\.ads\.mobile[^"]*|com\.unity\.services\.levelplay|com\.applovin[^"]*|com\.google\.external-dependency-manager)"[[:space:]]*:[[:space:]]*"[^"]*"' Packages/manifest.json \
    | sed 's/^/  [x] UPM: /' && found=1
fi
[ "$found" = 0 ] && echo "  (none found)"

if [ -d Assets/ExternalDependencyManager ] && [ -f Packages/manifest.json ] \
   && grep -q 'com.google.external-dependency-manager' Packages/manifest.json; then
  echo "  WARNING: EDM4U appears both in Assets/ and in Packages/manifest.json (duplicate resolver)."
fi

# ---------------------------------------------------------------------------
section "Scripting define symbols (ProjectSettings)"
if [ -f ProjectSettings/ProjectSettings.asset ]; then
  awk '/^  scriptingDefineSymbols:/{f=1; next} f && /^  [^ ]/{f=0} f && /^    [^ ]/{print}' \
    ProjectSettings/ProjectSettings.asset | sed 's/^[[:space:]]*/  /'
  for d in VIRTUESKY_ADS VIRTUESKY_ADMOB VIRTUESKY_APPLOVIN VIRTUESKY_LEVELPLAY VIRTUESKY_ADMOB_BANNER_REFRESH; do
    if grep -q "$d" ProjectSettings/ProjectSettings.asset; then echo "  has $d"; fi
  done
else
  echo "  ProjectSettings.asset not found"
fi

# ---------------------------------------------------------------------------
section "Dependency files (*Dependencies.xml)"
DEPFILES="$TMP/depfiles"
find $SEARCH_DIRS -type f -name '*Dependencies.xml' 2>/dev/null | sort > "$DEPFILES"
if [ ! -s "$DEPFILES" ]; then echo "  (none)"; fi

ANDROID="$TMP/android"; IOS="$TMP/ios"; : > "$ANDROID"; : > "$IOS"
while IFS= read -r f; do
  [ -z "$f" ] && continue
  flat="$(tr '\n\r\t' '   ' < "$f")"
  na=$(printf '%s' "$flat" | grep -oE '<androidPackage[^>]*spec="[^"]*"' | wc -l | tr -d ' ')
  ni=$(printf '%s' "$flat" | grep -oE '<iosPod([[:space:]]+[A-Za-z_]+="[^"]*")+' | wc -l | tr -d ' ')
  echo "  $f  (android: $na, ios: $ni)"
  printf '%s' "$flat" | grep -oE '<androidPackage[^>]*spec="[^"]*"' \
    | sed -E 's/.*spec="([^"]*)".*/\1/' | while IFS= read -r spec; do
      printf '%s\t%s\n' "$spec" "$f" >> "$ANDROID"; done
  printf '%s' "$flat" | grep -oE '<iosPod([[:space:]]+[A-Za-z_]+="[^"]*")+' | while IFS= read -r tag; do
      name=$(printf '%s' "$tag" | sed -nE 's/.*name="([^"]*)".*/\1/p')
      ver=$(printf '%s' "$tag" | sed -nE 's/.*version="([^"]*)".*/\1/p')
      printf '%s\t%s\t%s\n' "$name" "${ver:-<unpinned>}" "$f" >> "$IOS"; done
done < "$DEPFILES"

section "Android packages (spec -> declared in)"
if [ -s "$ANDROID" ]; then sort "$ANDROID" | awk -F'\t' '{printf "  %-70s %s\n", $1, $2}'; else echo "  (none)"; fi

section "Android: same artifact declared with different versions"
if [ -s "$ANDROID" ]; then
  awk -F'\t' '{ split($1,p,":"); key=p[1]":"p[2]; ver=p[3];
       if (!(key SUBSEP ver in seen)) { seen[key SUBSEP ver]=1; vers[key]=vers[key] " " ver; cnt[key]++ } }
       END { n=0; for (k in cnt) if (cnt[k]>1) { printf "  CONFLICT? %s ->%s\n", k, vers[k]; n++ } if (n==0) print "  none" }' "$ANDROID"
else echo "  n/a"; fi

section "iOS pods (name version -> declared in)"
if [ -s "$IOS" ]; then sort "$IOS" | awk -F'\t' '{printf "  %-45s %-18s %s\n", $1, $2, $3}'; else echo "  (none)"; fi

section "iOS: same pod declared with different versions"
if [ -s "$IOS" ]; then
  awk -F'\t' '{ key=$1; ver=$2;
       if (!(key SUBSEP ver in seen)) { seen[key SUBSEP ver]=1; vers[key]=vers[key] " " ver; cnt[key]++ } }
       END { n=0; for (k in cnt) if (cnt[k]>1) { printf "  CONFLICT? %s ->%s\n", k, vers[k]; n++ } if (n==0) print "  none" }' "$IOS"
else echo "  n/a"; fi
echo "  Note: transitive conflicts (adapter A needs SDK X 4.5, adapter B needs X 4.6) only show up"
echo "        in 'pod install' / Gradle output or Podfile.lock - check adapter changelogs."

# ---------------------------------------------------------------------------
section "Native libraries embedded manually under Assets (possible duplicates with Maven/Pods)"
find Assets -type f \( -name '*.aar' -o -name '*.jar' \) 2>/dev/null | grep -v '/Editor/' | sed 's/^/  /' | head -50
find Assets -type d \( -name '*.framework' -o -name '*.xcframework' \) -prune 2>/dev/null | sed 's/^/  /' | head -50

section "Android custom Gradle templates / manifest"
for t in mainTemplate.gradle launcherTemplate.gradle baseProjectTemplate.gradle settingsTemplate.gradle gradleTemplate.properties AndroidManifest.xml; do
  [ -f "Assets/Plugins/Android/$t" ] && echo "  Assets/Plugins/Android/$t"
done
if [ -f Assets/Plugins/Android/mainTemplate.gradle ]; then
  echo "  -- EDM4U-injected dependencies in mainTemplate.gradle:"
  grep -nE "implementation[[:space:]]+'[^']+'" Assets/Plugins/Android/mainTemplate.gradle | sed 's/^/    /' | head -80
fi

# ---------------------------------------------------------------------------
section "Ad SDK identifiers in Android manifest / settings"
grep -rlE 'com\.google\.android\.gms\.ads\.APPLICATION_ID|applovin\.sdk\.key' Assets/Plugins/Android 2>/dev/null | sed 's/^/  /'
ls Assets/GoogleMobileAds/Resources/GoogleMobileAdsSettings.asset 2>/dev/null | sed 's/^/  /'

# ---------------------------------------------------------------------------
if [ -n "$IOS_BUILD" ]; then
  section "iOS build folder: $IOS_BUILD"
  [ -f "$IOS_BUILD/Podfile" ] && { echo "  Podfile pods:"; grep -nE "^[[:space:]]*pod " "$IOS_BUILD/Podfile" | sed 's/^/    /'; }
  if [ -f "$IOS_BUILD/Podfile.lock" ]; then
    echo "  Podfile.lock resolved (top-level entries):"
    awk '/^PODS:/{f=1;next} /^[A-Z]/{f=0} f && /^  - /{print "    " $0}' "$IOS_BUILD/Podfile.lock"
  else
    echo "  No Podfile.lock (pod install never succeeded here?)"
  fi
  ls -d "$IOS_BUILD"/*.xcworkspace >/dev/null 2>&1 && echo "  .xcworkspace: present" || echo "  .xcworkspace: MISSING (pod install failed?)"
fi

# ---------------------------------------------------------------------------
section "VirtueSky.Ads module"
vs=$(grep -rl --include='*.cs' 'namespace VirtueSky.Ads' $SEARCH_DIRS 2>/dev/null | head -1)
if [ -n "$vs" ]; then
  echo "  found: $(dirname "$vs")"
  find Assets -name 'AdSettings.asset' 2>/dev/null | sed 's/^/  settings asset: /'
else
  echo "  not used"
fi

echo
echo "Done. Read-only scan; nothing was modified."
