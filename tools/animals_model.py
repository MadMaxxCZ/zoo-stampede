# Zvirata Zoo Stampede: spustit cele v Blenderu (rust-blender-mcp exec), pak export do assets/animals.fbx.
import bpy, bmesh, math
from mathutils import noise, Vector, Euler
from mathutils.bvhtree import BVHTree
for o in list(D.objects): D.objects.remove(o)
for m in list(D.meshes): D.meshes.remove(m)
def rgb(r,g,b): return (r/255,g/255,b/255)
INK=rgb(28,24,38); WHITE=rgb(255,255,255); PINK=rgb(255,140,165)
def lin(c): return tuple(x/12.92 if x<=0.04045 else ((x+0.055)/1.055)**2.4 for x in c)

class A:
    def __init__(s): s.body=[]; s.paint=[]; s.extra=[]; s.eyes=[]; s.dots=[]
    def E(s,c,r,col,rot=(0,0,0)): s.body.append((Vector(c),Vector(r),col,Euler(rot).to_matrix()))
    def P(s,c,r,col,rot=(0,0,0)): s.paint.append((Vector(c),Vector(r),col,Euler(rot).to_matrix()))
    def T(s,p0,p1,r0,r1,col,n=9):
        for i in range(n):
            t=i/(n-1); r=r0+(r1-r0)*t; s.E(Vector(p0).lerp(Vector(p1),t),(r,r,r),col)
    def pE(s,c,r,col,rot=(0,0,0)):
        s.E(c,r,col,rot); s.E((-c[0],c[1],c[2]),r,col,(rot[0],-rot[1],-rot[2]))
    def pP(s,c,r,col,rot=(0,0,0)):
        s.P(c,r,col,rot); s.P((-c[0],c[1],c[2]),r,col,(rot[0],-rot[1],-rot[2]))
    def horn(s,pts,radii,col,seg=8,tip=None): s.extra.append(([Vector(p) for p in pts],radii,col,seg,tip))
    # a clean oval painted on the front of whatever is there
    def dot(s,x,z,rx,rz,col): s.dots.append((x,z,rx,rz,col))
    def dots2(s,x,z,rx,rz,col): s.dot(x,z,rx,rz,col); s.dot(-x,z,rx,rz,col)

def ball(bm,c,r,m,u=16,v=10):
    vs=bmesh.ops.create_uvsphere(bm,u_segments=u,v_segments=v,radius=1)['verts']
    for x in vs: x.co=m@Vector((x.co.x*r[0],x.co.y*r[1],x.co.z*r[2]))+c
    return vs
def tube(bm,pts,radii,seg,cols,colmap):
    rings=[]
    for i,p in enumerate(pts):
        d=(pts[min(i+1,len(pts)-1)]-pts[max(i-1,0)]).normalized()
        a=d.orthogonal().normalized(); b=d.cross(a)
        rings.append([bm.verts.new(p+(a*math.cos(k*math.tau/seg)+b*math.sin(k*math.tau/seg))*radii[i]) for k in range(seg)])
    for i,ring in enumerate(rings):
        for v in ring: colmap[v]=cols[i]
    for i in range(len(rings)-1):
        for k in range(seg): bm.faces.new((rings[i][k],rings[i][(k+1)%seg],rings[i+1][(k+1)%seg],rings[i+1][k]))
    bm.faces.new(list(reversed(rings[0]))); bm.faces.new(rings[-1])
def edist(p,c,r,m):
    q=m.inverted()@(p-c); return Vector((q.x/r.x,q.y/r.y,q.z/r.z)).length

mat=D.materials.get("V") or D.materials.new("V"); mat.use_nodes=True
if not any(n.type=="ATTRIBUTE" for n in mat.node_tree.nodes):
    at=mat.node_tree.nodes.new("ShaderNodeAttribute"); at.attribute_name="Col"
    mat.node_tree.links.new(at.outputs["Color"],mat.node_tree.nodes["Principled BSDF"].inputs["Base Color"])
def build(name,a,vox,tris,gold,scale):
    main=a.body[0][2]
    paints=[(c,r*1.04,col,m) for c,r,col,m in a.body if col!=main]+a.paint
    bm=bmesh.new()
    for c,r,col,m in a.body: ball(bm,c,r,m)
    me=D.meshes.new(name); bm.to_mesh(me); bm.free()
    o=D.objects.new(name,me); C.scene.collection.objects.link(o)
    def apply(kind,**kw):
        md=o.modifiers.new("x",kind)
        for k,v in kw.items(): setattr(md,k,v)
        with C.temp_override(object=o,active_object=o): bpy.ops.object.modifier_apply(modifier=md.name)
    apply('REMESH',mode='VOXEL',voxel_size=vox)
    apply('SMOOTH',iterations=4,factor=0.6)
    n=sum(len(p.vertices)-2 for p in o.data.polygons)
    apply('DECIMATE',ratio=min(1,tris/n),use_collapse_triangulate=True)
    bm=bmesh.new(); bm.from_mesh(o.data)
    locked=set()
    for c,r,col,m in paints:
        # pull the near points onto the edge of the patch, then cut the edges that cross it
        for v in bm.verts:
            d=edist(v.co,c,r,m)
            if v not in locked and d>0 and abs(d-1)*min(r)<vox*0.55:
                v.co=c+(v.co-c)/d; locked.add(v)
        new=[]
        for e in list(bm.edges):
            v0,v1=e.verts
            f0=edist(v0.co,c,r,m)-1; f1=edist(v1.co,c,r,m)-1
            if f0*f1<0 and abs(f0)>1e-4 and abs(f1)>1e-4:
                _,nv=bmesh.utils.edge_split(e,v0,f0/(f0-f1)); new.append(nv); locked.add(nv)
        if new: bmesh.ops.connect_verts(bm,verts=new)
    bmesh.ops.triangulate(bm,faces=bm.faces[:])
    bm.normal_update()
    skin={}
    for f in bm.faces:
        p=f.calc_center_median(); col=main
        for c,r,pc,m in paints:
            if edist(p,c,r,m)<1.001: col=pc
        skin[f]=col
    bvh=BVHTree.FromBMesh(bm)
    colmap={}; ink=set()
    for x,z,rx,rz,col in a.dots:
        def onskin(dx,dz):
            hit,nor,_,_=bvh.ray_cast(Vector((x+dx*rx,-30,z+dz*rz)),Vector((0,1,0)))
            if hit is None: return None
            v=bm.verts.new(hit+nor*0.035); colmap[v]=col; return v
        mid=onskin(0,0)
        if mid is None: continue
        rings=[[onskin(math.cos(k*math.tau/14)*s,math.sin(k*math.tau/14)*s) for k in range(14)] for s in (0.5,1.0)]
        for k in range(14):
            j=(k+1)%14
            for q in ((mid,rings[0][k],rings[0][j]),(rings[0][k],rings[1][k],rings[1][j],rings[0][j])):
                if all(q): 
                    f=bm.faces.new(q); skin[f]=col
    for x,z,rad in a.eyes:
        for side in (-1,1):
            hit,nor,_,_=bvh.ray_cast(Vector((side*x,-30,z)),Vector((0,1,0)))
            look=(nor+Vector((0,-1.6,0))).normalized()
            m=look.to_track_quat('-Y','Z').to_matrix()
            c=hit-look*rad*0.12
            for v in ball(bm,c,(rad,rad*0.55,rad*1.2),m,14,9): colmap[v]=INK; ink.add(v)
            for dx,dz,rr in ((-0.3,0.45,0.34),(0.32,-0.38,0.16)):
                for v in ball(bm,c+m@Vector((dx*rad,-rad*0.55,dz*rad*1.1)),(rad*rr,rad*rr*0.5,rad*rr),m,8,5): colmap[v]=WHITE; ink.add(v)
    for pts,radii,col,seg,tip in a.extra:
        cols=[col]*len(pts)
        if tip: cols=[tuple(col[j]+(tip[j]-col[j])*(i/(len(pts)-1)) for j in range(3)) for i in range(len(pts))]
        tube(bm,pts,radii,seg,cols,colmap)
    bmesh.ops.recalc_face_normals(bm,faces=bm.faces[:])
    bm.normal_update()
    zs=[v.co.z for v in bm.verts]; lo,hi=min(zs),max(zs)
    layer=bm.loops.layers.float_color.new("Col")
    def shade(v,col):
        if v in ink: return lin(col)
        h=(v.co.z-lo)/(hi-lo)
        k=0.9+0.1*max(0,v.normal.z)+0.14*(h-0.5)+0.025*noise.noise(v.co*2.3)
        if v.normal.z<0: k+=0.14*v.normal.z
        if gold:
            lum=col[0]*0.3+col[1]*0.55+col[2]*0.15
            t=min(1,max(0,lum*k))
            col=tuple(x*(0.74+0.26*t) for x in (1.0,0.55+0.32*t,0.03+0.25*t*t))
        else: col=tuple(min(1,max(0,x*k)) for x in col)
        return lin(col)
    for f in bm.faces:
        f.smooth=True
        for l in f.loops: l[layer]=(*shade(l.vert, skin.get(f) or colmap[l.vert]),1)
    for v in bm.verts: v.co*=scale
    bm.to_mesh(o.data); bm.free()
    o.data.materials.clear(); o.data.materials.append(mat)
    return o

kinds={}
# HEN
a=A(); w=rgb(255,250,240); wing=rgb(222,226,245); org=rgb(255,145,10); red=rgb(240,35,45)
a.E((0,0.15,1.75),(1.35,1.45,1.2),w); a.E((0,-0.55,2.75),(0.98,0.92,1.02),w)
a.pE((1.22,0.3,1.75),(0.32,0.95,0.7),wing,(0.35,0,0.12)); a.pE((1.3,0.75,1.55),(0.22,0.6,0.32),wing,(0.6,0,0.15))
a.T((0,1.1,2.0),(0,1.85,3.1),0.6,0.18,w); a.pE((0.45,1.55,2.5),(0.22,0.5,0.55),wing,(-0.6,0,-0.4))
for y,z,r in ((-0.85,3.75,0.3),(-0.45,3.9,0.38),(-0.02,3.72,0.3)): a.E((0,y,z),(0.18,r,r),red)
a.E((0,-1.43,2.25),(0.14,0.15,0.34),red)
a.dots2(0.62,2.55,0.22,0.15,PINK)
a.horn([(0,-1.25,2.75),(0,-1.68,2.7),(0,-2.02,2.58)],[0.36,0.23,0.02],org,10)
for s in (-1,1):
    a.horn([(s*0.5,0,0.85),(s*0.52,-0.05,0.12)],[0.15,0.14],org,7)
    for tx,ty in ((-0.3,-0.55),(0,-0.68),(0.3,-0.55),(0,0.3)): a.horn([(s*0.52,-0.05,0.15),(s*0.52+tx,-0.05+ty,0.08)],[0.14,0.05],org,6)
a.eyes=[(0.42,3.0,0.25)]
kinds['Hen']=(a,0.075,1200,1.15)
# GOAT
a=A(); t=rgb(240,180,105); cream=rgb(255,240,210); br=rgb(105,65,45); hr=rgb(165,115,80)
a.E((0,0.55,2.15),(1.2,1.6,1.1),t); a.E((0,-0.55,2.4),(0.9,0.85,1.0),t); a.E((0,-1.15,3.6),(1.15,1.0,1.05),t)
a.E((0,-1.9,3.2),(0.7,0.62,0.56),cream)
a.T((0,-1.75,2.8),(0,-1.85,2.0),0.3,0.08,cream)
a.pE((1.5,-0.95,3.55),(0.78,0.22,0.36),t,(0,0.3,0.15)); a.pP((1.58,-1.15,3.5),(0.55,0.25,0.2),PINK,(0,0.3,0.15))
for x in (0.65,-0.65):
    for y in (-0.45,1.4):
        a.T((x,y,1.7),(x*1.08,y,0.45),0.44,0.33,t); a.E((x*1.08,y-0.05,0.3),(0.39,0.44,0.31),br)
a.T((0,1.95,2.6),(0,2.35,3.2),0.34,0.2,t)
a.P((0,-1.15,1.95),(0.75,0.7,0.95),cream); a.P((0,0.5,1.0),(0.8,1.4,0.6),cream)
a.P((0,-2.05,4.25),(0.25,0.8,0.55),cream)
a.dot(0,3.38,0.25,0.15,rgb(235,105,125)); a.dots2(0.78,3.35,0.19,0.13,PINK)
for s in (-1,1):
    a.horn([(s*0.45,-1.05,4.35),(s*0.65,-0.85,4.95),(s*0.95,-0.4,5.25),(s*1.3,0.1,5.15),(s*1.45,0.45,4.8)],[0.33,0.28,0.21,0.13,0.02],hr,8,br)
a.eyes=[(0.5,3.8,0.27)]
kinds['Goat']=(a,0.085,1300,1.15)
# COW
a=A(); w=rgb(255,250,244); d=rgb(48,36,50); pk=rgb(255,150,172); iv=rgb(255,225,160)
a.E((0,0.7,2.75),(1.75,2.2,1.55),w); a.E((0,-0.7,3.1),(1.3,1.2,1.3),w); a.E((0,-1.7,4.3),(1.45,1.2,1.3),w)
a.E((0,-2.55,3.75),(1.17,0.82,0.8),pk)
a.pE((1.85,-1.45,4.55),(0.75,0.25,0.4),w,(0,0.25,0.1)); a.pP((1.95,-1.7,4.5),(0.55,0.25,0.22),PINK,(0,0.25,0.1))
for x in (1.0,-1.0):
    for y in (-0.6,2.0):
        a.T((x,y,2.2),(x*1.05,y,0.6),0.68,0.52,w); a.E((x*1.05,y-0.05,0.38),(0.58,0.63,0.42),d)
a.T((0,2.75,3.4),(0,3.35,2.0),0.2,0.13,w,14); a.E((0,3.38,1.75),(0.32,0.32,0.45),d)
a.P((-1.5,0.3,3.4),(1.05,1.15,1.1),d); a.P((1.6,1.55,2.7),(1.0,1.05,1.0),d); a.P((0.55,0.9,4.3),(0.9,0.85,0.55),d)
a.P((-0.9,2.6,2.6),(0.75,0.6,0.8),d); a.P((0.85,-2.1,4.75),(0.6,0.9,0.65),d)
a.dots2(0.42,3.9,0.14,0.21,rgb(185,60,100))
a.E((0,0.95,1.3),(0.75,0.85,0.45),pk); a.T((0,-1.6,5.4),(0,-1.9,5.75),0.32,0.14,d,6)
for s in (-1,1):
    a.horn([(s*0.8,-1.55,5.25),(s*1.3,-1.55,5.6),(s*1.5,-1.6,6.05),(s*1.45,-1.65,6.45)],[0.33,0.26,0.17,0.02],iv,8)
a.eyes=[(0.6,4.55,0.31)]
kinds['Cow']=(a,0.1,1500,1.08)
# RHINO
a=A(); g=rgb(135,140,215); dk=rgb(85,88,160); belly=rgb(200,200,250); iv=rgb(255,232,180)
a.E((0,0.9,2.8),(1.95,2.25,1.7),g); a.E((0,0.0,3.45),(1.5,1.3,1.35),g); a.E((0,-1.55,3.1),(1.6,1.35,1.4),g); a.E((0,-2.6,2.65),(1.15,1.0,0.9),g)
a.pE((1.15,-0.95,4.5),(0.44,0.26,0.65),g,(-0.15,0.45,0)); a.pP((1.2,-1.22,4.55),(0.27,0.27,0.43),PINK,(-0.15,0.45,0))
for x in (1.15,-1.15):
    for y in (-0.35,2.15):
        a.T((x,y,2.2),(x*1.04,y,0.65),0.8,0.68,g); a.E((x*1.04,y,0.45),(0.75,0.77,0.46),dk)
    for dx in (-0.3,0.3): a.dot(x*1.04+dx,0.32,0.17,0.2,iv)
a.T((0,3.0,3.3),(0,3.55,2.3),0.2,0.12,g,12); a.E((0,3.58,2.1),(0.22,0.22,0.36),dk)
a.P((0,0.5,1.35),(1.4,1.9,0.85),belly); a.P((0,-3.1,2.2),(0.9,0.8,0.55),belly)
a.dots2(1.0,3.0,0.24,0.16,PINK); a.dots2(0.42,2.55,0.13,0.17,dk)
a.horn([(0,-3.15,3.1),(0,-3.75,3.55),(0,-4.05,4.25),(0,-4.0,5.0),(0,-3.8,5.5)],[0.66,0.5,0.33,0.18,0.02],iv,10)
a.horn([(0,-2.4,4.0),(0,-2.65,4.45),(0,-2.62,4.95)],[0.4,0.26,0.02],iv,8)
a.eyes=[(0.8,3.6,0.32)]
kinds['Rhino']=(a,0.11,1500,1.3)
# ELEPHANT
a=A(); b=rgb(75,165,250); dk=rgb(45,108,205); ear=rgb(255,130,180); iv=rgb(255,246,220)
a.E((0,1.1,3.5),(2.2,2.3,2.0),b); a.E((0,-1.25,4.5),(2.0,1.65,1.9),b)
a.pE((2.65,-0.75,4.65),(1.55,0.36,1.75),b,(0,0.12,0.32)); a.pP((2.75,-1.2,4.6),(1.12,0.55,1.32),ear,(0,0.12,0.32))
path=[(0,-2.55,4.1),(0,-3.25,3.2),(0,-3.55,2.2),(0,-3.95,1.6),(0,-4.5,1.75),(0,-4.7,2.3)]
rad=[0.75,0.55,0.45,0.4,0.36,0.34]
for i in range(5): a.T(path[i],path[i+1],rad[i],rad[i+1],b,8)
for x in (1.3,-1.3):
    for y in (-0.2,2.3):
        a.T((x,y,2.6),(x*1.03,y,0.7),0.88,0.78,b); a.E((x*1.03,y,0.5),(0.84,0.86,0.5),b)
    for dx in (-0.4,0,0.4): a.dot(x*1.03+dx,0.34,0.16,0.21,iv)
a.T((0,3.3,4.0),(0,3.85,2.4),0.2,0.12,b,14); a.E((0,3.88,2.2),(0.25,0.25,0.42),dk)
for x,z in ((0,6.75),(0.35,6.65),(-0.35,6.65)): a.T((x*0.5,-1.3,6.15),(x*1.4,-1.5,z),0.16,0.07,dk,5)
a.dots2(1.3,4.25,0.3,0.2,PINK)
for s in (-1,1):
    a.horn([(s*0.8,-2.45,3.45),(s*1.05,-3.15,2.75),(s*1.2,-3.85,2.6),(s*1.25,-4.4,2.95)],[0.32,0.27,0.19,0.03],iv,9)
a.eyes=[(0.92,5.0,0.37)]
kinds['Elephant']=(a,0.13,1700,1.1)

out={}
for i,(name,(a,vox,tris,sc)) in enumerate(kinds.items()):
    for gold,suf in ((False,''),(True,'Gold')):
        o=build(name+suf,a,vox,tris,gold,sc)
        o.location=(i*9,0 if not gold else 40,0)
        out[o.name]=(len(o.data.polygons), [round(x,2) for x in o.dimensions])
for n,cls in (("sun",'SUN'),):
    sun=D.lights.new(n,cls); sun.energy=2.0; so=D.objects.new(n,sun); C.scene.collection.objects.link(so); so.rotation_euler=(0.75,0.2,0.5)
cam=D.cameras.new("cam"); cam.type='ORTHO'; cam.ortho_scale=46
co=D.objects.new("cam",cam); C.scene.collection.objects.link(co); C.scene.camera=co
d=Vector((0.6,-1,0.4)).normalized()
co.location=Vector((18.5,0,3))+d*60; co.rotation_euler=(-d).to_track_quat('-Z','Y').to_euler()
out
