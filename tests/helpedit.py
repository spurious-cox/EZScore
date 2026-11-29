import sys,json
# usage: helpedit.py topics.json   ({"TOPIC": "new body text"})
p='ezscore2.hlp'
s=open(p,encoding='latin-1').read()
for t,body in json.load(open(sys.argv[1])).items():
    h="'%s'\n"%t
    a=s.index(h)+len(h)
    b=s.index("\n'",a-1)+1
    s=s[:a]+body.rstrip('\n')+'\n'+s[b:]
open(p,'w',encoding='latin-1').write(s)
