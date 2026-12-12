import math
# World Athletics decathlon constants: (A, B, C). Track: T seconds. Jumps: cm. Throws: meters.
EV=[("100m","T",25.4347,18,1.81),("Long Jump","J",0.14354,220,1.4),("Shot Put","D",51.39,1.5,1.05),
    ("High Jump","J",0.8465,75,1.42),("400m","T",1.53775,82,1.81),("110m Hurdles","T",5.74352,28.5,1.92),
    ("Discus","D",12.91,4.0,1.1),("Pole Vault","J",0.2797,100,1.35),("Javelin","D",10.14,7.0,1.08),
    ("1500m","T",0.03768,480,1.85)]
def pts(i,m):
    n,k,A,B,C=EV[i]; m=m*100 if k=="J" else m; x=(B-m) if k=="T" else (m-B)
    return int(A*x**C) if x>0 else 0
def sec(s): a,b=s.split(":"); return int(a)*60+float(b)
ATH=[("Marcus Hale",1,[10.62,7.48,15.2,2.05,47.9,14.1,46.8,5.00,66.2,sec("4:32.0")]),
("Dmitri Volkov",2,[10.88,7.21,16.1,1.99,48.8,14.6,49.9,4.80,62.5,sec("4:41.5")]),
("Kenji Aoki",3,[10.71,7.35,14.4,2.02,48.2,14.4,43.1,4.90,58.0,sec("4:38.2")]),
("Luis Ferreira",4,[11.02,7.02,14.8,1.96,50.1,15.1,44.6,4.60,60.4,sec("4:49.9")]),
("Owen Barrett",1,[10.95,7.10,13.9,1.93,49.6,15.0,41.2,4.50,55.8,sec("4:45.0")]),
("Tomas Novak",5,[11.10,6.95,15.0,1.99,50.8,15.4,45.9,4.40,57.3,sec("4:52.3")])]
if __name__=="__main__":
    for n,t,m in ATH:
        p=[pts(i,x) for i,x in enumerate(m)]; print(n,p,sum(p))
