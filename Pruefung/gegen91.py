# Aufruf aus der Wurzel des Quellbaums: python3 Pruefung/gegen91.py
import subprocess,shutil,atexit,sys,os
P='Module/Zustand.lua'; B='/tmp/sana-gegen91-Zustand.abdruck'
shutil.copy(P,B); atexit.register(lambda: shutil.copy(B,P))
src=open(P,encoding='utf8').read()
M=[
("null",None,None,False),
("Zeilen","local ERHOLT_ZEILEN, ERHOLT_SPALTEN, ERHOLT_BILDER = 7, 6, 42","local ERHOLT_ZEILEN, ERHOLT_SPALTEN, ERHOLT_BILDER = 6, 6, 42",True),
("Spalten","local ERHOLT_ZEILEN, ERHOLT_SPALTEN, ERHOLT_BILDER = 7, 6, 42","local ERHOLT_ZEILEN, ERHOLT_SPALTEN, ERHOLT_BILDER = 7, 7, 42",True),
("Bilder","local ERHOLT_ZEILEN, ERHOLT_SPALTEN, ERHOLT_BILDER = 7, 6, 42","local ERHOLT_ZEILEN, ERHOLT_SPALTEN, ERHOLT_BILDER = 7, 6, 36",True),
("Dauer","local ERHOLT_DAUER = 1.5","local ERHOLT_DAUER = 1",True),
("Schleife",'W.Gelingt(g.SetLooping, g, "REPEAT")\n    teil.sanaErholtAnim','W.Gelingt(g.SetLooping, g, "NONE")\n    teil.sanaErholtAnim',True),
("ohne Bildbreite","    W.Gelingt(f.SetFlipBookFrameWidth, f, 0)\n","",True),
("ohne Bildhoehe","    W.Gelingt(f.SetFlipBookFrameHeight, f, 0)\n","",True),
("ohne Atlas","    W.Gelingt(bild.SetAtlas, bild, ERHOLT_ATLAS)\n","",True),
("falscher Atlas",'local ERHOLT_ATLAS = "UI-HUD-UnitFrame-Player-Rest-Flipbook"','local ERHOLT_ATLAS = "UI-HUD-UnitFrame-Player-CombatIcon"',True),
("ohne Anker","    W.Gelingt(bild.SetAllPoints, bild, region)\n","",True),
("immer neu starten","        if not W.Bool(W.Ruf(g.IsPlaying, g), false) then W.Gelingt(g.Play, g) end","        W.Gelingt(g.Play, g)",True),
("nie starten","        if not W.Bool(W.Ruf(g.IsPlaying, g), false) then W.Gelingt(g.Play, g) end","",True),
("aus ohne Hide","        if bild then W.Gelingt(bild.Hide, bild) end\n","",True),
("aus ohne Stop","        if g then W.Gelingt(g.Stop, g) end\n        if bild","        if bild",True),
("Loesen ohne Schlaf","    Schlaf(teil, false)\n    Loesen(teil)","    Loesen(teil)",True),
("Loesen ohne Alpha","    Schlaf(teil, false)\n    Loesen(teil)","    Schlaf(teil, false)",True),
("jeder Knopf",'    if not W.Bool(W.Ruf(UnitIsUnit, charakter, "player"), false) then\n        return false\n    end\n',"",True),
("UnitIsUnit roh",'if not W.Bool(W.Ruf(UnitIsUnit, charakter, "player"), false) then','if not UnitIsUnit(charakter, "player") then',True),
("immer erholt","    return W.Bool(W.Ruf(IsResting), false)","    return true",True),
("Region sichtbar neben Zzz","            W.Gelingt(teil.region.SetAlpha, teil.region, 0)\n            return","            W.Gelingt(teil.region.SetAlpha, teil.region, 1)\n            return",True),
("eigener Pfad uebergangen",'        if type(pfad) ~= "string" or pfad == "" then\n            -- "erholtBewegt"','        if true then\n            -- "erholtBewegt"',True),
("Kasten bekommt Zzz",'    if teil.art == "symbol" then\n        -- Ein eigener Pfad des Nutzers geht vor','    if teil.art ~= "text" then\n        -- Ein eigener Pfad des Nutzers geht vor',True),
("Fehlbau nicht gemerkt","            teil.sanaErholtKein = true\n","",True),
("Vorschau leer","    local erholt = true\n","    local erholt = false\n",True),
("ohne Ereignis",'    ["erholt"]     = {"PLAYER_UPDATE_RESTING"},','    ["erholt"]     = {},',True),
("Standbild-Feld","local ERHOLT_STANDBILD = 21","local ERHOLT_STANDBILD = 1",True),
("Standbild ignoriert","Schlaf(teil, erholt, eintrag.erholtBewegt ~= false)","Schlaf(teil, erholt, true)",True),
("immer Standbild","Schlaf(teil, erholt, eintrag.erholtBewegt ~= false)","Schlaf(teil, erholt, false)",True),
("fehlendes Feld heisst stehend","Schlaf(teil, erholt, eintrag.erholtBewegt ~= false)","Schlaf(teil, erholt, eintrag.erholtBewegt == true)",True),
("Standbild ohne Anhalten","    if g then W.Gelingt(g.Stop, g) end\n    if not W.Gelingt(bild.SetSpriteSheetCell","    if not W.Gelingt(bild.SetSpriteSheetCell",True),
("Standbild ohne Feld",'    if not W.Gelingt(bild.SetSpriteSheetCell, bild, ERHOLT_STANDBILD,\n        ERHOLT_ZEILEN, ERHOLT_SPALTEN)\n    then','    if false then',True),
("Bogen statt nichts",'        W.Gelingt(bild.Hide, bild)\n        return false\n    end\n    W.Gelingt(bild.Show, bild)\n    return true','        return false\n    end\n    W.Gelingt(bild.Show, bild)\n    return true',True),
("ohne Animation kein Bild",'    if bewegt and g then','    if bewegt and not g then return false end\n    if bewegt and g then',True),
("eigenes Loesen nicht angemeldet",'loesen = (name == "erholt") and ErholtLoesen or Loesen,','loesen = Loesen,',True),
]
bad=0
for name,a,b,soll in M:
    s=src
    if a is not None:
        if s.count(a)!=1: print("MUSTER",name,s.count(a)); bad+=1; continue
        s=s.replace(a,b)
    open(P,'w',encoding='utf8',newline='\n').write(s)
    r=subprocess.run("cd Pruefung && lua5.1 zustand_dry.lua 2>&1",shell=True,capture_output=True,text=True,env=dict(os.environ,SANA=os.getcwd()))
    rot=('FEHLER' in r.stdout) or r.returncode!=0
    first=[l for l in r.stdout.splitlines() if 'FEHLER' in l or 'lua5.1:' in l][:1]
    ok = rot==soll
    if not ok: bad+=1
    if name=="null" and rot:
        print("Probefahrt auf dem unberuehrten Baum ist ROT -- nichts gemessen:",first); sys.exit(2)
    print(("ok   " if ok else "STUMM/FALSCH "),name,"->",first)
    open(P,'w',encoding='utf8',newline='\n').write(src)
print("schlecht:",bad)
