#!/usr/bin/env python3
"""Turn scan.py output into a self-contained local HTML treemap (display only, no network).
usage: treemap.py [tree.json] [-o out.html] && open out.html"""
import json, os, sys
src = sys.argv[1] if len(sys.argv) > 1 and not sys.argv[1].startswith("-") else "/tmp/free-disk-space-tree.json"
out = sys.argv[sys.argv.index("-o") + 1] if "-o" in sys.argv else "/tmp/free-disk-space.html"
tpl = open(os.path.join(os.path.dirname(__file__), "..", "assets", "treemap.html")).read()
data = json.dumps(json.load(open(src))).replace("</", "<\\/")
open(out, "w").write(tpl.replace("__DATA__", data))
print(out, file=sys.stderr)
