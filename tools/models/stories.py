"""The neighbors' keepsakes and the Grand Botanical Garden bell."""
from math import sin,cos,tau,pi
from cottage import Relief
from market import save,oval,OAK,DARK,HONEY,CREAM,BRASS,flower,sprig
from structures import collar,O,X,Y,Z,ROPE,TEAL
from wildlife import plume

m=Relief()
collar(m,(0,.048,0),.478,.092,'5791aa',n=24)
m.profile(O,[(.08,.157,.7),(.128,.234,.81),(.27,.324,1),(.49,.348,1.07),
             (.512,.338,1.15),(.49,.31,1),(.314,.29,.75),(.17,.126,.46)],'5896b7',24)
collar(m,(0,.482,0),.352,.032,CREAM,n=24)
collar(m,(0,.502,0),.35,.015,BRASS,n=24)
m.cord([(.302+.182*cos(i*pi/16),.316+.135*sin(i*pi/16),0) for i in range(-8,9)],.04,'659eb9',9,Z)
flower(m,0,.339,.341,.104,CREAM)
save(m,'story_cup')

m=Relief()
m.profile(O,[(-.055,.225,.63),(.13,.245,.9),(.536,.315,1),(.552,.308,1.08),
             (.546,.26,.89),(.43,.236,.65)],'bc9043',20)
for y,r in [(.064,.247),(.477,.323),(.531,.33)]: collar(m,(0,y,0),r,.037,HONEY,n=16)
collar(m,(0,.48,0),.327,.063,'e9c56e',n=24)
collar(m,(0,.101,0),.26,.04,TEAL,n=24)
for j in range(4):
    for i in range(17):
        a=tau*(i+j*.5)/17
        r=.236+j*.012
        oval(m,(r*cos(a),.163+j*.078,r*sin(a)),(.03,)*3,'865c31',8)
m.cord([(.262*cos(i*tau/48),.095+.02*sin(i*tau/24),.262*sin(i*tau/48))
        for i in range(49)],.012,'d44d39',6,Y)
for s in [-1,1]:
    m.cord([(s*.069*(1-cos(i*tau/16)),.102+.042*sin(i*tau/16),.267)
            for i in range(17)],.012,'df5340',6,Z)
for i in range(6):
    a=tau*i/6
    oval(m,(.162*cos(a),.558,.162*sin(a)),(.063,.038,.056),'653b31',8)
    plume(m,(0,.493,0),(.27*cos(a),.71+.127*sin(3*a+.7),.27*sin(a)),.072,'91b847')
save(m,'story_thimble')

m=Relief()
for y in [.067,.665]:
    collar(m,(0,y,0),.336,.106,HONEY,n=16)
m.profile(O,[(.097,.212,.68),(.632,.212,.7)],'9c4039')
for i in range(12):
    collar(m,(0,.144+i*.041,0),.25+.009*sin(i),.047,['c74334','dc513b','ef6a49'][i%3],n=18)
collar(m,(0,.721,0),.113,.012,DARK)
m.cord([(.13,.24,.183),(.362,.126,.264),(.45,.069,.12),(.615,.062,.135),(.87,.043,.19)],.022,'db4332',7,Y)
for x in [.45,.683]:
    oval(m,(x,.088,.149),(.052,.05,.052),'f36c48')
save(m,'story_spool')

m=Relief()
for i,c in enumerate(['ef7956','f9bb32','539bbe','8bb749','e36873','ffdb80']):
    def blade(x,y):
        a=i*tau/6
        return (x*cos(a)-y*sin(a),x*sin(a)+y*cos(a))
    m.slab([blade(x,y) for x,y in [(0,0),(.396,.017),(.376,.133),(.221,.23),(.072,.124)]],-.019,.028,c,.015,True)
    m.slab([blade(x,y) for x,y in [(0,0),(.396,.017),(.21,.083)]],.03,.038,CREAM,.003,True)
collar(m,(0,0,.049),.079,.076,BRASS,Z,12)
oval(m,(0,0,.091),(.042,.042,.023),'bf583d')
save(m,'story_sails')

m=Relief()
m.profile(O,[(-.16,.066,.7),(.91,.045,.97),(1.03,.036,1)],OAK,10)
for y in [.07,.54,.589,.918]:
    collar(m,(0,y,0),.065,.045,TEAL)
save(m,'story_staff')

m=Relief()
for s in [-1,1]:
    x=.646*s
    m.block(x,.81,.17,1.96,-.085,.085,OAK,closed=True)
    for y,c in [(.15,TEAL),(.72,BRASS),(1.61,TEAL),(1.795,BRASS)]:
        collar(m,(x,y,0),.135,.085,c)
    oval(m,(x,1.87,0),(.089,.12,.089),HONEY)
m.block(0,1.707,1.68,.145,-.09,.107,HONEY,closed=True)
m.block(0,.535,1.96,.342,-.063,.13,TEAL,.079,closed=True)
for x in [-.895,.895]:
    flower(m,x,.545,.139,.067,CREAM)
for s in [-1,1]:
    for i in range(4):
        sprig(m,s*(.34+i*.115),1.711,.126,s*(-.65 if i%2 else .67),.085,.042,'9bbe55')
    flower(m,s*.588,1.714,.151,.093,'ffb444')
collar(m,(0,1.59,0),.063,.164,DARK)
save(m,'story_frame')

m=Relief()
m.profile(O,[(-.589,.302,.51),(-.552,.342,.94),(-.501,.33,1.09),(-.383,.232,.88),
             (-.163,.181,1.05),(-.082,.132,1.11),(-.049,.053,1)],'e9a033',20)
for y,r,c in [(-.511,.339,'ffd776'),(-.36,.234,TEAL),(-.148,.19,BRASS)]:
    collar(m,(0,y,0),r,.044,c,n=20)
oval(m,(0,-.583,0),(.074,.098,.074),DARK)
m.cord([(0,-.624,0),(.012,-.702,0),(0,-.798,0)],.024,ROPE,7,X)
oval(m,(0,-.796,0),(.056,.064,.056),TEAL)
save(m,'story_bell')

m=Relief()
for i in range(9):
    x=(i-4)*.178
    m.block(x,.189,.18,.46,-.29,.29,'b87540' if i%2 else 'c88048',.035,closed=True)
for y in [.092,.372]:
    m.block(0,y,1.71,.08,-.325,.325,TEAL,.036,closed=True)
for i in range(11):
    x=(i-5)*.14
    h=.635+.105*cos(i*2.5)
    z=.103*sin(i*4)
    m.cord([(x,.413,z),(x,h,z)],.021,'749e47')
    plume(m,(x,.425,z),(x+.16,.60,z+.075),.072,'90b445')
    flower(m,x,h,z,.124,['f4918a','ffbf39','fff5d1','ab90dc'][i%4])
save(m,'story_border')
