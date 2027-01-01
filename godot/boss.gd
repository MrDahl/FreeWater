extends Node3D
# The three legends of the sea, built in code. They look along -Z, and y = 0 is the surface of the water.
# A dark shape under the surface first. When it bites, the real one comes up.
static var meshes={}
var id=-1
var mug=false # By the fire he has been given a mug, and holds it
const MUG=Vector3(-1.55,2.35,-3.45)
var up=0. # 0 down in the deep, 1 all the way up
var want=0.
var fury=0.
var clock=0.
var body=MeshInstance3D.new()
var skin=ShaderMaterial.new()
var spray=[]
var foam=MeshInstance3D.new()
const DEPTH=[5.,9.,11.] # How far down each of them waits
const SIZE=[1.2,1.15,1.2]
# How close to the boat it is when the fight is over
const NEAR=[6.4,8.,8.]

func _init():
	skin.shader=preload("res://boss.gdshader")
	add_child(body)
	body.material_override=skin
	body.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# White water where the body breaks the surface
	foam.mesh=PlaneMesh.new()
	foam.material_override=ShaderMaterial.new()
	foam.material_override.shader=preload("res://boss_foam.gdshader")
	foam.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	foam.position.y=.04
	add_child(foam)

func become(which):
	id=which
	body.mesh=mesh_of(id,mug)
	scale=Vector3.ONE*SIZE[id-5]
	foam.mesh.size=[Vector2(6.4,17.),Vector2(13.,13.),Vector2(12.,11.)][id-5]
	if id==5 and spray.is_empty():
		var drop=StandardMaterial3D.new()
		drop.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		drop.albedo_color=Color("e6f6f5")
		for i in 14:
			var o=MeshInstance3D.new()
			o.mesh=SphereMesh.new()
			o.mesh.radial_segments=8
			o.mesh.rings=4
			o.material_override=drop
			o.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(o)
			spray.append(o)

func animate(dt):
	clock+=dt
	up=move_toward(up,want,dt*.85)
	visible=up>.01
	var k=smoothstep(0.,1.,up)
	body.position.y=-DEPTH[id-5]*(1.-k)+.16*sin(clock*1.2)
	body.rotation=Vector3(.03*sin(clock*.9),0,.05*sin(clock*.7))+Vector3(.1*sin(clock*5.3),0,.09*sin(clock*6.7))*fury
	skin.set_shader_parameter("fury",fury)
	foam.material_override.set_shader_parameter("strength",k*(.7+.3*fury))
	for i in spray.size():
		# The whale breathes every few seconds.
		var t=fposmod(clock-i*.035,3.6)
		var o=spray[i]
		o.visible=id==5 and t<1.25 and up>.8
		var a=i*2.4
		o.position=Vector3(cos(a)*t*.75,1.7+t*5.2-t*t*4.3,-4.6+sin(a)*t*.75)
		o.scale=Vector3.ONE*(.34*(1.3-t))

static func mesh_of(which,holding=false):
	var key=[which,holding]
	if not meshes.has(key):
		var b=Builder.new()
		b.mug=holding
		match which:
			5:b.whale()
			6:b.kraken()
			7:b.sleeper()
		meshes[key]=b.done()
	return meshes[key]

class Builder:
	var st=SurfaceTool.new()
	var count=0
	var sway=Vector2.ZERO
	var limb=Vector2.ZERO
	var group=0
	var mug=false

	func _init():
		st.begin(Mesh.PRIMITIVE_TRIANGLES)

	func done():
		st.generate_normals()
		st.index()
		return st.commit()

	func corner(p,tint,t):
		st.set_color(tint)
		st.set_uv(Vector2(t,limb.y))
		st.set_uv2(sway)
		st.set_smooth_group(group)
		st.add_vertex(p)

	func tri(a,b,c,ta,tb,tc,wa=0.,wb=0.,wc=0.):
		corner(a,ta,wa)
		corner(b,tb,wb)
		corner(c,tc,wc)

	# A tube through rings. Each ring is [centre, half width, half height, tint above, tint below, weight].
	# The rings stand across the path, with "high" pointing up.
	func loft(rings,sides=14,high=Vector3.UP,closed=true):
		group+=1
		var loops=[]
		for i in rings.size():
			var ahead=(rings[mini(i+1,rings.size()-1)][0]-rings[maxi(i-1,0)][0]).normalized()
			var side=ahead.cross(high)
			side=side.normalized() if side.length()>.05 else ahead.cross(Vector3.RIGHT).normalized()
			var top=side.cross(ahead).normalized()
			var loop=[]
			for k in sides:
				var a=k*TAU/sides
				var r=rings[i]
				loop.append([r[0]+side*cos(a)*r[1]+top*sin(a)*r[2],r[4].lerp(r[3],smoothstep(-.35,.45,sin(a)))])
			loops.append(loop)
		for i in rings.size()-1:
			var w=rings[i][5] if rings[i].size()>5 else 0.
			var v=rings[i+1][5] if rings[i+1].size()>5 else 0.
			for k in sides:
				var n=(k+1)%sides
				var a=loops[i][k]
				var b=loops[i][n]
				var c=loops[i+1][k]
				var d=loops[i+1][n]
				tri(a[0],c[0],b[0],a[1],c[1],b[1],w,v,w)
				tri(b[0],c[0],d[0],b[1],c[1],d[1],w,v,v)
		if closed:
			for end in [0,rings.size()-1]:
				var w=rings[end][5] if rings[end].size()>5 else 0.
				var mid=rings[end][0]
				for k in sides:
					var a=loops[end][k]
					var b=loops[end][(k+1)%sides]
					if end==0:tri(mid,a[0],b[0],a[1],a[1],b[1],w,w,w)
					else:tri(mid,b[0],a[0],a[1],b[1],a[1],w,w,w)

	func ball(centre,size,tint,low=null,sides=12,weight=0.,turn=Basis.IDENTITY):
		group+=1
		if low==null:low=tint
		var rows=sides/2
		for i in rows:
			for k in sides:
				var q=[]
				for c in [[i,k],[i+1,k],[i,k+1],[i+1,k+1]]:
					var a=c[0]*PI/rows
					var b=(c[1]%sides)*TAU/sides
					var n=Vector3(sin(a)*cos(b),cos(a),sin(a)*sin(b))
					q.append([centre+turn*(n*size),low.lerp(tint,smoothstep(-.4,.4,n.y))])
				if i>0:tri(q[0][0],q[2][0],q[1][0],q[0][1],q[2][1],q[1][1],weight,weight,weight)
				if i<rows-1:tri(q[2][0],q[3][0],q[1][0],q[2][1],q[3][1],q[1][1],weight,weight,weight)

	# A rod or a cone between two points.
	func stick(a,b,r1,r2,tint,sides=7,weight=0.):
		loft([[a,r1,r1,tint,tint,weight],[b,r2,r2,tint,tint,weight]],sides)

	# A smooth limb through points, thick at the root. Returns where it passes, for suckers and claws.
	func arm(points,r1,r2,tint,low,amount,phase,sides=9,steps=18):
		var curve=Curve3D.new()
		for i in points.size():
			var out=(points[mini(i+1,points.size()-1)]-points[maxi(i-1,0)])/6.
			curve.add_point(points[i],-out,out)
		sway=Vector2(amount,0)
		limb=Vector2(0,phase)
		var rings=[]
		for i in steps+1:
			var t=i/float(steps)
			var r=lerpf(r1,r2,pow(t,.8))
			rings.append([curve.sample_baked(curve.get_baked_length()*t),r,r,tint,low,t])
		loft(rings,sides)
		return rings

	func calm():
		sway=Vector2.ZERO
		limb=Vector2.ZERO

	# ---- The white one ----
	func whale():
		var back=Color("dfe5e2")
		var belly=Color("f6f4ea")
		var grey=Color("aebbbc")
		sway=Vector2(.9,1)
		var rings=[]
		for r in [[-6.35,.35,.5,.55],[-6.3,.35,1.,1.05],[-5.9,.32,1.42,1.45],[-5.,.25,1.68,1.66],[-3.6,.15,1.82,1.76],[-2.,.08,1.9,1.76],[-.4,.05,1.84,1.66],[1.2,.06,1.55,1.42],[2.8,.12,1.12,1.1],[4.2,.2,.7,.74],[5.4,.27,.38,.46],[6.2,.3,.2,.24]]:
			rings.append([Vector3(0,r[1],r[0]),r[2],r[3],back,belly,clampf((r[0]-.5)/6.4,0,1)])
		loft(rings,20)
		# Tail: two flat blades
		for s in [-1,1]:
			loft([[Vector3(0,.3,5.9),.5,.16,grey,grey,.85],[Vector3(s*.9,.34,6.5),.62,.13,back,grey,.92],[Vector3(s*2.,.4,7.1),.44,.09,back,grey,1.],[Vector3(s*3.,.48,7.9),.07,.03,grey,grey,1.1]],10)
		calm()
		# Fins, jaw and the ridge along the back
		for s in [-1,1]:
			sway=Vector2(.35,1)
			loft([[Vector3(s*1.5,-.35,-2.3),.62,.2,back,grey,0.],[Vector3(s*2.6,-.15,-1.7),.6,.14,back,grey,.5],[Vector3(s*3.5,0,-.9),.34,.08,grey,grey,1.],[Vector3(s*3.9,.02,-.4),.06,.03,grey,grey,1.1]],10)
			calm()
			ball(Vector3(s*1.77,.42,-3.5),Vector3(.2,.34,.4),Color("c3cdcc"))
			ball(Vector3(s*1.9,.44,-3.52),Vector3(.1,.2,.22),Color("1e2a2e"))
			ball(Vector3(s*1.99,.53,-3.6),Vector3(.03,.06,.06),Color.WHITE,null,6)
			# A tired brow
			stick(Vector3(s*1.78,.86,-3.95),Vector3(s*1.86,.74,-3.05),.07,.05,grey)
		loft([[Vector3(0,-1.3,-5.7),.3,.14,belly,grey],[Vector3(0,-1.42,-4.6),.5,.2,belly,grey],[Vector3(0,-1.5,-2.8),.7,.24,belly,grey]],10)
		for i in 5:ball(Vector3(0,1.62-.13*i-.05*i*i,.5+i*.62),Vector3(.24,.28-.03*i,.34),back,grey,10)
		ball(Vector3(-.3,1.86,-4.9),Vector3(.2,.07,.3),Color("7d8c90"),null,8)
		# Old scars
		for s in [[.7,-5.,1.2,-4.3],[-.9,-4.1,-.3,-3.4],[.5,-2.9,1.3,-2.4],[-1.3,-1.9,-.8,-.9],[.4,-.7,1.,.2],[-.9,.5,-.4,1.3],[-.4,-5.6,.2,-5.1]]:
			var line=[]
			for k in 6:
				var q=Vector2(s[0],s[1]).lerp(Vector2(s[2],s[3]),k/5.)
				var half=Vector2(1.84,1.72)
				if q.y>0:half=half.lerp(Vector2(1.3,1.2),q.y/2.)
				if q.y<-4.8:half=half.lerp(Vector2(1.5,1.5),(-4.8-q.y)/1.)
				line.append([Vector3(q.x,.15+half.y*sqrt(maxf(0,1-pow(q.x/half.x,2)))+.0,q.y),.05*sin(PI*(k+.5)/6.)+.015,.035,grey,grey])
			loft(line,6)
		# Other people's harpoons, with a bit of rope
		for h in [[.35,-1.9,.5,-.35],[-.7,-.3,-.75,.3],[.75,.9,.85,.5]]:
			var root=Vector3(h[0],1.45,h[1])
			var tip=root+Vector3(h[2],2.1,h[3])
			stick(root,tip,.075,.065,Color("8a5d3b"))
			stick(root+Vector3(0,.1,0),root.lerp(tip,.2),.13,.07,Color("5f6b70"))
			sway=Vector2(.3,0)
			limb=Vector2(0,h[0]*5)
			arm([tip,tip+Vector3(h[2]*.3,-.1,.4),tip+Vector3(h[2]*.9,-.9,.7),tip+Vector3(h[2]*.9,-1.7,.9)],.05,.035,Color("d9c08c"),Color("b79a62"),.3,h[0]*5,6,8)
			calm()

	# ---- The red one ----
	func kraken():
		var red=Color("b4473d")
		var dark=Color("7c2a2c")
		var pale=Color("f0b9a2")
		# The mantle leans back a little, so he can see its face from above.
		var rings=[]
		for r in [[-1.4,1.5],[-.4,1.75],[.5,1.85],[1.5,1.95],[2.6,2.05],[3.7,1.95],[4.8,1.55],[5.8,.95],[6.5,.4],[6.8,.06]]:
			rings.append([Vector3(0,r[0],.25+.05*maxf(0,r[0])*maxf(0,r[0])*.9),r[1],r[1]*.92,dark,red])
		loft(rings,18,Vector3(0,0,1))
		for s in [-1,1]:
			sway=Vector2(.35,0)
			limb=Vector2(0,s)
			loft([[Vector3(s*1.1,4.6,1.5),.95,.28,red,dark,0.],[Vector3(s*2.1,5.1,1.7),.75,.16,red,dark,.5],[Vector3(s*3.,5.7,1.9),.1,.04,dark,dark,1.]],10,Vector3(0,0,1))
			calm()
			# Large yellow eyes with a flat pupil, half asleep
			ball(Vector3(s*.95,1.75,-1.32),Vector3(.66,.66,.44),dark,null,14)
			ball(Vector3(s*.97,1.75,-1.5),Vector3(.53,.53,.38),Color("ffd35c"),Color("f2a93c"),14)
			ball(Vector3(s*.99,1.72,-1.83),Vector3(.33,.1,.08),Color("23150f"),null,10)
			ball(Vector3(s*.85,1.88,-1.84),Vector3(.07,.07,.05),Color.WHITE,null,6)
			ball(Vector3(s*.96,2.13,-1.5),Vector3(.64,.3,.48),red,dark,12,0.,Basis(Vector3(0,0,1),s*-.16))
		for p in [[-.7,3.2],[.2,3.6],[.9,3.1],[-.2,2.85],[1.15,3.8],[-1.1,3.9],[.5,4.5],[-.45,4.4]]:
			var wide=lerpf(2.,1.6,clampf((p[1]-3.5)/1.3,0,1))
			ball(Vector3(p[0],p[1],.25+.045*p[1]*p[1]-wide*.92*sqrt(1-pow(p[0]/wide,2))),Vector3(.2,.2,.06)*(1.+.3*sin(p[0]*9)),dark,null,8)
		# Eight arms, and every one has its own idea.
		for i in 8:
			var a=i*TAU/8.+.39
			var out=Vector3(sin(a),0,-cos(a))
			var side=out.cross(Vector3.UP)*(1. if i%2 else -1.)
			var front=clampf(-out.z,0,1)
			var tall=lerpf(4.6,1.1,front)+.5*sin(i*2.3)
			var far=4.3+.5*cos(i*1.7)
			var path=[out*1.2+Vector3(0,-.9,0),out*2.4+Vector3(0,-.75,0),out*3.5+Vector3(0,.5,0)+side*.2,out*far+Vector3(0,tall*.55,0)+side*.5,out*(far+.1)+Vector3(0,tall*.95,0)+side*1.2,out*(far-.8)+Vector3(0,tall*1.05,0)+side*1.9,out*(far-1.2)+Vector3(0,tall*.78,0)+side*1.6]
			var ring=arm(path,.62,.09,red,dark,.7,i*1.9,10,22)
			# Suckers on the side that curls
			for k in range(5,21):
				var at=ring[k]
				var way=(ring[k+1][0]-ring[k-1][0]).normalized()
				var inner=-out-way*(-out).dot(way)
				inner=(inner.normalized()+side*.35*(1 if k%2 else -1)).normalized()
				ball(at[0]+inner*at[1]*.86,Vector3.ONE*at[1]*.36,pale,null,6,at[5])
		calm()

	# ---- The one nobody talks about ----
	# A big red mug, the fingers round the front of it and the thumb behind.
	func coffee(palm,green,deep):
		var red=Color("c04a30")
		loft([[MUG-Vector3(0,.56,0),.43,.43,red,red,0.],[MUG+Vector3(0,.56,0),.47,.47,red,red,0.]],16)
		loft([[MUG+Vector3(0,.55,0),.39,.39,Color("3b2618"),Color("3b2618"),0.],[MUG+Vector3(0,.575,0),.39,.39,Color("3b2618"),Color("3b2618"),0.]],16)
		arm([MUG+Vector3(.42,.34,0),MUG+Vector3(.8,.3,0),MUG+Vector3(.8,-.28,0),MUG+Vector3(.42,-.34,0)],.09,.09,red,red,0.,0.,8,10)
		for f in 3:
			var y=(f-1)*.33
			var tip=MUG+Vector3(.2-.08*absf(f-1),y*.9,-.57)
			arm([palm+Vector3(.02,y*.8,-.3),MUG+Vector3(-.5,y,-.42),MUG+Vector3(-.18,y*.95,-.6),tip],.2,.13,green,deep,0.,0.,9,8)
			stick(tip,tip+Vector3(.3,-.03,.1),.1,.02,Color("e7dfc0"))
		arm([palm+Vector3(.05,.1,.35),MUG+Vector3(-.4,.1,.5),MUG+Vector3(.05,.1,.58)],.2,.13,green,deep,0.,0.,9,8)
		calm()

	func sleeper():
		var green=Color("6fa57c")
		var deep=Color("3c6b58")
		var wing=Color("4d7f69")
		var bone=Color("35594b")
		var moss=Color("a5c76a")
		var rings=[]
		for r in [[-1.6,2.3,1.6,.3],[-.3,2.6,1.75,.3],[1.,2.7,1.75,.3],[2.1,2.55,1.6,.3],[3.,1.9,1.35,.25],[3.7,1.2,1.1,.15],[4.2,1.05,1.,0.]]:
			rings.append([Vector3(0,r[0],r[3]),r[1],r[2],deep,green])
		loft(rings,18,Vector3(0,0,1))
		# Head: a high, heavy brow
		ball(Vector3(0,5.5,.05),Vector3(1.62,1.95,1.6),green,Color("5d9470"),18)
		ball(Vector3(0,4.5,-.45),Vector3(1.32,.95,1.2),green,Color("5d9470"),14)
		for s in [-1,1]:
			ball(Vector3(s*.68,5.05,-1.28),Vector3(.5,.46,.36),deep,null,12)
			ball(Vector3(s*.7,5.02,-1.42),Vector3(.4,.37,.32),Color("f6e27a"),Color("e6b94e"),12)
			ball(Vector3(s*.66,4.95,-1.71),Vector3(.13,.16,.07),Color("1b2620"),null,8)
			ball(Vector3(s*.61,5.02,-1.77),Vector3(.045,.045,.03),Color.WHITE,null,6)
			# Very heavy lids, and bags under the eyes
			ball(Vector3(s*.7,5.27,-1.42),Vector3(.5,.24,.42),green,deep,12,0.,Basis(Vector3(0,0,1),s*.2))
			ball(Vector3(s*.7,4.66,-1.42),Vector3(.38,.09,.22),deep,null,10)
			# Arms that rest on the water
			var holds=mug and s<0
			var hand=arm([Vector3(s*2.1,2.6,.1),Vector3(s*3.4,2.1,-.3),Vector3(s*3.9,1.6,-1.4),Vector3(s*3.4,1.8,-2.6),Vector3(s*2.45,2.3,-3.2)] if holds else [Vector3(s*2.1,2.6,.1),Vector3(s*3.3,2.1,-.3),Vector3(s*3.7,1.,-1.2),Vector3(s*3.2,.35,-2.4),Vector3(s*2.6,.2,-3.1)],.85,.5,green,deep,0.,0.,12,12)
			calm()
			ball(Vector3(s*2.15,2.55,.1),Vector3(1.02,.92,1.),green,deep,14)
			var palm=hand[-1][0]
			ball(palm,Vector3(.42,.56,.6) if holds else Vector3(.62,.38,.62),green,deep,12)
			if holds:coffee(palm,green,deep)
			for f in 0 if holds else 3:
				var way=Vector3((f-1)*.5-s*.15,0,-1).normalized()
				arm([palm+way*.3,palm+way*.8+Vector3(0,.16,0),palm+way*1.25+Vector3(0,-.12,0)],.2,.13,green,deep,0.,0.,8,5)
				stick(palm+way*1.2+Vector3(0,-.08,0),palm+way*1.55+Vector3(0,-.36,0),.11,.02,Color("e7dfc0"))
			# Wings, like an old umbrella
			sway=Vector2(.55,2)
			limb=Vector2.ZERO
			var root=Vector3(s*1.3,3.,1.5)
			var wrist=Vector3(s*3.9,6.3,2.2)
			var tips=[Vector3(s*6.9,7.4,2.2),Vector3(s*7.6,4.6,2.6),Vector3(s*6.5,2.1,2.6),Vector3(s*4.3,.7,2.2)]
			loft([[root,.34,.34,bone,bone,0.],[wrist,.24,.24,bone,bone,.5]],8)
			for t in tips:loft([[wrist,.2,.2,bone,bone,.5],[t,.05,.05,bone,bone,1.]],7)
			stick(wrist,wrist+Vector3(-s*.1,.9,-.1),.16,.02,Color("e7dfc0"),7,.5)
			group+=1
			var edge=tips+[root+Vector3(0,-1.6,0)]
			for k in edge.size()-1:
				var a=edge[k]
				var b=edge[k+1]
				var wb=1. if k<3 else .1
				# The skin hangs in a curve between the bones.
				var last=a
				var lw=1.
				for n in range(1,7):
					var t=n/6.
					var p=a.lerp(b,t).lerp(wrist,.24*sin(PI*t))+Vector3(0,0,.25*sin(PI*t))
					var w=lerpf(1.,wb,t)
					tri(wrist,last,p,wing,wing.lightened(.12),wing.lightened(.12),.5,lw,w)
					last=p
					lw=w
			tri(wrist,edge[-1],root,wing,wing,wing,.5,.1,0.)
			calm()
		# Beard
		for i in 11:
			var x=(i-5)/5.
			var row=i%2
			arm([Vector3(x*1.05,4.35-.1*row,-1.05-.35*(1-x*x)),Vector3(x*1.25,3.7,-1.75-.3*(1-x*x)+.2*row),Vector3(x*1.15,2.9,-1.95-.2*(1-x*x)),Vector3(x*.95+.15*sin(i*2.),2.-.35*(1-absf(x)),-2.1+.2*sin(i*3.)),Vector3(x*.8+.35*sin(i*2.),1.5-.5*(1-absf(x)),-2.3)],.3,.05,Color("8dbf92") if row else green,deep,.3,i*1.3,8,12)
		calm()
		# He has been down there so long that things grow on him.
		for i in 17:
			var a=i*2.4
			var r=.25+.9*(i/17.)
			var p=Vector3(cos(a)*r*1.15,0,sin(a)*r*1.1)
			p.y=5.5+1.93*sqrt(maxf(0,1-pow(p.x/1.62,2)-pow(p.z/1.6,2)))
			stick(p-Vector3(0,.1,0),p+Vector3(p.x*.3,.38+.14*sin(i*5.),p.z*.3),.17,.02,moss if i%3 else Color("7fa64f"),6)
		for p in [[-1.5,2.95,-.6],[1.7,2.9,-.4],[-2.2,2.3,-.3],[.9,3.4,-.7]]:ball(Vector3(p[0],p[1],p[2]),Vector3(.34,.14,.34),moss,Color("7fa64f"),8)
