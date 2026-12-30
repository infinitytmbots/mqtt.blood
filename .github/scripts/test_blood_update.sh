#!/usr/bin/env bash
# Exercise the updater with local Git remotes and canned GitHub responses. No credentials or network needed.
set -euo pipefail
fail() { echo "Updater test failed: $*" >&2; exit 1; }
script="$(cd "$(dirname "$0")" && pwd)/blood_update.sh"
scratch=$(mktemp -d)
trap 'rm -rf "$scratch"' EXIT
cd "$scratch"
export RUNNER_TEMP="$PWD" GITHUB_OUTPUT="$PWD/outputs" GITHUB_REPOSITORY=owner/test GITHUB_SERVER_URL=https://example.invalid
export original='' PIN=0.0.9 NEWEST=0.0.10 TESTS=success
mkdir update bin
export PATH="$PWD/bin:$PATH"
cat > bin/gh <<'MOCK'
#!/usr/bin/env bash
set -eu
cd "$RUNNER_TEMP"
case "$*" in
    "api repos/anomalyco/blood/releases/latest "*) echo "v$NEWEST" ;;
    "api --paginate "*"state=all&head=owner:blood-$NEWEST "*) jq -r "${!#}" matching.json ;;
    "api --paginate "*"state=open "*) jq -r "${!#}" open.json ;;
    "api repos/owner/test/actions/workflows/ci.yml/runs?event=workflow_dispatch&branch=blood-$NEWEST&head_sha=$original&per_page=1 "*) echo "${RUNS:-0}" ;;
    "pr create "*) echo create >> events; echo "$GITHUB_SERVER_URL/$GITHUB_REPOSITORY/pull/10"; exit "${CREATE_RC:-0}" ;;
    "workflow run ci.yml --repo owner/test --ref blood-$NEWEST") echo dispatch >> events; exit "${DISPATCH_RC:-0}" ;;
    "pr close "*) echo "close $3" >> events ;;
    *) echo "Unexpected gh command: $*" >&2; exit 2 ;;
esac
MOCK
chmod +x bin/gh

git init -q -b main seed
cd seed
echo '    toolchain: "0.0.9"' > package.blood
git add package.blood
git -c user.name=Test -c user.email=test@example.invalid commit -qm initial
echo '    toolchain: "0.0.10"' > package.blood
git diff > ../update/changes.patch
git clone -q --bare . ../remote.git
cd ..
git clone -q remote.git first
git clone -q remote.git second
branch="blood-$NEWEST"
remote_head() { git --git-dir=remote.git rev-parse "$branch"; }

# Even a branch that could be fast-forwarded belongs to its creator.
git clone -q --bare remote.git existing.git
git --git-dir=existing.git branch "$branch" main
git clone -q existing.git collision
if (cd collision && bash "$script" propose) >collision.log 2>&1; then fail "accepted a branch collision"; fi
[[ "$(git --git-dir=existing.git rev-parse main)" == "$(git --git-dir=existing.git rev-parse "$branch")" ]] || fail "overwrote existing branch"
[[ ! -f events ]] || fail "opened a PR for a different branch"

# Retry PR creation after a failed attempt, without replacing the original commit.
if (cd first && CREATE_RC=1 GIT_COMMITTER_DATE=2026-01-01T00:00:00Z bash "$script" propose) >first.log 2>&1; then fail "ignored PR failure"; fi
original=$(remote_head)
if (cd second && DISPATCH_RC=1 bash "$script" propose) >second.log 2>&1; then fail "ignored dispatch failure"; fi
[[ "$(remote_head)" == "$original" && "$(head -n 1 body.md)" == "<!-- blood-update $original -->" ]] || fail "lost the original commit"
[[ "$(cat events)" == $'create\ncreate\ndispatch' ]] || fail "unexpected PR retry sequence"

# Only an untouched, older update from the bot in this repository may close.
jq -n --arg sha "$original" --rawfile body body.md '
    def pr($n): {number:$n, state:"open", user:{login:"github-actions[bot]"}, body:$body,
        base:{repo:{full_name:"owner/test"}}, head:{repo:{full_name:"owner/test"},ref:"blood-0.0.\($n)",sha:$sha}};
    [pr(9), pr(10), pr(11), (pr(8) | .user.login="maintainer"), (pr(7) | .head.sha="amended"),
     (pr(6) | .head.repo.full_name="fork/test"), (pr(5) | .body="unrelated")]
' > open.json
cd first
git switch -q main
jq '[.[1] | .state="closed"]' ../open.json > ../matching.json
bash "$script" versions
[[ ! -s "$GITHUB_OUTPUT" ]] || fail "reopened a closed update"
jq '[.[1]]' ../open.json > ../matching.json
bash "$script" versions
[[ "$(cat "$GITHUB_OUTPUT")" == "retry=$NEWEST" ]] || fail "missed a failed dispatch"
: > ../events
RUNS=1 bash "$script" retry
[[ ! -s ../events ]] || fail "dispatched twice"
bash "$script" retry
[[ "$(cat ../events)" == $'dispatch\nclose 9' ]] || fail "wrong dispatch or PR closure"
: > "$GITHUB_OUTPUT"
RUNS=1 bash "$script" versions
[[ ! -s "$GITHUB_OUTPUT" ]] || fail "scheduled another retry after CI ran"
echo "Blood updater tests passed."
