"""Builds the single-file app from src/. Run: python3 build.py (no packages needed)."""
import base64, re
from pathlib import Path

ROOT = Path(__file__).parent
SRC, A = ROOT / "src", ROOT / "src" / "assets"


def data(name, mime):
    return f"data:{mime};base64," + base64.b64encode((A / name).read_bytes()).decode()


def library(name):
    text = (A / name).read_text(encoding="utf-8").replace("</script", "<\\/script")
    return re.sub(r"//# sourceMappingURL=.*", "", text)


script = (SRC / "app.js").read_text(encoding="utf-8").replace(
    "/*EXTRA*/", (SRC / "extra.js").read_text(encoding="utf-8")
)
for weight in "47":  # fonts used in the PDF receipts
    script = script.replace(f"@@PDF{weight}@@", base64.b64encode((A / f"pdf{weight}00.ttf").read_bytes()).decode())

parts = {
    "VERSION": (ROOT / "VERSION").read_text().strip(),
    "FEETY": data("icon.png", "image/png"),
    "LOGO": data("logo.png", "image/png"),
    "FONT": data("open-sans.woff2", "font/woff2"),
    "SCRIPT": script,
    "JSPDF": library("jspdf.umd.min.js"),
    "EXCELJS": library("exceljs.min.js"),
}
page = (SRC / "shell.html").read_text(encoding="utf-8")
for key, value in parts.items():
    page = page.replace(f"@@{key}@@", value)
out = ROOT / "Walking Project Donation Reports.html"
out.write_text(page, encoding="utf-8")
print(f"Wrote {out.name}, version {parts['VERSION']}")
