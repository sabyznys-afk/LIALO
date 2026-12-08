"""Builds assets/_generated/gallery.html from manifest.jsonl (open it in a browser)."""
import html, json
from pathlib import Path
ROOT = Path(__file__).resolve().parents[2]
G = ROOT / "assets" / "_generated"
rows = [json.loads(l) for l in (G / "manifest.jsonl").read_text(encoding="utf-8").splitlines() if l.strip()]
cards = []
for r in rows:
    rel = Path(r["file"]).relative_to("assets/_generated").as_posix()
    v = r["validation"]
    cards.append(f'<figure><div class="chk"><img src="{rel}"></div><figcaption><b>{html.escape(rel)}</b><br>'
                 f'{r["kind"]} · {v["width"]}×{v["height"]} {v["mode"]} · valid={v["ok"]} · {r["review"]}<br>'
                 f'{html.escape(r.get("model") or r["steps"][0]["endpoint"])} · ${r.get("cost_usd", r.get("est_usd", 0)):.2f}<br><i>{html.escape(r["user_prompt"] or "")}</i></figcaption></figure>')
(G / "gallery.html").write_text("""<!doctype html><meta charset=utf-8><title>LIALO generated art</title><style>
body{background:#17110C;color:#E3D1B0;font:14px Georgia,serif;margin:24px}figure{display:inline-block;vertical-align:top;width:420px;margin:12px}
.chk{background:repeating-conic-gradient(#6d6255 0 25%,#8a7d6c 0 50%) 0 0/20px 20px}img{width:100%;display:block}</style>
<h1>LIALO generated art (unreviewed staging)</h1>""" + "".join(cards), encoding="utf-8")
print("wrote", G / "gallery.html", len(cards), "items")
