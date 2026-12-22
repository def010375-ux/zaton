// Trilinear read of the rolled density volume baked in Tools/powder.py.
// Fetch the two adjacent z slices. Each 64x64 slice has a periodic border.
uniform sampler2D eddies : repeat_disable,filter_linear;
vec3 pressure(vec3 p){
	vec3 q=fract(p)*64.;
	float a=floor(q.z);
	float b=mod(a+1.,64.);
	vec2 xy=(q.xy+vec2(1.5))/528.;
	vec2 st=vec2(mod(a,8.),floor(a*.125))*.125+xy;
	vec2 uv=vec2(mod(b,8.),floor(b*.125))*.125+xy;
	return mix(textureLod(eddies,st,0.).rgb,textureLod(eddies,uv,0.).rgb,fract(q.z));
}
