# Aufruf aus der Wurzel des Quellbaums: python3 Pruefung/gegen93.py
"""Gegenproben zu 0.76.1: das Artzeichen nur am Platz "Entfernbar",
die Flut unter dem Aurenknopf."""
import subprocess, shutil, atexit, sys, os
P = "Module/Auren.lua"; B = "/tmp/sana-gegen93-Auren.abdruck"
shutil.copy(P, B); atexit.register(lambda: shutil.copy(B, P))
src = open(P, encoding="utf8").read()
M = [
("null", None, None, False),
("Zeichen auf jedem Knopf", 'if eintrag.quelle ~= "aurenEntfernbar" then\n        optionen.style = E.Border\n    elseif', 'if false then\n        optionen.style = E.Border\n    elseif', True),
("Zeichen nur auf den Gruppen", 'if eintrag.quelle ~= "aurenEntfernbar" then\n        optionen.style = E.Border', 'if eintrag.quelle == "aurenEntfernbar" then\n        optionen.style = E.Border', True),
("Zeichen nirgends", 'if eintrag.quelle ~= "aurenEntfernbar" then\n        optionen.style = E.Border', 'if true then\n        optionen.style = E.Border', True),
("Flut ueber dem Knopf", "W.Gelingt(flutTraeger.SetFrameLevel, flutTraeger, akEbene - 1)", "W.Gelingt(flutTraeger.SetFrameLevel, flutTraeger, akEbene + 1)", True),
("Flut ohne Ebene", "        W.Gelingt(flutTraeger.SetFrameLevel, flutTraeger, akEbene - 1)\n", "", True),
("Symbol bleibt hinter dem Zeichen", "        W.Gelingt(symbol.SetAlpha, symbol, 0)\n", "", True),
("Symbol ueberall weg", "    if (E.CustomAsset ~= nil and optionen.style == E.CustomAsset)\n        or (E.PreserveAsset ~= nil and optionen.style == E.PreserveAsset)\n    then", "    if true then", True),
("Symbol nur bei PreserveAsset weg", "    if (E.CustomAsset ~= nil and optionen.style == E.CustomAsset)\n        or (E.PreserveAsset", "    if false\n        or (E.PreserveAsset", True),
("Ebene roh gelesen", "local akEbene = W.Zahl(W.Ruf(ak.GetFrameLevel, ak))", "local akEbene = W.Ruf(ak.GetFrameLevel, ak)", True),
]
env = dict(os.environ, SANA=os.getcwd()); schlecht = 0
for name, a, b, soll in M:
    s = src
    if a is not None:
        if s.count(a) != 1: print("MUSTER", name, s.count(a)); schlecht += 1; continue
        s = s.replace(a, b)
    open(P, "w", encoding="utf8", newline="\n").write(s)
    rot = []
    for lauf in ("voll", "dispel", "dispelprobe"):
        r = subprocess.run("cd Pruefung && lua5.1 %s_dry.lua 2>&1" % lauf, shell=True, capture_output=True, text=True, env=env)
        if "FEHLER" in r.stdout or r.returncode != 0:
            rot += [l for l in r.stdout.splitlines() if "FEHLER" in l or "lua5.1:" in l][:1] or ["Abbruch"]
    open(P, "w", encoding="utf8", newline="\n").write(src)
    if name == "null" and rot:
        print("Probefahrt auf dem unberuehrten Baum ist ROT -- nichts gemessen:", rot); sys.exit(2)
    gut = (len(rot) > 0) == soll
    if not gut: schlecht += 1
    print(("ok   " if gut else "STUMM/FALSCH "), name, "->", rot[:1])
print("schlecht:", schlecht)
