# Aufruf aus der Wurzel des Quellbaums: python3 Pruefung/gegen90.py
import subprocess,shutil,atexit,sys,os
P='Module/Zustand.lua'; B='/tmp/sana-gegen90-Zustand.abdruck'
shutil.copy(P,B); atexit.register(lambda: shutil.copy(B,P))
src=open(P,encoding='utf8').read()
M=[
("null",None,None,False),
("Pending als 1","if stand == E.Pending then","if stand == 1 then",True),
("Accepted als 2","if stand == E.Accepted then","if stand == 2 then",True),
("Declined als 3","if stand == E.Declined then","if stand == 3 then",True),
("Belebung nie","if W.Bool(W.Ruf(UnitHasIncomingResurrection, charakter), false) then","if false then",True),
("Belebung schlaegt Offline","    if wort == AUS then return wort, true end\n","",True),
("Belebung auch lebend","    wort = Rufwort(charakter)\n","    if W.Bool(W.Ruf(UnitHasIncomingResurrection, charakter), false) then return BELEBUNG, true end\n    wort = Rufwort(charakter)\n",True),
("AFK roh","if W.Bool(W.Ruf(UnitIsAFK, charakter), false) then return AFK, false end","if UnitIsAFK and UnitIsAFK(charakter) then return AFK, false end",True),
("AFK vor Gruppe","    if W.Bool(W.Ruf(UnitInOtherParty, charakter), false) then\n","    if W.Bool(W.Ruf(UnitIsAFK, charakter), false) then return AFK, false end\n    if W.Bool(W.Ruf(UnitInOtherParty, charakter), false) then\n",True),
("Flaeche zeigt leicht","schwer and 1 or 0",'(wort ~= "") and 1 or 0',True),
("Flaeche nie","schwer and 1 or 0","0",True),
("ohne RESURRECT",'                      "INCOMING_RESURRECT_CHANGED",\n',"",True),
("ohne SUMMON",'                      "INCOMING_SUMMON_CHANGED",\n',"",True),
("ohne OTHER_PARTY",'"UNIT_OTHER_PARTY_CHANGED", "PLAYER_FLAGS_CHANGED",','"PLAYER_FLAGS_CHANGED",',True),
("ohne FLAGS_CHANGED",'"UNIT_OTHER_PARTY_CHANGED", "PLAYER_FLAGS_CHANGED",','"UNIT_OTHER_PARTY_CHANGED",',True),
("Trinkt nie","    if Trinkt(charakter) then return TRINKT, false end\n","",True),
("Trinkt vor AFK","    if W.Bool(W.Ruf(UnitIsAFK, charakter), false) then return AFK, false end\n","    if Trinkt(charakter) then return TRINKT, false end\n    if W.Bool(W.Ruf(UnitIsAFK, charakter), false) then return AFK, false end\n",True),
("Trinkt ohne Lesbar",'if W.Lesbar(aura) and type(aura) == "table" then return true end','if type(aura) == "table" then return true end',True),
("nur der erste Name","    for i = 1, #namen do\n","    for i = 1, 1 do\n",True),
("ohne HELPFUL",'namen[i],\n            "HELPFUL")','namen[i],\n            nil)',True),
("fester Name",'        if name then liste[#liste + 1] = name end\n','        if name then liste[#liste + 1] = name end\n        if #liste == 0 then liste[1] = "Trinken" end\n',True),
("Name nicht gemerkt, nie nachgeholt",'        if name == nil and type(C) == "table" then\n','        if name == nil and type(C) == "table" and not M._einmal then\n            M._einmal = true\n',True),
("ohne UNIT_AURA",'                      "UNIT_AURA"},','                      },',True),
("ohne Enum-Wache",'if type(C) ~= "table" or type(E) ~= "table" then return "" end','if type(C) ~= "table" then return "" end\n    E = E or {Pending = 7, Accepted = 8, Declined = 9}',True),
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
