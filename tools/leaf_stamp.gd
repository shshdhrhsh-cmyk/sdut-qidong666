extends SceneTree
# Seeded twig silhouettes in a single channel. Brighter shoots grow at the tips.
var rng=RandomNumberGenerator.new()
var im=Image.create(512,512,false,Image.FORMAT_R8)
func leaf(p,axis,radius,value):
	var d=axis.normalized()
	var side=Vector2(-d.y,d.x)
	var length=axis.length()
	var c=Color(value,value,value)
	for j in ceili(length*1.7):
		var t=j/(length*1.7)
		var half=radius*pow(sin(t*PI),.78)*(1.16-.32*t)
		for k in range(-ceili(half*1.55),ceili(half*1.55)+1):
			var v=p+axis*t+side*(k*.65+.18*half)
			if v.x<1 or v.y<1 or v.x>510 or v.y>510:continue
			im.set_pixelv(Vector2i(v),Color(value*(.86 if k<0 else 1.),0,0) if k!=0 else c)
func twig(p,angle,len,order):
	var dir=Vector2.from_angle(angle)
	leaf(p,dir*len,1.25+order*.5,.46)
	if order>0:
		for j in 5:
			var turn=rng.randf_range(.55,1.04)*(-1 if j%2 else 1) if j<4 else rng.randf_range(-.18,.18)
			twig(p+dir*len*(.18+j*.198),angle+turn,len*rng.randf_range(.49,.64),order-1)
	else:
		for j in 8:
			var turn=rng.randf_range(.41,1.48)*(-1 if j%2 else 1) if j<7 else 0.
			var size=rng.randf_range(10.,23.)
			leaf(p+dir*len*(.05+j*.133),Vector2.from_angle(angle+turn)*size,size*rng.randf_range(.13,.256),rng.randf_range(.52,.99))
func _initialize():
	rng.seed=3307
	for i in 5:twig(Vector2(256,270),i*TAU/5.-.4,105.+14.*sin(i*2.),2)
	im.save_png("res://art/surfaces/spray.png")
	quit()
