shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx,cull_disabled;
uniform sampler2D albedo_map:source_color,repeat_disable,filter_linear_mipmap_anisotropic;
uniform sampler2D fields:repeat_enable,filter_linear_mipmap;
uniform int tissue=0;
uniform vec3 diffuse:source_color=vec3(.764,.476,.34);
uniform float glow=.037;
uniform mat4 beneath_chin=mat4(1.0);
varying vec3 local;
void vertex(){local=VERTEX;}
void fragment(){
	vec4 noise=texture(fields,UV*9.11);
	vec4 detail=texture(fields,UV*3.1);
	vec3 skin=texture(albedo_map,UV).rgb;
	vec3 scatter=vec3(.981,.341,.219);
	float gloss=.549+.106*detail.x+.094*noise.a;
	vec3 col=diffuse;
	float cover=COLOR.g;
	if(tissue==0){
		vec3 fallback=diffuse*(.827+.273*detail.x+.121*noise.r);
		float edge=smoothstep(.04,.846,COLOR.r);
		col=mix(fallback,skin,edge);
		col*=.933+.093*noise.g+.057*detail.b;
		gloss-=.192*COLOR.b;
		float scalp=smoothstep(.016,.052,local.y+.008*abs(local.x)*13.);
		float temple=smoothstep(.047,.071,abs(local.x))*smoothstep(-.041,.023,local.y);
		float chin=(1.-smoothstep(-.106,-.066,local.y))*(1.-smoothstep(.056,.095,local.z));
		cover*=1.-.536*max(max(scalp,temple),chin);
		col*=.437+.563*cover;
		col=mix(diffuse*vec3(.771,.469,.38),col,clamp(.24+1.31*COLOR.r,.0,1.));
		float pores=(noise.g-.5)*.0038+(detail.x-.5)*.0131;
		vec3 n=normalize(NORMAL);
		NORMAL=normalize(n+vec3(pores,(noise.r-.5)*.024,.0));
	}else if(tissue==1){
		gloss=.381;
		col=diffuse*(.668+.241*noise.g);
	}else if(tissue==2){
		gloss=.226;
		cover=.731;
	}else if(tissue==3){
		gloss=.415;
		cover=.435;
	}else if(tissue==4){
		gloss=.414;
		cover=COLOR.g;
		col*=.287+.745*cover;
		col*=vec3(.92,.948,.999);
	}else if(tissue==8){
		gloss=.381;
		col=mix(diffuse*vec3(.959,.829,.764),diffuse*vec3(1.09,1.271,1.33),COLOR.b);
		col*=.467+.623*cover+.084*noise.g;
	}else if(tissue==7){
		gloss=.636;
		col*=vec3(1.,.989,.93)*(.231+.649*cover+.138*noise.r+.146*detail.g);
		col=mix(col,col*vec3(1.05,.826,.784),COLOR.r);
		// Move the soft contact shadow with the jaw. The scarf and throat
		// are skinned to the chest, neck and head with different weights.
		vec3 jaw=(beneath_chin*vec4(local,1.)).xyz;
		float shade=1.-smoothstep(.774,1.644,length((jaw-vec3(.0,-.077,.038))*vec3(16.,13.1,13.3)));
		cover*=1.-.53*shade;
		col*=mix(vec3(1.),vec3(.536,.423,.389),shade);
		col*=1.+shade*(.239*(detail.r-.5)+.146*(noise.a-.5));
		gloss+=.082*shade;
		BACKLIGHT=scatter*col*.138;
	}else if(tissue==6){
		gloss=.636;
		col*=vec3(1.,.93,.864)*(.354+.482*cover+.16*noise.g);
		col=mix(col,col*vec3(.641,.361,.396),COLOR.b);
		BACKLIGHT=scatter*col*.26;
	}else{
		gloss=.839;
	}
	ALBEDO=col;
	ROUGHNESS=gloss;
	SPECULAR=tissue==5?.153:.312;
	AO=cover;
	AO_LIGHT_AFFECT=.38;
	EMISSION=col*glow*cover;
	if(tissue<=2){
		BACKLIGHT=scatter*col*.222;
		RIM=.078;
		RIM_TINT=.72;
	}
}
