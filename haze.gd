extends RefCounted

## Opacity, dimensionless range, exponent. Match the pressure gallery
## at short range and the river's horizon at long range. Use just one
## fog mode across the entire route, including the reflective passes.
const DEEP:=Vector3(.55849,1.0169,.49097)
const BAY:=Vector3(.77227,1.65285,.45209)

static func shade(world,pos:Vector3,gold:float,t:float):
	var sun:DirectionalLight3D=world.sun
	var env:Environment=world.env
	var through:=smoothstep(.0,.986,t)
	var hollow:=smoothstep(57.34,97.63,-pos.z)
	var profile:=DEEP.lerp(BAY,smoothstep(.0,.77,gold))
	var far_distance:float=profile.y/env.fog_density
	var limit:=lerpf(61.981,67.362,hollow)
	var reciprocal:=lerpf(1./far_distance,1./limit,through)
	env.fog_depth_begin=3.102*through
	env.fog_depth_end=1./reciprocal
	env.fog_depth_curve=lerpf(profile.z,1.522,through)
	env.fog_density=lerpf(profile.x,.724,through)
	env.fog_light_color=env.fog_light_color.lerp(Color("a7b5c1"),t)
	env.fog_sun_scatter=lerpf(.046,.089,hollow)*t
	env.fog_light_energy=lerpf(env.fog_light_energy,.733,t)
	env.volumetric_fog_albedo=env.volumetric_fog_albedo.lerp(Color("b7c3ca"),through)
	env.volumetric_fog_density=lerpf(env.volumetric_fog_density,.00134,through)
	env.adjustment_saturation-=.106*t
	env.adjustment_contrast-=.057*t
	env.adjustment_brightness-=.01*t
	env.ambient_light_color=env.ambient_light_color.lerp(Color("abbed0"),.87*t)
	env.ambient_light_energy+=.147*t
	sun.light_energy+=lerpf(.831,1.262,hollow)*t
	sun.light_color=sun.light_color.lerp(Color("fff3df").lerp(Color("ffdcad"),hollow),t)
