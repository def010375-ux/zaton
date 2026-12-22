shader_type spatial;
render_mode cull_disabled,diffuse_burley,specular_schlick_ggx;
#include "res://shaders/estate.gdshaderinc"
// Weathered stucco and vitreous mosaic over the two arched openings.
uniform sampler2D skin : source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D mortar : source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D tesserae : source_color,repeat_disable,filter_linear_mipmap_anisotropic;
uniform sampler2D moss_map : source_color,repeat_enable,filter_linear_mipmap;
uniform sampler2D fields : repeat_enable,filter_linear_mipmap;
uniform sampler2D patina : repeat_enable,filter_linear_mipmap;
uniform vec3 tint : source_color=vec3(.897,.839,.764);
uniform float damage=.581;
uniform float span=3.026;
uniform bool ceramic=false;
uniform bool arch_ring=true;
uniform bool icon=false;
uniform float panel=.0;
uniform float bottom=7.72;
varying vec3 wp;
varying vec3 lp;
varying vec3 norm;
varying vec3 world_n;
varying vec3 mask;
float pattern(vec2 uv){
	vec2 small=abs(fract(uv)-.5);
	vec2 border=smoothstep(vec2(.38),vec2(.487),small);
	return max(border.x,border.y);
}
void vertex(){
	wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	lp=VERTEX;
	norm=NORMAL;
	world_n=normalize(MODEL_NORMAL_MATRIX*NORMAL);
	mask=COLOR.rgb;
}
void fragment(){
	vec3 n=normalize(NORMAL)*(FRONT_FACING?1.:-1.);
	vec3 side=abs(normalize(norm));
	vec2 local=side.z>side.x?lp.xy:lp.zy;
	vec3 orientation=abs(normalize(world_n));
	vec2 proj=orientation.z>orientation.x?wp.xy:wp.zy;
	if(orientation.y>.651)proj=wp.xz;
	if(side.y>.651)local=lp.xz;
	proj.y=-proj.y;
	vec4 gr=texture(fields,proj*.1441);
	vec4 fine=texture(fields,proj*2.319);
	vec4 scale=texture(patina,proj*.267+gr.ba*.066);
	vec4 run=texture(fields,proj*vec2(.649,.157));
	vec4 tiny=texture(fields,proj*5.31);
	vec2 offset=(gr.rg-.5)*.064;
	vec3 coarse=texture(mortar,proj*.587+offset).rgb;
	vec3 paint=texture(skin,proj/span+offset*.452).rgb;
	vec3 peel=texture(skin,proj*vec2(-.523,.614)/span+offset).rgb;
	vec3 damp=texture(moss_map,proj*.687).rgb;
	float base=1.-smoothstep(.6,3.126,wp.y-bottom-.63*gr.r);
	float relief=clamp(.321*scale.a+.32*scale.g+.493*gr.b+.281*fine.r,.0,1.3);
	float eroded=smoothstep(.706,.819,relief+.074*mask.r+.073*base);
	float hole=smoothstep(.537,.837,scale.g+.182*gr.a+.093*base);
	float stain=smoothstep(.526,.96,run.b*.626+.529*run.a+.149*gr.r+.133*base-.041);
	float wet=clamp(.141+.43*stain+.46*base+.18*gr.g,.0,1.);
	float wear=clamp((.351*mask.r+.367*eroded+.354*hole+.177*base+.381*stain)*damage,.0,1.);
	vec3 shell=mix(paint,peel,.141+.643*smoothstep(.33,.747,gr.b));
	vec3 col=mix(shell*tint,coarse*vec3(.832,.811,.708),wear);
	float mosaic=.0;
	float grout=.0;
	float cloud=1.-smoothstep(.0,.194,shell.g);
	float blemish=clamp(.486*hole+eroded*.422+.338*cloud,.0,1.);
	float h=.017*shell.g+.011*coarse.g-.008*blemish;
	if(ceramic||icon){
		vec3 glaze;
		if(icon){
			vec2 scan=vec2(.006+.488*UV.x+.5*panel,.002+.995*UV.y);
			glaze=texture(tesserae,scan).rgb;
			grout=1.-smoothstep(.016,.054,glaze.g+.18*glaze.r);
			float edge=min(min(UV.x,1.-UV.x),min(UV.y,1.-UV.y)*4.);
			float broken=smoothstep(.852,.943,relief+.397*(1.-smoothstep(.0,.184,edge))+.141*base);
			float cracks=smoothstep(.817,.9,scale.g*.632+scale.b*.539+.184*gr.g);
			mosaic=1.-max(broken,.791*cracks);
			glaze*=.827+.233*fine.g;
		}else{
			vec2 m=local;
			if(arch_ring){
				vec2 delta=vec2(abs(lp.x),max(.0,lp.y-3.176));
				float curve=atan(delta.y,max(.001,delta.x))*2.91;
				m=vec2(curve+min(.0,lp.y-3.176),length(delta));
				if(abs(norm.z)<.43)m.y=lp.z;
			}
			vec2 units=m*vec2(8.783,9.111);
			float toss=fract(52.982*fract(dot(floor(units),vec2(.06711,.005837))));
			grout=.807*pattern(units);
			glaze=tint*(.641+.784*toss)*(.814+.586*shell.g);
			glaze=mix(glaze,coarse*.43,grout);
			mosaic=1.-smoothstep(.917,1.048,relief+.076*base+toss*.043);
		}
		float under=clamp(.678+.359*eroded-.286*hole,.0,1.);
		col=mix(coarse*vec3(.763,.564,.341)*under,glaze,mosaic);
		col=mix(col,shell*.569,.144*wear);
		h=.017*coarse.r*(1.-mosaic)+(.009+.0016*glaze.r+.004*glaze.g-grout*.006)*mosaic;
	}
	col*=1.-stain*vec3(.221,.231,.273)-.162*wet;
	col=mix(col,damp*vec3(.471,.559,.314),clamp(.346*base*wear+.134*eroded,.0,.396));
	col*=.923+.128*fine.b;
	float ao=icon?1.:clamp(mask.g,.23,1.);
	vec3 a=dFdx(VERTEX);
	vec3 b=dFdy(VERTEX);
	vec3 u=cross(b,n);
	vec3 v=cross(n,a);
	float det=dot(a,u);
	vec3 slope=(u*dFdx(h)+v*dFdy(h))*sign(det)/max(1e-8,abs(det));
	vec3 bump=slope*inversesqrt(1.+dot(slope,slope)*1.227);
	NORMAL=normalize(n-bump*(1.-smoothstep(24.,62.,length(VERTEX))));
	float inside=1.-smoothstep(3.147,5.067,abs(wp.z+125.413));
	inside*=1.-smoothstep(2.692,3.126,abs(wp.x-30.725));
	float floorline=1.-smoothstep(.42,1.83,wp.y-bottom);
	ao*=1.-inside*(.42+.163*floorline);
	ALBEDO=col*(.413+.612*ao);
	ROUGHNESS=clamp(.862+.173*(tiny.b-.5)-.189*wet-.424*mosaic*(1.-grout),.163,.95);
	float sky_access=yard_ambient((INV_VIEW_MATRIX*vec4(VERTEX,1.)).xyz,mat3(INV_VIEW_MATRIX)*NORMAL);
	AO=clamp((ao)*sky_access,.0,1.);
	AO_LIGHT_AFFECT=(.554)*mix(.606,1.,min(sky_access,1.));
	SPECULAR=.242+.244*mosaic;
	EMISSION=col*(icon?.143:.071);
}
