"""Generate offline Tokyo accent metadata with fugashi 1.5.2 and unidic-lite 1.0.8."""
import json
from pathlib import Path

import fugashi
import unidic_lite

data = Path(__file__).resolve().parents[1] / "data"
tagger = fugashi.Tagger()
accents = {}
for source in sorted(data.glob("vocab_n*.json")):
    for entry in json.loads(source.read_text(encoding="utf8")):
        tokens = tagger(entry["surface"])
        if len(tokens) != 1:
            continue
        features = tokens[0].feature
        reading = "".join(chr(ord(c) + 96) if "ぁ" <= c <= "ゖ" else c for c in entry["reading"])
        if features.kana != reading or not features.aType:
            continue
        first = features.aType.split(",")[0]
        if first.isdigit():
            accents[entry["id"]] = int(first)

result = {
    "source": "UniDic 2.1.2 via unidic-lite 1.0.8, first accent for matching single-token readings",
    "license": (Path(unidic_lite.DICDIR) / "BSD").read_text(encoding="utf8"),
    "nuclei": accents,
}
(data / "lesson_pitch.json").write_text(json.dumps(result, ensure_ascii=False, indent=2) + "\n", encoding="utf8")
print(len(accents), "matched readings")
