#!/usr/bin/env python3
"""Import the uploaded SideInstaller source archive and create the BookInstaller fork."""
from pathlib import Path
import shutil
import zipfile

ROOT = Path(__file__).resolve().parents[2]
archives = sorted(ROOT.glob("SideInstaller-*.zip"))
if not archives:
    raise SystemExit("Source archive SideInstaller-*.zip was not found.")
archive = archives[0]
stage = ROOT / ".bookinstaller-import"
if stage.exists():
    shutil.rmtree(stage)
stage.mkdir()

with zipfile.ZipFile(archive) as zf:
    zf.extractall(stage)

# GitHub source archives usually have one enclosing directory. Find the folder
# that contains the actual Xcode project and source tree.
candidates = [p for p in stage.rglob("project.yml") if (p.parent / "ios-app").is_dir()]
if not candidates:
    candidates = [p for p in stage.rglob("ios-app") if p.is_dir()]
if not candidates:
    raise SystemExit("Could not locate the iOS source tree inside the uploaded ZIP.")
source_root = candidates[0].parent

# Copy the complete source tree without overwriting this bootstrap workflow.
for item in source_root.iterdir():
    target = ROOT / item.name
    if item.name in {".git", ".github"} and target.exists():
        if item.name == ".github" and item.is_dir():
            for child in item.iterdir():
                if child.name == "workflows" and child.is_dir():
                    dest = target / "workflows"
                    dest.mkdir(parents=True, exist_ok=True)
                    for wf in child.iterdir():
                        if wf.name != "bookinstaller-bootstrap.yml":
                            out = dest / wf.name
                            if out.exists():
                                if out.is_dir(): shutil.rmtree(out)
                                else: out.unlink()
                            shutil.copytree(wf, out) if wf.is_dir() else shutil.copy2(wf, out)
                else:
                    out = target / child.name
                    if out.exists():
                        if out.is_dir(): shutil.rmtree(out)
                        else: out.unlink()
                    shutil.copytree(child, out) if child.is_dir() else shutil.copy2(child, out)
        continue
    if target.exists():
        if target.is_dir(): shutil.rmtree(target)
        else: target.unlink()
    shutil.copytree(item, target) if item.is_dir() else shutil.copy2(item, target)

shutil.rmtree(stage)
archive.unlink()

# Rebrand text identifiers and presentation while leaving the original license
# intact: its attribution clause is a condition of the source-code grant.
text_suffixes = {
    ".swift", ".rs", ".toml", ".yml", ".yaml", ".md", ".html", ".json",
    ".plist", ".sh", ".txt", ".xcconfig", ".pbxproj", ".strings",
    ".mobileconfig", ".xml", ".entitlements", ".h", ".c", ".m", ".mm",
    ".hpp", ".lock", ".gitignore"
}
for path in ROOT.rglob("*"):
    if not path.is_file() or ".git" in path.parts or ".bookinstaller-import" in path.parts:
        continue
    if path.name == "LICENSE.md" or path.suffix.lower() not in text_suffixes:
        continue
    try:
        original = path.read_text(encoding="utf-8")
    except (UnicodeDecodeError, OSError):
        continue
    updated = original.replace("SideInstaller", "BookInstaller")
    updated = updated.replace("sideinstaller", "bookinstaller")
    updated = updated.replace("FrizzleM", "avongg")
    updated = updated.replace("frizzlem", "avongg")
    updated = updated.replace("Frizzle", "avongg")
    updated = updated.replace("frizzle", "avongg")
    # Keep any website pointers truthful; the project has no custom domain yet.
    updated = updated.replace("https://bookinstaller.net", "https://github.com/snowDNS/BookI-installer-")
    if path.name == "README.md":
        notice = ("\n> This project is a non-commercial source-code derivative of "
                  "[SideInstaller by FrizzleM](https://github.com/FrizzleM/SideInstaller). "
                  "Original license and required attribution are preserved in LICENSE.md.\n")
        if "SideInstaller by FrizzleM" not in updated:
            updated = notice + "\n" + updated
    if path.name == "Theme.swift":
        # A monochrome light interface: white canvas, black ink, quiet greys.
        replacements = {
            "static let page = Color(red: 5 / 255, green: 11 / 255, blue: 24 / 255)":
                "static let page = Color.white",
            "static let card = Color(red: 13 / 255, green: 21 / 255, blue: 36 / 255)":
                "static let card = Color(red: 0.97, green: 0.97, blue: 0.97)",
            "static let raised = Color(red: 20 / 255, green: 30 / 255, blue: 49 / 255)":
                "static let raised = Color.white",
            "static let ice = Color(red: 185 / 255, green: 211 / 255, blue: 249 / 255)":
                "static let ice = Color.black",
            "static let muted = Color(red: 127 / 255, green: 141 / 255, blue: 165 / 255)":
                "static let muted = Color(red: 0.43, green: 0.43, blue: 0.43)",
            "static let navy = Color(red: 9 / 255, green: 50 / 255, blue: 143 / 255)":
                "static let navy = Color.black",
            "static let blue = Color(red: 38 / 255, green: 105 / 255, blue: 237 / 255)":
                "static let blue = Color.black",
            "static let accent = Color(red: 96 / 255, green: 167 / 255, blue: 253 / 255)":
                "static let accent = Color.black",
        }
        for old, new in replacements.items():
            updated = updated.replace(old, new)
        updated = updated.replace("Theme.navy.opacity(0.4), Theme.navy.opacity(0)",
                                  "Theme.navy.opacity(0.06), Theme.navy.opacity(0)")
        updated = updated.replace(".environment(\\.colorScheme, .dark)",
                                  ".environment(\\.colorScheme, .light)")
    updated = updated.replace(".preferredColorScheme(.dark)", ".preferredColorScheme(.light)")
    if updated != original:
        path.write_text(updated, encoding="utf-8")

# Rename source paths that are branding-only; internal implementation symbols
# have already been renamed in their contents.
for path in sorted(ROOT.rglob("*"), key=lambda p: len(p.parts), reverse=True):
    if ".git" in path.parts or path == ROOT:
        continue
    name = path.name.replace("SideInstaller", "BookInstaller")
    name = name.replace("sideinstaller", "bookinstaller")
    name = name.replace("FrizzleM", "avongg").replace("frizzlem", "avongg")
    name = name.replace("Frizzle", "avongg").replace("frizzle", "avongg")
    if name != path.name:
        path.rename(path.with_name(name))

# The original license requires explicit attribution; do not strip or rewrite it.
readme = ROOT / "README.md"
if readme.exists():
    content = readme.read_text(encoding="utf-8")
    if "SideInstaller by FrizzleM" not in content:
        content = "> Derived from SideInstaller by FrizzleM. See LICENSE.md for required attribution and terms.\n\n" + content
        readme.write_text(content, encoding="utf-8")

print("BookInstaller source extracted and rebranded. Original functions were not intentionally changed.")
