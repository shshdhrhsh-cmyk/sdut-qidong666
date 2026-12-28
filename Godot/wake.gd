extends RefCounted
# Screen space only. The open centre keeps the sight line and silhouette clear.
var power=0.
var clock=0.

func clear():
	power=0.
	clock=0.

func step(u,dt):
	var v=u.g.player.velocity
	var speed=v.length() if u.flying else Vector2(v.x,v.z).length()
	var running=u.active and u.overdrive>0. and u.available() and (u.boost if u.flying else speed>38.)
	var target=clampf(speed/(230. if u.flying else 46.),.0,1.) if running else 0.
	power=move_toward(power,target,dt*(6.5 if running else 4.8))
	if power>0.:clock+=dt*(.64+.46*power)

func draw(g,center,w,h):
	var k=power*[0.,.48,1.][g.deck.speed_fx]
	if k<=.001:return
	var canvas=g.ui
	var amber=Color(1.,.46,.12,k*(.22+.035*sin(clock*7.)))
	var zero=Color(1.,.64,.22,0.)
	var size=Vector2(w,h)
	for edge in 4:
		var a=[Vector2.ZERO,Vector2(w,0),size,Vector2(0,h)][edge]
		var b=[Vector2(w,0),size,Vector2(0,h),Vector2.ZERO][edge]
		canvas.draw_polygon(PackedVector2Array([a,b,b.lerp(center,.38),a.lerp(center,.38)]),PackedColorArray([amber,amber,zero,zero]))
	for i in 72:
		var angle=i*2.39996+.024*sin(i*17.)
		var dir=Vector2.from_angle(angle)
		var t=fposmod(clock*(1.44+.19*(i%5))+i*.372,1.)
		var edge=dir*center/maxf(absf(dir.x),absf(dir.y))
		var axis=edge.normalized()
		var start=center+edge*(.57+.047*(i%5)+.36*t)
		var end=start+edge*(.095+.037*(i%5)+.095*t)
		var tint=Color(["ffe5a0","fff6d9","ff8338","ffc455"][i%4])
		tint.a=k*sin(PI*t)*.9
		var side=axis.orthogonal()*(.72+.37*(i%5))
		var halo=tint
		halo.a*=.26
		var tail=Color(tint,0.)
		canvas.draw_polygon(PackedVector2Array([start-axis*25.,end+side*4.,end-side*4.]),PackedColorArray([tail,halo,halo]))
		canvas.draw_polygon(PackedVector2Array([start,end+side,end-side]),PackedColorArray([tail,tint,tint]))
