"""Builds the app from src/. Run: python3 build.py (no packages needed).

Always writes the offline app, "Walking Project Donation Reports.html".
If config.json holds a Supabase project address and publishable key, it also
writes index.html, the online version with sign-in and a shared database.
"""
import base64, json, re, sys
from pathlib import Path

ROOT = Path(__file__).parent
SRC, A = ROOT / "src", ROOT / "src" / "assets"
CSP = "default-src 'none'; script-src 'unsafe-inline'"


def data(name, mime):
    return f"data:{mime};base64," + base64.b64encode((A / name).read_bytes()).decode()


def library(name):
    text = (A / name).read_text(encoding="utf-8").replace("</script", "<\\/script")
    return re.sub(r"//# sourceMappingURL=.*", "", text)


def source(name):
    return (SRC / name).read_text(encoding="utf-8")


def build(cloud):
    script = source("app.js").replace("/*EXTRA*/", source("extra.js") + source("crm.js") + source("lists.js") + source("cloud.js"))
    for weight in "47":  # fonts used in the PDF receipts
        script = script.replace(f"@@PDF{weight}@@", base64.b64encode((A / f"pdf{weight}00.ttf").read_bytes()).decode())
    script = script.replace("@@CLOUD@@", json.dumps(cloud).replace("<", "\\u003c"))
    if cloud:
        note = "Donor records are kept in a private Supabase database. The next line lets this page contact that database and nothing else."
        script = f"<!-- supabase-js 2.121.0, MIT licence -->\n<script>{library('supabase.js')}</script>\n" + script
    else:
        note = "This app works offline. The next line stops the page from contacting any website, so donor data cannot leave this computer through it."
    parts = {
        "NOTE": note,
        "CONNECT": f"connect-src {cloud['url']}; " if cloud else "",
        "DROPHIDE": "hidden" if cloud else "",
        "VERSION": (ROOT / "VERSION").read_text().strip(),
        "FEETY": data("icon.png", "image/png"),
        "LOGO": data("logo.png", "image/png"),
        "FONT": data("open-sans.woff2", "font/woff2"),
        "SCRIPT": script,
        "JSPDF": library("jspdf.umd.min.js"),
        "EXCELJS": library("exceljs.min.js"),
    }
    page = source("shell.html")
    for key, value in parts.items():
        page = page.replace(f"@@{key}@@", value)
    return page


def config():
    path = Path(sys.argv[1]) if len(sys.argv) > 1 else ROOT / "config.json"
    if not path.exists():
        return None
    c = json.loads(path.read_text())
    url, key = c.get("url", "").strip().rstrip("/"), c.get("key", "").strip()
    if not url and not key:
        return None
    if not re.fullmatch(r"https://[a-z0-9]+\.supabase\.co|http://localhost:\d+", url):
        sys.exit("config.json: url should look like https://abcdefgh.supabase.co")
    if key.startswith("sb_secret_") or "service_role" in key:
        sys.exit("config.json: that is a SECRET key. Never put it here. Use the publishable key.")
    if key.count(".") == 2:  # older keys: read the role inside
        body = key.split(".")[1]
        role = json.loads(base64.urlsafe_b64decode(body + "=" * (-len(body) % 4))).get("role")
        if role != "anon":
            sys.exit("config.json: that is a SECRET key. Never put it here. Use the publishable or anon key.")
    elif not key.startswith("sb_publishable_"):
        sys.exit("config.json: key should start with sb_publishable_")
    return {"url": url, "key": key}


def write(name, page):
    left = re.findall(r"@@[A-Z0-9]+@@", page)
    assert not left, left
    (ROOT / name).write_text(page, encoding="utf-8")
    print(f"Wrote {name}, version {(ROOT / 'VERSION').read_text().strip()}")


write("Walking Project Donation Reports.html", build(None))
cloud = config()
if cloud:
    write("index.html", build(cloud))
else:
    print("No Supabase project in config.json yet, so index.html (the online version) was not made.")
