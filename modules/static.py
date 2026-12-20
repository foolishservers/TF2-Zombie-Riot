import os
from pathlib import Path
from shutil import copytree, copy2
import lib.rjsmin
import util

# Copy shared static assets once to gh-pages/ root
os.makedirs("gh-pages", exist_ok=True)
copytree("docs/static", "gh-pages/static", dirs_exist_ok=True)
copytree("docs/premedia_icons", "gh-pages/premedia_icons", dirs_exist_ok=True)
if os.path.isfile("docs/favicon.ico"):
    copy2("docs/favicon.ico", "gh-pages/favicon.ico")

for jsfile in Path("gh-pages/static").glob("**/*.js"):
    if jsfile.name.endswith(".min.js"):
        continue
    print("Minifying", jsfile)
    js_src = jsfile.read_text(encoding="utf-8")
    jsfile.write_text(lib.rjsmin.jsmin(js_src, keep_bang_comments=False), encoding="utf-8")

def build():
    out = util.out_dir()
    os.makedirs(out, exist_ok=True)
    for entry in os.listdir("docs"):
        if entry.endswith(".html"):
            rendered = util.render_template(f"docs/{entry}")
            util.write(f"{out}/{entry}", rendered)
