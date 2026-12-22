shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx;

// Pigment below the needle, with the offset soft shadow of its pointer.
uniform sampler2D face : source_color,filter_linear_mipmap_anisotropic,repeat_disable;
uniform vec2 direction = vec2(1.,0.);

void fragment(){
	vec2 p=(UV-vec2(.5))*vec2(2.,-2.);
	float r=length(p);
	if(r>=1.)discard;
	vec3 ink=texture(face,UV).rgb;
	vec2 q=p+vec2(-.024,.059);
	float along=clamp(dot(q,direction),-.329,.892);
	float deflection=length(q-direction*along);
	float sunken=smoothstep(.72,1.017,r);
	float overhang=1.-smoothstep(.0,.109-.04*along,deflection);
	float hub=1.-smoothstep(.078,.174,length(q));
	float depth=mix(1.,.51,sunken)*mix(1.,.586,max(hub,overhang));
	ALBEDO=ink*depth;
	ROUGHNESS=.843;
	SPECULAR=.096;
	AO=depth;
	AO_LIGHT_AFFECT=.53;
	EMISSION=ink*depth*.187;
}
