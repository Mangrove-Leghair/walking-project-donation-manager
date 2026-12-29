"""Builds the single-file app from src/. Run: python3 build.py (no packages needed)."""
import base64, re
from pathlib import Path

ROOT = Path(__file__).parent
SRC, A = ROOT / "src", ROOT / "src" / "assets"


def data(name, mime):
    return f"data:{mime};base64," + base64.b64encode((A / name).read_bytes()).decode()


excel = (A / "exceljs.min.js").read_text(encoding="utf-8").replace("</script", "<\\/script")
parts = {
    "FEETY": data("icon.png", "image/png"),
    "LOGO": data("logo.png", "image/png"),
    "FONT": data("open-sans.woff2", "font/woff2"),
    "RUPEE": data("rupee.woff2", "font/woff2"),
    "SCRIPT": (SRC / "app.js").read_text(encoding="utf-8"),
    "EXCELJS": re.sub(r"//# sourceMappingURL=.*", "", excel),
}
page = (SRC / "shell.html").read_text(encoding="utf-8")
for key, value in parts.items():
    page = page.replace(f"@@{key}@@", value)
out = ROOT / "Walking Project Donation Reports.html"
out.write_text(page, encoding="utf-8")
print(f"Wrote {out.name}")
