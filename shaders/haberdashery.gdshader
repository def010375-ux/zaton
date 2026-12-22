shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx,cull_disabled;
uniform sampler2D fields : repeat_enable,filter_linear_mipmap;
uniform sampler2D loops : repeat_enable,filter_linear_mipmap_anisotropic;
uniform vec3 dye : source_color=vec3(.472,.165,.124);
uniform float aged=.33;
uniform int kind=0;
uniform float metal=0.;
uniform float light=.081;
uniform float scale=1.;
varying vec3 rest;
void vertex(){rest=VERTEX;}
void fragment(){
	vec2 space=(rest.xy+rest.z*vec2(.773,-.467))*scale;
	vec4 rent=texture(fields,space*23.67);
	vec4 dust=texture(fields,space*42.);
	vec4 weather=texture(fields,space*5.464);
	float shadow=COLOR.g;
	float edge=COLOR.r;
	float dark=COLOR.b;
	vec3 col=dye;
	float rough=.644;
	float spec=.341;
	if(kind==0){
		vec4 yarn=texture(loops,UV);
		float fibrils=yarn.b-.567;
		float yarn_height=yarn.a;
		col*=.144+.982*yarn_height+.193*edge;
		col*=.627+.438*dark+.269*weather.a+.457*fibrils;
		vec3 fray=vec3(.32,.23,.157);
		col+=fray*aged*(.044*rent.g+.537*smoothstep(.756,.947,.584*rent.r+.416*dust.a+.679*fibrils));
		vec2 t=(yarn.rg-.5)*1.17;
		NORMAL_MAP=vec3(t+.5,.964);
		NORMAL_MAP_DEPTH=.586;
		rough=.869+.064*fibrils;
		spec=.206;
		RIM=.187;
		RIM_TINT=.913;
		BACKLIGHT=col*.141;
	}else{
		float ox=smoothstep(.439,.782,.267*dark+.626*rent.g+.18*weather.r);
		col*=.686+.342*dust.r+.236*rent.a;
		col=mix(col,col*vec3(.38,.462,.454),ox*aged);
		col+=vec3(.379,.336,.258)*(.1*edge+.223*smoothstep(.641,.881,dust.b));
		rough=.264+aged*(.12+.223*ox);
		spec=.574;
		METALLIC=metal;
		NORMAL_MAP=vec3(.5,.5,1.);
	}
	ALBEDO=col;
	AO=shadow;
	AO_LIGHT_AFFECT=.541;
	SPECULAR=spec;
	ROUGHNESS=rough;
	EMISSION=col*light*shadow;
}
