#!/usr/bin/env python3
"""把 manual.json 嵌進程式:產生 Mac app 用的 Swift 檔;加 --python <檔案> 另外產生 Linux 版用的 Python 模組。
說明書內容只改 manual.json,改完重跑這個腳本。"""
import json
import os
import sys

here = os.path.dirname(os.path.abspath(__file__))
text = open(os.path.join(here, "manual.json"), encoding="utf-8").read()
sys.path.insert(0, here)
import diagrams                                    # noqa: E402

data = json.loads(text)
for section in data["sections"]:                   # 標註圖:換成完整的形狀和標籤
    section["blocks"] = [diagrams.expand(b) if b["type"] == "diagram" else b for b in section["blocks"]]
text = json.dumps(data, ensure_ascii=False, indent=1)
assert '"""#' not in text and "'''" not in text

swift = os.path.join(here, "..", "Sources", "U2Config", "ManualData.swift")
with open(swift, "w", encoding="utf-8") as f:
    f.write("// 由 manual/embed.py 從 manual/manual.json 產生,不要直接改這個檔案。\n"
            'let manualJSON = #"""\n' + text.rstrip("\n") + '\n"""#\n')
print("wrote", os.path.normpath(swift))

if "--python" in sys.argv:
    out = sys.argv[sys.argv.index("--python") + 1]
    with open(out, "w", encoding="utf-8") as f:
        f.write('"""手掣使用說明的內容。由 U2Config 的 manual/embed.py 從 manual.json 產生,不要直接改這個檔案。"""\n'
                "import json\n\nMANUAL = json.loads(r'''\n" + text.rstrip("\n") + "\n''')\n")
    print("wrote", out)
