// The site model stores an irradiance average and first directional moment.
// Quadratic height sampling puts the finest cells at doors and kerbs.
global uniform sampler3D estate_sky:filter_linear,repeat_disable;
global uniform float estate_strength;
float yard_ambient(vec3 wp,vec3 norm){
	vec3 delta=wp-vec3(12.,7.42,-129.);
	vec3 limit=min(delta,vec3(56.,24.38,104.)-delta);
	float room=min(limit.x,limit.z);
	float active=estate_strength*smoothstep(-.05,3.,room)*smoothstep(-.1,.37,limit.y);
	if(active<.001)return 1.;
	vec3 n=normalize(norm);
	float gap=.148+.0071*clamp(delta.y,0.,20.);
	vec3 p=delta+n*gap;
	float level=(sqrt(max(.0,.018496+.0188*p.y))-.136)/.0094;
	vec3 uv=vec3(p.x/56.,p.z/104.,(level+.5)/60.);
	vec4 field=textureLod(estate_sky,uv,.0);
	vec3 moment=(field.rgb-.5)*1.36;
	float energy=clamp(field.a+dot(moment,n),.0,1.16);
	float gain=.223+.804*pow(energy,1.39);
	return clamp(mix(1.,gain,active),.141,1.081);
}