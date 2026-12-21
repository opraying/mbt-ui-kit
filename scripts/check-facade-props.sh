#!/usr/bin/env bash
# Facade props gate (Component Authoring Spec v11 P4, task D).
#
# Every labelled parameter of a UiKitComponents facade function must be
# declared by its component's spec in UiKitSpec (`find_component_spec`):
#
#   - `foo` / `foo?`  -> a PropSpec named `foo` (spec names compare in
#                         snake_case, so `openIds` matches `open_ids`);
#   - `on_bar`        -> an EventSpec named `bar`;
#   - always allowed: `testid`, `class`, `key`, `id`, and the Bind seeds
#     `initial` / `initial_<prop>` (spec §3.4: `x? : Bind[T]` + `initial`).
#
# Reverse: every required (non-optional) PropSpec must be a facade parameter.
# A facade function whose name is not the snake_case of a spec `js_name` fails.
#
# Deliberate facade-only parameters (typed conveniences that never reach the
# prop bag) are listed in scripts/facade-props/allow.txt as `fn.param` (or
# `fn.*`) with a reason. The list is a ratchet: an entry that no longer
# matches a parameter fails too, so shrink it when you remove one.
#
#   scripts/check-facade-props.sh          # check
#   scripts/check-facade-props.sh update   # rewrite allow.txt from the drift (review the diff!)
set -euo pipefail
DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "${DIR}"
ALLOW=scripts/facade-props/allow.txt
mode="${1:-check}"

tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT

# spec lines: "<fn> P <prop> <opt|req>" / "<fn> E <event>"
find UiKitSpec -name '*.mbt' ! -name '*_test.mbt' -print0 | sort -z | xargs -0 cat | awk '
  function snake(s,   out, i, c) {
    out = ""
    for (i = 1; i <= length(s); i++) {
      c = substr(s, i, 1)
      if (c ~ /[A-Z]/) { if (i > 1) out = out "_"; out = out tolower(c) } else out = out c
    }
    return out
  }
  /js_name: "/ { match($0, /js_name: "[^"]*"/); js = substr($0, RSTART + 10, RLENGTH - 11); sub(/^.*:/, "", js); fn = snake(js); print fn " S"; next }
  fn == "" { next }
  {
    line = $0
    while (match(line, /PropSpec::(value|slot)\("[^"]*"/)) {
      seg = substr(line, RSTART, RLENGTH); rest = substr(line, RSTART + RLENGTH)
      name = seg; sub(/^[^"]*"/, "", name); sub(/"$/, "", name)
      opt = (seg ~ /slot/ || rest !~ /^[^)]*optional=false/) ? "opt" : "req"
      print fn " P " snake(name) " " opt
      line = rest
    }
    line = $0
    while (match(line, /EventSpec::new\("[^"]*"/)) {
      seg = substr(line, RSTART, RLENGTH); name = seg; sub(/^[^"]*"/, "", name); sub(/"$/, "", name)
      print fn " E " name
      line = substr(line, RSTART + RLENGTH)
    }
  }' | sort -u >"$tmp/spec"

# facade lines: "<fn> <param>" for labelled params of ViewNode-returning functions
grep -E '^pub fn(\[[^]]*\])? [a-z_0-9]+\(.*-> @Ui\.ViewNode\[' UiKitComponents/pkg.generated.mbti \
  | sed -E 's/^pub fn(\[[^]]*\])? ([a-z_0-9]+)\((.*)\) -> @Ui\.ViewNode\[.*/\2 \3/' \
  | while read -r fn params; do
      echo "$fn @"
      grep -oE '(^|, )[a-z_0-9]+[?~] :' <<<"$params" | sed -E 's/^(, )?([a-z_0-9]+)[?~] :/\2/' | sed "s/^/$fn /" || true
    done | sort -u >"$tmp/facade"

drift="$tmp/drift"; : >"$drift"; errors="$tmp/errors"; : >"$errors"
while read -r fn p; do
  if [[ "$p" == "@" ]]; then
    grep -q "^$fn S$" "$tmp/spec" || echo "$fn.* # no UiKitSpec component spec" >>"$drift"
    continue
  fi
  case "$p" in testid|class|key|id|initial|initial_*) continue ;; esac
  if [[ "$p" == on_* ]]; then
    grep -q "^$fn E ${p#on_}$" "$tmp/spec" || echo "$fn.$p # no EventSpec \"${p#on_}\"" >>"$drift"
  else
    grep -qE "^$fn P $p (opt|req)$" "$tmp/spec" || echo "$fn.$p # no PropSpec \"$p\"" >>"$drift"
  fi
done <"$tmp/facade"
# reverse: required spec props must be facade params
awk '$2 == "P" && $4 == "req" { print $1, $3 }' "$tmp/spec" | while read -r fn p; do
  grep -q "^$fn @$" "$tmp/facade" || continue
  grep -q "^$fn $p$" "$tmp/facade" || echo "$fn: required PropSpec \"$p\" is not a facade parameter" >>"$errors"
done
# a whole-function drift entry subsumes its parameter entries
{ grep -E '^[a-z_0-9]+\.\* ' "$drift" || true; } | cut -d' ' -f1 | sed 's/\.\*$//' | while read -r fn; do
  grep -v "^$fn\.[a-z_]" "$drift" >"$drift.tmp" || true; mv "$drift.tmp" "$drift"
done
sort -u -o "$drift" "$drift"

if [[ "$mode" == update ]]; then
  { echo "# Facade-only parameters (see scripts/check-facade-props.sh). Keep a reason on each line."
    while read -r key _; do
      old="$(awk -v k="$key" '$1 == k' "$ALLOW" 2>/dev/null | head -1)"
      if [[ -n "$old" ]]; then echo "$old"; else awk -v k="$key" '$1 == k' "$drift" | head -1; fi
    done < <(cut -d' ' -f1 "$drift"); } >"$ALLOW.new"
  mv "$ALLOW.new" "$ALLOW"
  echo "check-facade-props: wrote $ALLOW ($(grep -vc '^#' "$ALLOW") entries)"
fi

{ grep -vE '^(#|$)' "$ALLOW" || true; } | cut -d' ' -f1 | sort -u >"$tmp/allow"
cut -d' ' -f1 "$drift" | sort -u >"$tmp/found"
fail=0
while read -r k; do echo "check-facade-props: ${k} is not in its UiKitSpec spec ($(awk -v k="$k" '$1 == k' "$drift" | head -1 | sed 's/^[^#]*# //')); declare it or add it to $ALLOW"; fail=1; done < <(comm -23 "$tmp/found" "$tmp/allow")
while read -r k; do echo "check-facade-props: stale $ALLOW entry ${k}; remove it"; fail=1; done < <(comm -13 "$tmp/found" "$tmp/allow")
if [[ -s "$errors" ]]; then sed 's/^/check-facade-props: /' "$errors"; fail=1; fi
fns="$(grep -c ' @$' "$tmp/facade")"; specs="$(grep -c ' S$' "$tmp/spec")"
if [[ "$fail" == 0 ]]; then
  echo "check-facade-props: OK ($fns facade functions vs $specs specs; $(wc -l <"$tmp/allow" | tr -d ' ') allowlisted facade-only params)"
fi
exit "$fail"
