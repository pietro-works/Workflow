#!/usr/bin/env bash
# Checks clog, the change-log writer, inside a throwaway git repo.
# The check strings are evaluated lazily, so shellcheck sees their variables as unused.
# shellcheck disable=SC2016,SC2034
set -u

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)"
CLOG="$REPO/clog/clog"
WORK="$(mktemp -d "${TMPDIR:-/tmp}/clog-test.XXXXXX")"
trap 'rm -rf "$WORK"' EXIT
export HOME="$WORK/home"
mkdir -p "$HOME"
P="$WORK/proj"
mkdir -p "$P/src" "$P/gdp/runs/r1"
git -C "$P" init -q
git -C "$P" -c user.email=t@example.invalid -c user.name=t commit -q --allow-empty -m init
printf 'x\n' >"$P/src/a.js"
git -C "$P" add src/a.js
git -C "$P" -c user.email=t@example.invalid -c user.name=t commit -q -m a
LOG="$P/.change-log.tsv"
RUNS="$P/.run-log.tsv"

fail=0
ok() { printf '  PASS  %s\n' "$1"; }
bad() { printf '  FAIL  %s\n' "$1"; fail=$((fail + 1)); }
check() { if eval "$2"; then ok "$1"; else bad "$1"; fi; }
c() { (cd "$P" && python3 "$CLOG" "$@"); }
nf() { awk -F'\t' '{print NF}' "$1" | sort -u | tr '\n' ' '; }

echo "add"
c add --json '{"path":"src/a.js","intent":"fix\tpoll","after":"line one\nline two","verify":"node --test","result":"pass"}' >/dev/null
check "writes one 17-field row" '[ "$(wc -l <"$LOG" | tr -d " ")" = 1 ] && [ "$(nf "$LOG")" = "17 " ]'
check "flattens tabs and newlines" 'awk -F"\t" "{exit !(\$7==\"fix poll\" && \$10==\"line one line two\")}" "$LOG"'
check "infers op M for a tracked file" '[ "$(cut -f2 "$LOG")" = M ]'
check "fills ts, risk, impact defaults" 'awk -F"\t" "{exit !(\$1 ~ /^20[0-9][0-9]-.*Z$/ && \$12==\"low\" && \$13==\"behavior\")}" "$LOG"'
c add --json '{"path":"src/new.js","intent":"add","after":"new","verify":"v","result":"pass (3/3)"}' >/dev/null
check "infers op D for a missing file" '[ "$(sed -n 2p "$LOG" | cut -f2)" = D ]'
check "moves result detail into verify" 'sed -n 2p "$LOG" | awk -F"\t" "{exit !(\$15==\"pass\" && \$14==\"v => 3/3\")}"'
printf 'y\n' >"$P/src/new.js"
c add --json '{"path":"src/new.js","intent":"add","after":"new","verify":"v","result":"pass"}' >/dev/null
check "infers op A for an untracked file" '[ "$(sed -n 3p "$LOG" | cut -f2)" = A ]'
c add --json "{\"path\":\"$P/src/a.js\",\"intent\":\"abs\",\"after\":\"see $HOME/x and ghp_abcdefghijklmnopqrstuvwxyz0123 and a@b.io\",\"verify\":\"v\",\"result\":\"fail\"}" >/dev/null
check "makes absolute paths repo-relative" '[ "$(sed -n 4p "$LOG" | cut -f3)" = src/a.js ]'
check "redacts home, tokens and emails" 'sed -n 4p "$LOG" | cut -f10 | grep -q "see ~/x and \[redacted\] and \[email\]"'

echo "reject"
c add --json '{"path":"a","intent":"i","after":"a","verify":"v","result":"pass","colour":"red"}' 2>/dev/null
check "unknown key exits 2" '[ $? = 2 ]'
c add --json '{"path":"a","intent":"i","after":"a","verify":"v","result":"pass","risk":"huge"}' 2>/dev/null
check "bad enum exits 2" '[ $? = 2 ]'
c add --json '{"path":"a","intent":"i","after":"a","verify":"v","result":"done"}' 2>/dev/null
check "unknown result exits 2" '[ $? = 2 ]'
c add --json '{"path":"a","intent":"i","verify":"v","result":"pass"}' 2>/dev/null
check "missing required field exits 2" '[ $? = 2 ]'
check "rejected rows write nothing" '[ "$(wc -l <"$LOG" | tr -d " ")" = 4 ]'

echo "routing and groups"
c add --json '[{"path":"gdp/runs/r1/verdicts.json","impact":"data","intent":"run","after":"84","verify":"v","result":"pass"},{"path":"src/a.js","intent":"gate","after":"g","verify":"v","result":"pass"}]' >/dev/null
check "run telemetry goes to .run-log.tsv" '[ "$(wc -l <"$RUNS" | tr -d " ")" = 1 ]'
check "one call shares one change_id" '[ "$(tail -1 "$LOG" | cut -f5)" = "$(cut -f5 "$RUNS")" ]'
c add --json '{"path":"src/a.js","intent":"new rule","after":"a","verify":"v","result":"pass","invariant":"poll stays under 1s","supersedes":"'"$(sed -n 1p "$LOG" | cut -f5)"'"}' >/dev/null
check "supersedes lands in comment" 'tail -1 "$LOG" | cut -f17 | grep -q "^supersedes:c"'

echo "concurrency"
for i in $(seq 1 25); do
  c add --json "{\"path\":\"src/a.js\",\"intent\":\"p$i\",\"after\":\"$(printf 'z%.0s' $(seq 1 300))\",\"verify\":\"v\",\"result\":\"pass\"}" >/dev/null &
done
wait
check "25 parallel writers, 25 whole rows" '[ "$(grep -c "	p[0-9]*	" "$LOG")" = 25 ] && [ "$(nf "$LOG")" = "17 " ]'

echo "read"
check "tail is bounded" '[ "$(c tail -n 3 2>/dev/null | wc -l | tr -d " ")" = 4 ]'
check "tail filters by path" '! c tail -n 100 --path gdp/ 2>/dev/null | sed 1d | grep -q .'
check "invariants lists each rule once" 'c invariants --path src/a.js | grep -q "poll stays under 1s"'

echo "check"
c check 2>/dev/null
check "valid log passes" '[ $? = 0 ]'
printf '2026-01-01T00:00:00Z\tM\tsrc/a.js\tx\n' >>"$LOG"
c check >/dev/null 2>&1
check "short row fails" '[ $? = 1 ]'
git -C "$P" add .change-log.tsv
c check --staged >/dev/null 2>&1
check "--staged catches the bad row" '[ $? = 1 ]'

echo "repair"
R="$WORK/r/.change-log.tsv"
mkdir -p "$WORK/r"
{
  printf '2026-01-01T00:00:00Z\tA\tf\t-\tc1\t-\tintent\tbefore\tafter\tinv\tlow\tdocs\tv\tpass\tgit revert\n'                     # 16: no anchor
  printf '2026-01-01T00:00:01Z\tM\tf\t-\tc2\t-\tintent\tanc\t-\t-\tafter\tinv\tmed\tbehavior\tv\tpass\tgit revert\n'            # 17: dup dash
  printf '2026-01-01T00:00:02Z\tM\tf\t-\tc3\t-\tintent\tanc\tbefore\tafter\tinv\tlow\tdocs\tv\tpass 3/3\trb\t\n'                 # result detail
  printf '2026-01-01T00:00:03Z\tM\tf\t-\tc4\t-\tintent\tanc\tbefore\taf\n'                                                    # split by newline
  printf 'ter\tinv\tlow\tengine\tv\tpartial\trb\t\n'                                                                           # ...continued
  printf '2026-01-01T00:00:04.123Z\tM\tf\t-\tc5\t-\tintent\tanc\tbefore\tafter\tinv\tlow\tdocs\tv\tpass\trb\t\n'                # already valid
} >"$R"
python3 "$CLOG" repair --file "$R" --apply >/dev/null
check "repaired log passes check" 'python3 "$CLOG" check --file "$R" 2>/dev/null'
check "split row is joined" '[ "$(wc -l <"$R" | tr -d " ")" = 5 ]'
check "missing anchor becomes -" 'sed -n 1p "$R" | awk -F"\t" "{exit !(\$8==\"-\" && \$9==\"before\")}"'
check "partial result becomes fail, text kept" 'sed -n 4p "$R" | awk -F"\t" "{exit !(\$15==\"fail\" && \$14==\"v => partial\" && \$13==\"behavior\")}"'
check "repairs are labelled" '[ "$(grep -c "repaired:" "$R")" = 4 ]'
check "valid rows are untouched" 'sed -n 5p "$R" | grep -q "04.123Z" && ! sed -n 5p "$R" | grep -q repaired'
check "a backup is taken" 'ls "$HOME"/.claude/backups/clog/r.change-log.tsv.*.bak >/dev/null 2>&1'
sum="$(cksum <"$R")"
python3 "$CLOG" repair --file "$R" --apply >/dev/null
check "repair is idempotent" '[ "$(cksum <"$R")" = "$sum" ]'

echo
if [ "$fail" -eq 0 ]; then echo "all clog checks passed"; else echo "$fail clog check(s) failed"; exit 1; fi
