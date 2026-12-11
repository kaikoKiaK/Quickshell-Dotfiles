.pragma library

// Pure clipboard-history helpers. The singleton in ClipboardHistory.qml owns
// the live list and the Quickshell clipboard binding.

function addEntry(entries, text, maxEntries) {
  if (text === undefined || text === null) return entries;
  text = String(text);
  if (text.trim().length === 0) return entries;

  var next = entries.filter(function (entry) {
    return entry !== text;
  });
  next.unshift(text);
  if (next.length > maxEntries) next = next.slice(0, maxEntries);
  return next;
}

function preview(text, maxLength) {
  var oneLine = String(text).replace(/\s+/g, " ").trim();
  if (oneLine.length === 0) oneLine = "(whitespace)";
  if (oneLine.length > maxLength) oneLine = oneLine.slice(0, maxLength) + "…";
  return oneLine;
}

function results(entries, query) {
  var list = entries || [];
  var q = (query || "").toLowerCase();

  if (q !== "") {
    list = list.filter(function (text) {
      return String(text).toLowerCase().indexOf(q) >= 0;
    });
  }

  return list.map(function (text) {
    var value = String(text);
    var lines = value.split("\n").length;
    return {
      kind: "clipboard",
      text: value,
      preview: preview(value, 500),
      lines: lines,
      chars: value.length,
    };
  });
}
