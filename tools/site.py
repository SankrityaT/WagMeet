#!/usr/bin/env python3
"""Makes the two pages Apple asks for, support and privacy, and a front page, ready to put on any website.

usage: tools/site.py

Reads   AppStore/site, AppStore/PRIVACY-POLICY.md, and your details in Config/Site.txt (start from Site.example.txt)
Writes  site/. Anything still missing shows up in yellow, and the last lines say what it is.
"""
import html, re, shutil, sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SOURCE, OUT = ROOT / "AppStore" / "site", ROOT / "site"


def details():
    path, found = ROOT / "Config" / "Site.txt", {}
    for line in path.read_text().splitlines() if path.exists() else []:
        if "=" in line and not line.lstrip().startswith("#"):
            key, value = line.split("=", 1)
            found[key.strip()] = value.strip()
    return found


def words(text):
    text = html.escape(text, quote=False)
    text = re.sub(r"\*\*(.+?)\*\*", r"<strong>\1</strong>", text)
    return re.sub(r"(?<![\w@.])([\w.+-]+@[\w-]+\.[\w.]+\w)", r'<a href="mailto:\1">\1</a>', text)


def page(markdown):
    """Headings, paragraphs and lists. That is all these pages use."""
    out = []
    for block in re.split(r"\n\s*\n", markdown.strip()):
        if match := re.match(r"(#{1,2}) (.+)", block): out.append(f"<h{len(match[1])}>{words(match[2])}</h{len(match[1])}>")
        elif block.startswith("- "): out.append("<ul>\n" + "\n".join(f"<li>{words(' '.join(item.split()))}</li>" for item in re.split(r"\n- ", block[2:])) + "\n</ul>")
        elif block.startswith("<"): out.append(block)
        else: out.append(f"<p>{words(' '.join(block.split()))}</p>")
    return "\n".join(out)


def main():
    mine = details()
    email, store = mine.get("email"), mine.get("store")
    fill = {"[YOUR NAME OR COMPANY]": mine.get("name"), "[EMAIL]": email, "[SUPABASE, REGION]": mine.get("host"), "[HOW LONG]": mine.get("logs"), "[DATE]": mine.get("date")}
    policy = (ROOT / "AppStore" / "PRIVACY-POLICY.md").read_text().replace("# Privacy policy (draft)", "# Privacy policy")
    policy = re.sub(r"\*\*A draft, not legal advice.*?\*\*\n+", "", policy, flags=re.S).replace("_Last updated: [DATE]_", "Last updated: [DATE].")
    policy = policy.replace(", [ADDRESS]", f", {mine['address']}" if mine.get("address") else "")
    support = (SOURCE / "support.md").read_text().replace("[MAIL]", f'<p><a class="go" href="mailto:{html.escape(email)}?subject=Help%20with%20WagMeet">Write an email</a></p>' if email else "")
    home = (SOURCE / "home.md").read_text().replace("[STORE]", f'<p><a class="go" href="{html.escape(store)}">Get it on the App Store</a></p>' if store else "Coming to iPhone and iPad.")
    pages = [("", home, "park", "WagMeet: Dog Walk Diary", "Stay out ten minutes and your dog brings something home."),
             ("support", support, "peek", "WagMeet support", "Help with WagMeet, and how to reach us."),
             ("privacy", policy, "hiding", "WagMeet privacy policy", "What WagMeet keeps on your phone, and the little that leaves it.")]
    shutil.rmtree(OUT, ignore_errors=True)
    OUT.mkdir()
    for name in ["style.css", "icon.png", "park.webp", "peek.webp", "hiding.webp"]: shutil.copy(SOURCE / name, OUT / name)
    shutil.copytree(SOURCE / "fonts", OUT / "fonts")
    template, missing = (SOURCE / "page.html").read_text(), []
    for folder, text, picture, title, about in pages:
        body = page(text)
        for blank, value in fill.items():
            if blank in body and not value: missing.append(blank)
            body = body.replace(blank, html.escape(value) if value else f"<mark>{blank}</mark>")
        # An address that arrived just now becomes something to tap.
        if email: body = re.sub(rf"(?<![:\w>]){re.escape(html.escape(email))}(?![\w<?])", f'<a href="mailto:{html.escape(email)}">{html.escape(email)}</a>', body)
        made = {"title": title, "about": about, "picture": picture, "body": body, "up": "../" if folder else "", "maker": f"Made by {html.escape(mine['name'])}." if mine.get("name") else "WagMeet",
                "on-support": ' aria-current="page"' if folder == "support" else "", "on-privacy": ' aria-current="page"' if folder == "privacy" else ""}
        done = re.sub(r"\{\{([\w-]+)\}\}", lambda m: made[m[1]], template)
        (OUT / folder).mkdir(exist_ok=True)
        (OUT / folder / "index.html").write_text(done)
        print("Made", (OUT / folder / "index.html").relative_to(ROOT))
    if missing:
        print("Not ready to publish. Fill in Config/Site.txt for:", ", ".join(dict.fromkeys(missing)))
        return 1
    print("Ready. Put the site folder on your website, and use its /privacy and /support addresses in App Store Connect.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
