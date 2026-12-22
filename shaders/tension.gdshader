shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

// Both feet and the rendered cable sample the same four string modes.
uniform vec4 harmonics;
void vertex(){
	vec4 wave=sin(PI*UV.x*vec4(1.,2.,3.,4.));
	VERTEX+=vec3(-.0043,.0186,.0083)*dot(harmonics,wave);
}

void fragment(){
	float a=UV.x*578.4-UV.y*2.;
	float focus=1.-smoothstep(.067,.711,fwidth(a));
	float wound=.5+.5*focus*sin(TAU*a);
	float tape=1.-smoothstep(.0046,.0051,abs(UV.x-.223));
	tape+=1.-smoothstep(.0071,.0079,abs(UV.x-.741));
	vec3 rubber=mix(vec3(.019,.013,.009),vec3(.031,.024,.021),wound);
	ALBEDO=mix(rubber,vec3(.084,.034,.016),tape);
	ROUGHNESS=mix(.487,.302,wound)+tape*.17;
	METALLIC=.096;
	SPECULAR=.338;
}
