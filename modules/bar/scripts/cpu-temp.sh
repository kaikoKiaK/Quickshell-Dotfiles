#!/bin/sh
# Print the CPU package temperature in millidegrees Celsius.
#
# The kernel assigns hwmon/thermal zone numbers at boot and BIOS changes can
# shuffle them, so resolve the sensor by name/type instead of hardcoding an
# index. Prints nothing if no CPU sensor is available.

export LC_ALL=C

# Preferred: hwmon drivers that expose a package temperature.
for h in /sys/class/hwmon/hwmon*; do
    [ -r "$h/name" ] || continue
    case "$(cat "$h/name" 2>/dev/null)" in
    coretemp | k10temp | zenpower)
        for label in "$h"/temp*_label; do
            [ -r "$label" ] || continue
            if [ "$(cat "$label" 2>/dev/null)" = "Package id 0" ]; then
                cat "${label%_label}_input" 2>/dev/null && exit 0
            fi
        done
        if [ -r "$h/temp1_input" ]; then
            cat "$h/temp1_input" 2>/dev/null && exit 0
        fi
        ;;
    esac
done

# Fallback: the kernel's package thermal zone, whatever its number is now.
for z in /sys/class/thermal/thermal_zone*; do
    [ -r "$z/type" ] || continue
    case "$(cat "$z/type" 2>/dev/null)" in
    x86_pkg_temp | cpu-thermal | cpu_thermal | soc_thermal)
        cat "$z/temp" 2>/dev/null && exit 0
        ;;
    esac
done
