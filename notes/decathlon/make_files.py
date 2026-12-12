from gen import *
CONS=[("100m","T s"),("Long Jump","D cm"),("Shot Put","D m"),("High Jump","D cm"),("400m","T s"),("110m Hurdles","T s"),("Discus","D m"),("Pole Vault","D cm"),("Javelin","D m"),("1500m","T s")]
def num(x): return ("%g"%x)
block="#! World Athletics decathlon constants.  Track: points = INT(A*(B-T)^C), T in seconds.  Field: points = INT(A*(D-B)^C), D in cm (jumps) or m (throws).\n#! Event          A          B       C     unit\n"
for (n,k,A,B,C),(nm,u) in zip(EV,CONS): block+="#! %-13s %-10s %-7s %-5s %s\n"%(nm,num(A),num(B),num(C),u)
hdr='''# EZScoring template: plain text, edit freely.  Read it with TEMplate <name>.%s
# decathlon: enter each event's POINTS (not the raw mark); points = INT(A*(B-T)^C) for times in seconds, INT(A*(D-B)^C) for jumps in cm and throws in m
#! Decathlon %s: 10 events (Day 1: 100m, Long Jump, Shot Put, High Jump, 400m; Day 2: 110m Hurdles, Discus, Pole Vault, Javelin, 1500m) and 2 divisions.
%s#! Scores are World Athletics points per event, computed before entry; highest total wins.
'''
setup='''e 1 "100m"
e 2 "Long Jump"
e 3 "Shot Put"
e 4 "High Jump"
e 5 "400m"
e 6 "110m Hurdles"
e 7 "Discus"
e 8 "Pole Vault"
e 9 "Javelin"
e 10 "1500m"
d 1.0 "Decathlon Men" 	100 0
d 2.0 "Decathlon Under 20" 	100 100
%smeet "%s"
host "%s"
method 0 3
seed 10
highscore 1300
break on
'''
t=hdr%("","template","#! Start a new meet from it with TEMplate decathlon.\n#! It has no competitors; add yours with the c command, and change the teams and meet name.\n")+block+setup%('t 1 "Team 1" ""\n',"Decathlon","")
open('decathlon_template.ez2','w').write(t)
teams=["","Hale AC","Volkov TC","Aoki Club","Ferreira TC","Novak SC"]
st=''.join('t %d "%s" ""\n'%(i,teams[i]) for i in range(1,6))
x=hdr%("  EXAMPLE: the same setup and competitors with scores added.","example","#! Load it with EXAmples decathlon -install then type d 1 -all for the standings by event and all around.\n#! Six fictional athletes. Scores are points; the raw marks are in the comment above each athlete.\n")+block+setup%(st,"Regional Decathlon","Mission Viejo, CA")
x+="# custom#   div team \"competitor\"  number  scores\n"
for k,(n,tm,m) in enumerate(ATH):
    p=[pts(i,v) for i,v in enumerate(m)]
    mk="  ".join("%s %s"%(EV[i][0],("%d:%04.1f"%(int(v//60),v%60)) if i==9 else v) for i,v in enumerate(m))
    x+="# %s: %s\n"%(n,mk)
    x+='c %d   1.0   %d  "%s"  %03d  %s\n'%(800001+k,tm,n,k+1," ".join(map(str,p)))
open('decathlon_example.ez2','w').write(x)
