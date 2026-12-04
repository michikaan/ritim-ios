#!/usr/bin/env python3
"""Ritim Lite: Ekran Süresi uzantıları ve Family Controls yetkisi olmadan derlenen sürüm.

Apple'ın Family Controls dağıtım onayı gelene kadar TestFlight'a bu sürüm yüklenir.
Yalnızca derleme makinesindeki kopyayı değiştirir; depodaki projeye dokunmaz
(Codemagic her derlemede temiz kopya kullanır).
Kullanım: python3 scripts/make_lite.py [Ritim.xcodeproj/project.pbxproj]
"""
import re
import sys

PATH = sys.argv[1] if len(sys.argv) > 1 else "Ritim.xcodeproj/project.pbxproj"
APP_TARGET = "72C2F468837117A7219912F0"
APP_CONFIGS = ["DCB45D6B78797EE92E3B9927", "4A3FFFFB3E966745171C5CB7"]
EMBED_PHASES = ["5F693D32C4295E1D2042679B", "7D3A51C2E94B0F68A1C2D4E7"]

s = open(PATH, encoding="utf-8").read()


def block(obj_id):
    m = re.search(r'\t\t"%s" = \{\n.*?\n\t\t\};' % obj_id, s, re.S)
    if not m:
        raise SystemExit(f"Nesne bulunamadı: {obj_id}")
    return m


def edit(obj_id, fn):
    global s
    m = block(obj_id)
    s = s[:m.start()] + fn(m.group(0)) + s[m.end():]


def app_target(b):
    b = re.sub(r'"dependencies" = \([^)]*\);', '"dependencies" = ();', b)
    for phase in EMBED_PHASES:
        b = b.replace(f', "{phase}"', "")
    return b


def app_config(b):
    b = re.sub(r'\n\t+"CODE_SIGN_ENTITLEMENTS" = "[^"]*";', "", b)
    return b.replace('"buildSettings" = {',
                     '"buildSettings" = {\n\t\t\t\t"SWIFT_ACTIVE_COMPILATION_CONDITIONS" = "RITIM_LITE";', 1)


edit(APP_TARGET, app_target)
for cid in APP_CONFIGS:
    edit(cid, app_config)

check = block(APP_TARGET).group(0)
assert '"dependencies" = ();' in check and not any(p in check for p in EMBED_PHASES)
for cid in APP_CONFIGS:
    cb = block(cid).group(0)
    assert "CODE_SIGN_ENTITLEMENTS" not in cb and "RITIM_LITE" in cb
open(PATH, "w", encoding="utf-8").write(s)
print("Ritim Lite projesi hazır: uzantılar ve Family Controls yetkisi çıkarıldı.")
