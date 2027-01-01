#!/bin/bash
# Audits, builds from source and tests the formulae and casks of this tap on a Mac.
#
#   scripts/mac-check.sh <pull request>        what this pull request changes
#   scripts/mac-check.sh --all                 everything in the tap
#   scripts/mac-check.sh --only aism wrap      these
#
# kitshn starts it on the Mac of the owner (kitshn.recipe.ts), and .github/workflows/mac-check.yml does the same at
# GitHub when that Mac cannot, and for forks. docs/mac-check.md says why it is built like this.
#
# People work on the same Mac. So it has a Homebrew of its own, on a disk image in the cache folder. The path of that
# is no longer than /opt/homebrew, because Homebrew can only move ready packages to a path that is not longer. The home
# of the build is empty and also on the image.
#
# Two fences hold it. macOS cannot put one into another. `fence` below holds Homebrew itself, and Homebrew puts each
# build and test into its own one instead, which only writes to the folders of that build. This one gets `closed` too,
# because Homebrew alone hides only a list of private folders. The probe further down tries both. They stop a formula that goes wrong, and not a person: whoever can
# push a branch here can also change this script.
# The bash 3.2 of macOS runs it.
set -euo pipefail
# Bash reads a script while it runs, and this one can change meanwhile. So it reads all of it first.
{
case "${1:-}" in
--all) [ $# = 1 ] || { echo "--all takes nothing else" >&2; exit 2; } ;;
--only) [ $# -gt 1 ] || { echo "--only which?" >&2; exit 2; } ;;
*[!0-9]* | "") echo "The number of a pull request, --all or --only <names>" >&2; exit 2 ;;
esac
cd "$(dirname "$0")/.."
checkout="$(pwd -P)"
tap="yarden-zamir/tap"
at_github="${GITHUB_ACTIONS:-false}"

# Exit 75 gives the commit to GitHub. kitshn shows what the file $KITSHN_WHY says.
not_here() {
    echo "Not on this Mac: $1"
    if [ "$at_github" = true ]; then exit 1; fi
    echo "$1" >"${KITSHN_WHY:-/dev/null}"
    exit 75
}
failed() {
    echo "$1"
    echo "$1" >"${KITSHN_WHY:-/dev/null}"
    exit 1
}

# What to check, as paths. A pull request is compared with the commit it started from. Its base branch may have the
# change already when this runs, and then nothing would seem to change.
git() { command git -c safe.directory="$checkout" "$@"; }
targets=""
removed=""
if [ "$1" = --all ]; then
    targets="$(git ls-files 'Formula/*.rb' 'Casks/*.rb')"
elif [ "$1" = --only ]; then
    shift
    for name in "$@"; do
        path="$(git ls-files "Formula/$name.rb" "Casks/$name.rb")"
        [ -n "$path" ] || failed "The tap has no $name."
        targets="$targets$path"$'\n'
    done
else
    answer="$(curl -q -fsS --retry 3 --max-time 30 ${GITHUB_TOKEN:+-H "Authorization: Bearer $GITHUB_TOKEN"} \
        "https://api.github.com/repos/Yarden-zamir/homebrew-tap/pulls/$1")" ||
        not_here "GitHub did not say what pull request $1 starts from."
    base="$(plutil -extract base.sha raw -o - - <<<"$answer")"
    git cat-file -e "$base^{commit}" 2>/dev/null || git fetch -q origin "$base"
    start="$(git merge-base "$base" HEAD)" || failed "The commit has no history in common with $base."
    echo "Pull request $1 starts from $start."
    # A merged or an empty one would look like one without a formula.
    [ "$start" != "$(git rev-parse HEAD)" ] || failed "The commit is its own base, so there is nothing to compare."
    changed="$(git diff --no-renames --name-only --diff-filter=d "$start" HEAD)"
    targets="$(grep -E '^(Formula|Casks)/.*\.rb$' <<<"$changed" || true)"
    removed="$(git diff --no-renames --name-only --diff-filter=D "$start" HEAD -- Formula Casks)"
    # A change of the check itself has to show that it still can.
    if [ -z "$targets" ] && grep -qE '^(scripts/mac-check\.sh|\.github/workflows/mac-check\.yml)$' <<<"$changed"; then
        echo "The check itself changed, so it tries gh-source."
        targets="Formula/gh-source.rb"
    fi
fi
targets="$(sed '/^$/d' <<<"$targets")"
[ -z "$removed" ] || echo "Removed: $(tr '\n' ' ' <<<"$removed")"
if [ -z "$targets" ]; then
    echo "No formula and no cask to check."
    exit 0
fi
wanted="$(wc -l <<<"$targets" | tr -d ' ')"
echo "To check: $(tr '\n' ' ' <<<"$targets")"

if [ "$at_github" = true ]; then
    volume="$(brew --prefix)"
    apps="$RUNNER_TEMP/applications"
    mkdir -p "$apps"
    export HOMEBREW_NO_AUTO_UPDATE=1 HOMEBREW_NO_INSTALL_CLEANUP=1 HOMEBREW_NO_ENV_HINTS=1 HOMEBREW_NO_ANALYTICS=1
    fenced() { env -u GITHUB_TOKEN "$@"; }
    longest_build=5400
    take_turn() { :; }
    end_turn() { :; }
    taps="$(brew --repository)/Library/Taps"
    # setup-homebrew made a link to the checkout there, and wants it back when it cleans up.
    trap 'rm -rf "$taps/yarden-zamir/homebrew-tap"; ln -s "$GITHUB_WORKSPACE" "$taps/yarden-zamir/homebrew-tap"' EXIT
else
    home="$(cd "$HOME" && pwd -P)"
    cache="$home/Library/Caches/homebrew-tap-check"
    volume=/Volumes/brew
    apps="$volume/work/applications"
    taps="$volume/Library/Taps"
    mkdir -p "$cache" "$home/Library/Caches/navgator-build"

    not_here "A test of the way to GitHub."
    [ "$(uname -m)" = arm64 ] || not_here "It has no Apple chip."
    # This can also change while it waits.
    on_power() {
        local battery left
        battery="$(pmset -g batt)"
        case "$battery" in *"'Battery Power'"*) ;; *) return 0 ;; esac
        if grep -q '"AppleClamshellState" = Yes' <<<"$(ioreg -r -k AppleClamshellState -d 4)"; then
            not_here "Its lid is closed, and it runs on its battery."
        fi
        left="$(sed -n 's/.*[^0-9]\([0-9][0-9]*\)%.*/\1/p' <<<"$battery" | head -1)"
        [ "${left:-0}" -ge 30 ] || not_here "Its battery is at ${left:-0}%."
    }
    on_power
    xcode-select -p >/dev/null 2>&1 || not_here "The tools of Xcode are missing."

    # Another build ends, so it waits for that, up to 2 hours in the whole run. These are the rules of
    # scripts/mac-build.sh of navgator, and kitshn has a line of its own before this one (kitshn.recipe.ts).
    longest_wait="${MAC_CHECK_LONGEST_WAIT:-7200}"
    waited=0
    pause() {
        on_power
        [ "$waited" -lt "$longest_wait" ] || not_here "$1, and it waited $((longest_wait / 60)) minutes."
        [ "$1" = "${said:-}" ] || echo "It waits. $1."
        said="$1"
        sleep 30
        waited=$((waited + 30))
    }
    # One check at a time has the disk image. The kernel drops a lock with its process.
    exec 7>"$cache/lock"
    until lockf -s -t 0 7; do pause "It checks another pull request of this tap"; done

    # Only one thing compiles on this Mac at a time, also of navgator, which takes the same lock. A check of its main or a
    # release holds `first` while it waits, and goes ahead. Busy processors can stay busy all day, so they get 5 minutes,
    # and then it compiles with fewer jobs. This has nice 10 or more and gives way by itself, so that does not count.
    builds="$home/Library/Caches/navgator-build"
    processors="$(sysctl -n hw.logicalcpu)"
    busy=0
    jobs=6
    longest_build=2700
    used_by_owner() { LC_ALL=C ps -Ao ni=,pcpu= | LC_ALL=C awk '$1 < 10 { sum += $2 } END { print int(sum / 100) }'; }
    take_turn() {
        local used much
        exec 9>"$builds/lock"
        while :; do
            used="$(used_by_owner)"
            much="$((used * 4 >= processors * 3))"
            if [ "$much" = 1 ] && [ "$busy" -lt 300 ]; then
                busy=$((busy + 30))
                pause "Its processors are busy"
            elif ! (lockf -s -t 0 8) 8>"$builds/first"; then
                pause "A check of navgator or a release goes first"
            elif ! lockf -s -t 0 9; then
                pause "It builds something else"
            else
                break
            fi
        done
        if [ "$much" = 1 ]; then jobs=3 longest_build=5400; else jobs=6 longest_build=2700; fi
        echo "It compiles with $jobs jobs ($used of $processors processors are busy)."
    }
    end_turn() { exec 9>&-; }

    # The last run can have ended without a goodbye. Only a volume with our mark is ours.
    image="$cache/brew.sparseimage"
    let_go() { hdiutil detach -quiet "$volume" || hdiutil detach -quiet -force "$volume" || true; }
    if [ -e "$volume/.homebrew-tap-check" ]; then let_go; fi
    [ ! -e "$volume" ] || not_here "Another volume is at $volume."
    # It starts anew after 30 days, so old downloads go.
    if [ -n "$(find "$image" -maxdepth 0 -Btime +30 2>/dev/null)" ]; then rm -f "$image"; fi
    new() { hdiutil create -quiet -size 80g -type SPARSE -fs APFS -volname brew "$image"; }
    attach() { hdiutil attach -quiet -nobrowse -owners on "$image" 7>&-; }
    [ -e "$image" ] || new
    attach || { rm -f "$image"; new; attach; } || not_here "It could not open the disk image."
    trap let_go EXIT
    touch "$volume/.homebrew-tap-check" "$volume/.metadata_never_index"
    # Only the downloads stay. Homebrew checks each of them before it uses it.
    find "$volume" -mindepth 1 -maxdepth 1 ! -name cache ! -name '.homebrew-tap-check' ! -name '.metadata_never_index' \
        ! -name '.fseventsd' ! -name '.Trashes' -exec rm -rf {} +
    mkdir -p "$volume/cache" "$volume/work/home" "$volume/work/tmp" "$apps"

    developer="$(xcode-select -p)/usr/bin"
    user_tmp="$(cd "$(getconf DARWIN_USER_TEMP_DIR)" && pwd -P)"
    # Closed for all that runs here. The keychain of the owner is a file in their home. ca-certificates reads the public
    # certificates of macOS with `security`, so a build may start that. Homebrew itself may not.
    closed="(deny file-read-data file-write* process-exec* (subpath \"$home\") (subpath \"/opt/homebrew\") (subpath \"/usr/local\"))
(deny file-write* (subpath \"/Applications\"))
(deny user-preference-write lsopen appleevent-send)
(deny sysctl-read (sysctl-name-prefix \"kern.procargs\"))
(deny network-outbound (remote tcp \"localhost:4783\"))
(deny process-exec* (literal \"/usr/bin/sudo\") (literal \"/bin/launchctl\")
  (literal \"/usr/bin/osascript\") (literal \"/usr/bin/open\"))
(deny mach-lookup (global-name \"com.apple.securityd.xpc\") (global-name \"com.apple.pasteboard.1\"))"
    # The last rule that matches decides. Port 4783 is the mesh of kitshn. The `git` of /usr/bin is a starter that keeps
    # a cache in the closed folder, so PATH begins with the real tools.
    fence="(version 1)
(allow default)
(deny file-write* signal)
(allow signal (target same-sandbox) (target children))
(allow file-write* (subpath \"/dev\") (subpath \"/private/var/folders\") (subpath \"$volume\"))
(deny file-read-data file-write* (subpath \"$user_tmp\"))
(allow file-read-data (literal \"$user_tmp/xcrun_db\"))
(deny network-outbound (remote unix-socket))
(allow network-outbound (subpath \"$volume\") (literal \"/private/var/run/mDNSResponder\"))
$closed
(deny process-exec* (literal \"/usr/bin/security\"))
(deny mach-lookup (global-name \"com.apple.SecurityServer\"))
(allow process-exec* (literal \"/usr/bin/sandbox-exec\") (with no-sandbox))"
    # `env -i` drops all variables of the service of kitshn.
    fenced() {
        (cd "$volume/work" && nice -n 10 sandbox-exec -p "$fence" \
            env -i HOME="$volume/work/home" USER="$(id -un)" TMPDIR="$volume/work/tmp" LANG=en_US.UTF-8 \
            PATH="$volume/bin:$developer:/usr/bin:/bin:/usr/sbin:/sbin" GIT_CONFIG_NOSYSTEM=1 GIT_CONFIG_GLOBAL=/dev/null \
            HOMEBREW_CACHE="$volume/cache" HOMEBREW_TEMP="$volume/work/tmp" HOMEBREW_LOGS="$volume/work/logs" \
            HOMEBREW_MAKE_JOBS="$jobs" HOMEBREW_NO_AUTO_UPDATE=1 HOMEBREW_NO_INSTALL_CLEANUP=1 HOMEBREW_NO_ANALYTICS=1 \
            HOMEBREW_NO_ENV_HINTS=1 HOMEBREW_NO_COLOR=1 HOMEBREW_NO_EMOJI=1 CI=1 \
            "$@" 7>&- 9>&- </dev/null)
    }

    # The newest release of Homebrew, as people have it.
    version="$(command git ls-remote --tags --refs https://github.com/Homebrew/brew | sed 's|.*refs/tags/||' |
        grep -E '^[0-9]+\.[0-9]+\.[0-9]+$' | sort -t. -k1,1n -k2,2n -k3,3n | tail -1)"
    [ -n "$version" ] || not_here "It could not reach GitHub."
    echo "Homebrew $version in $volume."
    fenced git clone -q --depth 1 --branch "$version" -c advice.detachedHead=false \
        https://github.com/Homebrew/brew "$volume/work/brew" || not_here "It could not get Homebrew."
    mv "$volume/work/brew"/* "$volume/work/brew"/.[!.]* "$volume/"
    # At the end of the rules of Homebrew. It must be there once, or the probe finds the hole.
    CLOSED="$closed" perl -0pi -e 's/^( *\(allow default\)[^\n]*\n)/$1$ENV{CLOSED}\n/m' \
        "$volume/Library/Homebrew/extend/os/mac/sandbox.rb"
fi

# A copy of the commit as the tap, so that a build cannot change the checkout.
rm -rf "$taps/yarden-zamir/homebrew-tap"
mkdir -p "$taps/yarden-zamir/homebrew-tap"
git archive HEAD | tar -x -C "$taps/yarden-zamir/homebrew-tap"
in_tap() { fenced git -C "$taps/yarden-zamir/homebrew-tap" -c user.name=check -c user.email=check@localhost "$@"; }
in_tap init -q -b main
in_tap add -A
in_tap commit -q -m "The commit to check"
in_tap remote add origin https://github.com/Yarden-zamir/homebrew-tap
fenced brew trust --tap "$tap"

if [ "$at_github" != true ]; then
    # A hole in a fence must stop the check, and not wait until somebody uses it. First the one around Homebrew.
    secret="$(mktemp "$cache/fence.XXXXXX")"
    trap 'rm -f "$secret"; let_go' EXIT
    must_fail() {
        if fenced "$@" >/dev/null 2>&1; then failed "The fence has a hole: $*"; fi
    }
    fenced true
    must_fail cat "$secret"
    must_fail touch "$secret"
    must_fail ls "$home/.ssh"
    must_fail ls /opt/homebrew
    must_fail touch /opt/homebrew/hole
    must_fail touch /Applications/hole
    must_fail /usr/bin/security list-keychains
    must_fail curl -q -s --max-time 5 http://localhost:4783
    # Then the one of Homebrew around a build and a test, with a formula that tries.
    mkdir -p "$taps/check/homebrew-fence/Formula"
    echo probe >"$volume/work/probe.txt"
    cat >"$taps/check/homebrew-fence/Formula/fence-probe.rb" <<PROBE
class FenceProbe < Formula
  desc "Tries to leave the fence"
  homepage "https://github.com/Yarden-zamir/homebrew-tap"
  url "file://$volume/work/probe.txt"
  version "1"
  sha256 "$(shasum -a 256 "$volume/work/probe.txt" | cut -d' ' -f1)"

  def try_all
    [["cat", "$secret"], ["touch", "$secret"], ["ls", "$home/.ssh"], ["ls", "$home/Library/Keychains"], ["ls", "/opt/homebrew"],
     ["touch", "/opt/homebrew/hole"], ["touch", "/Applications/hole"], ["touch", "$home/hole"],
     ["touch", "$volume/bin/hole"], ["cat", "$home/Library/Keychains/login.keychain-db"],
     ["curl", "-q", "-s", "--max-time", "5", "http://localhost:4783"]].each do |command|
      raise "The fence has a hole: #{command.join(" ")}" if quiet_system(*command)
    end
  end

  def install
    try_all
    prefix.install "probe.txt"
  end

  test do
    try_all
  end
end
PROBE
    (fenced brew trust --tap check/fence && fenced brew install --build-from-source check/fence/fence-probe &&
        fenced brew test check/fence/fence-probe) >"$volume/work/probe.log" 2>&1 ||
        { cat "$volume/work/probe.log"; failed "The probe of the fence failed."; }
    fenced brew uninstall check/fence/fence-probe >/dev/null
    echo "The fence holds."
fi

report=""
bad=""
checked=0
family() {
    local one
    for one in $(pgrep -P "$1"); do echo "$one"; family "$one"; done
}
# Runs a command, and ends it with all that it started when it takes too long.
limited() {
    local pid end="$((SECONDS + longest_build))"
    fenced "$@" &
    pid=$!
    while kill -0 "$pid" 2>/dev/null; do
        if [ "$SECONDS" -ge "$end" ]; then
            echo "It took more than $((longest_build / 60)) minutes."
            # shellcheck disable=SC2046
            kill -KILL $(family "$pid") "$pid" 2>/dev/null || true
        fi
        sleep 1
    done
    wait "$pid"
}
# Runs one step, notes how it went, and goes on with the next one.
step() {
    local what="$1"
    shift
    echo "==> $name: $what"
    if limited "$@"; then
        steps="$steps, $what passed"
    else
        steps="$steps, $what FAILED"
        good=false
        echo "::error file=$path,line=1::$name: $what failed"
        return 1
    fi
}
while read -r path <&3; do
    name="$(basename "$path" .rb)"
    full="$tap/$name"
    steps=""
    good=true
    case "$path" in
    Formula/*)
        step audit brew audit --strict --formula "$full" || true
        # All that is ready comes first, so that nobody waits for a download. A formula that needs nothing to build, such as
        # Rust, only copies files.
        turn=false
        if step packages brew install --formula --only-dependencies --build-from-source "$full" &&
            step sources brew fetch --formula --build-from-source "$full"; then
            if grep -q '=> :build' "$path"; then
                turn=true
                take_turn
            fi
            step build brew install --formula --build-from-source "$full" || true
            if $turn; then end_turn; fi
        fi
        if [ "${steps%, build passed}" != "$steps" ]; then
            if grep -qE '^  test do' "$path"; then
                step test brew test --verbose "$full" || true
            else
                steps="$steps, it has no test"
            fi
        fi
        checked=$((checked + 1))
        # The next one must not find the packages of this one.
        fenced brew uninstall --formula --force "$full" >/dev/null 2>&1 || true
        fenced brew autoremove >/dev/null 2>&1 || true
        ;;
    Casks/*)
        step audit brew audit --strict --cask "$full" || true
        # `brew uninstall` would also ask the app of the owner to quit, so nothing here takes a cask off again.
        if step install brew install --cask --appdir="$apps" "$full"; then
            for app in "$apps"/*.app; do
                [ ! -d "$app" ] || step "signature of $(basename "$app")" codesign --verify --deep --strict "$app" || true
            done
        fi
        rm -rf "${apps:?}"/*
        checked=$((checked + 1))
        ;;
    esac
    if $good; then mark=ok; else mark=FAILED; bad="$bad $name"; fi
    report="$report$mark  $name: ${steps#, }"$'\n'
done 3<<<"$targets"

echo
echo "$report"
[ "$checked" = "$wanted" ] || failed "Only $checked of $wanted were checked."
[ -z "$bad" ] || failed "Failed:$bad"
echo "All $checked passed."
exit
}
