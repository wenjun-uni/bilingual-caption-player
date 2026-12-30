"""Combine an original caption track with the browser player."""
from pathlib import Path
import json
import sys

root = Path(__file__).resolve().parent
track = Path(sys.argv[1]) if len(sys.argv) > 1 else root / "example.json"
rows = json.loads(track.read_text(encoding="utf-8"))
if not isinstance(rows, list) or not rows:
    raise SystemExit("Expected an array of subtitle rows")
end = 0
for i, row in enumerate(rows, 1):
    if (not isinstance(row, list) or len(row) != 4
            or any(type(t) is not int for t in row[:2])
            or not (end <= row[0] < row[1])
            or any(not isinstance(s, str) for s in row[2:])):
        raise SystemExit(f"Check timing and text in row {i}")
    end = row[1]
chapters = [[r[0], r[2][:16] or r[3][:30]] for r in rows[::30]]
html = (root / "template.html").read_text(encoding="utf-8")
for tag, value in [("__CHAPTERS__", chapters), ("__CUES__", rows)]:
    serialized = json.dumps(value, ensure_ascii=False).replace("<", r"\u003c")
    html = html.replace(tag, serialized, 1)
(root / "player.html").write_text(html, encoding="utf-8")
print("Created player.html")
