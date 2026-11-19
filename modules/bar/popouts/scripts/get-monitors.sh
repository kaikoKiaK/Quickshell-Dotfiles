#!/bin/sh
# Emit monitor and input records for the Monitors popout.
# Fields are tab separated so monitor/input names containing "|" are safe:
#
#   <bus>\t<monitor name>
#   input\t<bus>\t<hex>\t<input name>
#
# Diagnostics are written to stderr and surfaced in the popout.

set -u

if ! command -v ddcutil >/dev/null 2>&1; then
    echo "ddcutil is not installed" >&2
    exit 127
fi

detect_out="$(mktemp)" || exit 1
detect_err="$(mktemp)" || exit 1
trap 'rm -f "$detect_out" "$detect_err"' EXIT

if ! ddcutil detect --brief >"$detect_out" 2>"$detect_err"; then
    error_line="$(sed -n '/[^[:space:]]/{p;q;}' "$detect_err")"
    case "$error_line" in
        *"No displays found"*)
            echo "No DDC monitors detected" >&2
            ;;
        "")
            echo "ddcutil could not detect any monitors" >&2
            ;;
        *)
            printf '%s\n' "$error_line" >&2
            ;;
    esac
    exit 1
fi

awk '
/I2C bus:/ { bus = $3; sub(".*i2c-", "", bus) }
/Monitor:/ {
  line = $0
  sub("^[ \t]*Monitor:[ \t]*", "", line)
  gsub(/[ \t]+/, " ", line)
  if (bus != "") print bus "\t" line
  bus = ""
}
' "$detect_out" | while IFS="$(printf '\t')" read -r bus name; do
    [ -z "$bus" ] && continue

    printf '%s\t%s\n' "$bus" "$name"

    ddcutil --bus="$bus" capabilities 2>/dev/null | awk -v b="$bus" -v OFS="\t" '
    /Feature: 60/ { inInput = 1; next }
    inInput && /^[[:space:]]*Feature:/ { exit }
    inInput && /Values:/ { inValues = 1; next }
    inValues && /^[[:space:]]+[0-9a-fA-F]{2}:/ {
      line = $0
      sub(/^[[:space:]]+/, "", line)
      hex = substr(line, 1, 2)
      sub(/^[0-9a-fA-F]{2}:[[:space:]]*/, "", line)
      gsub(/[[:space:]]+/, " ", line)
      print "input", b, tolower(hex), line
    }
    '
done
