#!/bin/sh
# Lists audio streams that are not controlled by the Brave/Spotify sliders.
# Output: sinkInputIndex~|~applicationName~|~mediaName~|~volumePercent
pactl list sink-inputs | awk '
function emit() {
  if (idx != "" && app != "" && tolower(app) !~ /^(brave|spotify|paplay)/)
    print idx "~|~" app "~|~" media "~|~" vol
}
/^Sink Input #/ {
  emit()
  gsub("#", "", $3)
  idx = $3; app = ""; media = ""; vol = ""
  next
}
/^[ \t]*Volume:/ && vol == "" {
  for (i = 1; i <= NF; i++) {
    if ($i ~ /%/) {
      gsub("%", "", $i)
      vol = $i
      break
    }
  }
  next
}
/^[ \t]*application\.name = "/ {
  app = $0
  sub(/^[^"]*"/, "", app)
  sub(/".*$/, "", app)
  next
}
/^[ \t]*media\.name = "/ {
  media = $0
  sub(/^[^"]*"/, "", media)
  sub(/".*$/, "", media)
  next
}
END { emit() }
'
