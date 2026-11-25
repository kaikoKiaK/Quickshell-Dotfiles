#!/bin/sh
# One-shot system snapshot for SystemMonitorPopout.qml.
# Every line is tab separated so names containing spaces stay intact.

export LC_ALL=C

# ── Memory (kB) ──────────────────────────────────────────────────────
awk -F: '
    /^MemTotal:/     { gsub(/ kB/, "", $2); print "MEM\t" $2 }
    /^MemAvailable:/ { gsub(/ kB/, "", $2); print "MEMAVAIL\t" $2 }
' /proc/meminfo

# ── Root filesystem (bytes) ──────────────────────────────────────────
df -B1 / 2>/dev/null | awk 'NR == 2 { print "DISK\t" $3 "\t" $2 }'

# ── Temperatures (millidegrees) ──────────────────────────────────────
pkg=""
peak=""
for h in /sys/class/hwmon/hwmon*; do
    [ "$(cat "$h/name" 2>/dev/null)" = "coretemp" ] || continue
    for f in "$h"/temp*_input; do
        v=$(cat "$f" 2>/dev/null) || continue
        case "$v" in ""|*[!0-9]*) continue ;; esac
        if [ -z "$peak" ] || [ "$v" -gt "$peak" ]; then peak="$v"; fi
        if [ "$(cat "${f%_input}_label" 2>/dev/null)" = "Package id 0" ]; then
            pkg="$v"
        fi
    done
done

if [ -z "$peak" ]; then
    for f in /sys/class/thermal/thermal_zone*/temp; do
        v=$(cat "$f" 2>/dev/null) || continue
        case "$v" in ""|*[!0-9]*) continue ;; esac
        if [ -z "$peak" ] || [ "$v" -gt "$peak" ]; then peak="$v"; fi
    done
fi

[ -n "$pkg" ] || pkg="$peak"
[ -n "$pkg" ] || pkg=-1
printf 'TEMP\t%s\n' "$pkg"

# ── Thread count ─────────────────────────────────────────────────────
awk '{ split($4, a, "/"); print "THREADS\t" a[2] }' /proc/loadavg

# ── Logical CPU count (top reports CPU relative to one core) ─────────
cores=$(getconf _NPROCESSORS_ONLN 2>/dev/null || nproc 2>/dev/null || echo 1)
printf 'CORES\t%s\n' "$cores"

# ── Raw CPU counters (QML turns these into deltas) ───────────────────
awk '/^cpu / { print "CPU\t" $0 }' /proc/stat

# ── Per-process current CPU%, RSS and command ────────────────────────
# The second top sample reports CPU usage over the sample interval rather
# than the process' lifetime average. Skip the collector's own helper
# processes so they don't flicker into the list.
skip_pid=$$
top -b -n 2 -d 0.4 -o %CPU -w 512 2>/dev/null | awk -v skip="$skip_pid" '
    /^top - / { block++ }
    block == 2 && $1 ~ /^[0-9]+$/ && $6 > 0 {
        name = ""
        for (i = 12; i <= NF; i++) name = name (i == 12 ? "" : " ") $i
        if (name == "top" || name == "awk" || $1 == skip) next
        printf "PROC\t%s\t%s\t%s\t%s\n", $1, $9, $6, name
    }
'
