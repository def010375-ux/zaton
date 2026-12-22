shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx;
#include "res://shaders/estate.gdshaderinc"

uniform sampler2D finish_map : source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D corrosion : source_color,repeat_enable,filter_linear_mipmap;
uniform sampler2D fields : repeat_enable,filter_linear_mipmap;
uniform vec3 tint : source_color;
uniform vec3 edge_metal : source_color=vec3(.62,.54,.42);
uniform float rough=.431;
uniform float metal=.34;
uniform float grain=1.;
uniform float rust=.41;
uniform float edge_wear=.78;
uniform float span=1.2;
uniform float relief=.0012;
uniform float gloss=.13;
uniform float luma=.32;
uniform float lit=0.;
uniform bool painted=true;
uniform bool soot=false;
uniform bool world_space=false;
uniform bool floor_grating=false;
uniform sampler2D water_view : source_color,filter_linear,repeat_disable;
uniform int lit_count=0;
uniform vec3 fixtures[5];
uniform float film_strength=.94;
uniform float break_up=.0;

varying vec3 p;
varying vec3 n;
varying vec3 patina;
varying vec2 drift;

void vertex(){
	vec3 world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	p=world_space?world:VERTEX;
	n=world_space?normalize(MODEL_NORMAL_MATRIX*NORMAL):NORMAL;
	patina=COLOR.rgb;
	drift=break_up*fract(MODEL_MATRIX[3].xz*vec2(.2319,.1865));
}
float lum(vec3 c){
	return dot(c,vec3(.30,.59,.11));
}
void fragment(){
	vec3 weights=pow(abs(normalize(n)),vec3(6.));
	weights/=max(.001,dot(vec3(1.),weights));
	vec3 q=(p+vec3(drift.x,.096*drift.y,drift.y))/span;
	vec2 x=vec2(q.z,-q.y);
	vec2 y=q.xz;
	vec2 z=vec2(q.x,-q.y);
	vec2 t=vec2(q.x+q.z,-q.y+.12*(q.x-q.z));
	vec3 finish=texture(finish_map,x).rgb*weights.x+texture(finish_map,y).rgb*weights.y+texture(finish_map,z).rgb*weights.z;
	vec3 scale_color=texture(corrosion,t*2.091).rgb;
	vec4 gr=texture(fields,t*.701);
	vec4 fine=texture(fields,t*4.793+vec2(.177,.6));
	float drips=texture(fields,t*vec2(1.89,.219)).a;
	float wet=gloss*(.29+gr.r*.64+drips*.264);
	float brightness=clamp(lum(finish)/luma,.083,3.8);
	vec3 base=tint*mix(1.,brightness,grain);
	float edge=clamp(patina.r*edge_wear*(.579+gr.g*.53+fine.a*.51),.0,1.);
	float oxidised=painted?smoothstep(.04,.211,finish.r-finish.b):smoothstep(.704,.86,gr.g+.285*fine.g);
	float pits=clamp(.19+fine.a*.64+gr.r*.28+fine.b*.32,0.,1.);
	float scraped=smoothstep(.59,.83,edge+gr.r*.23+fine.b*.209);
	float exposure=clamp((1.-patina.g)*.79+.237*drips+.376*pits+.37*edge,.0,1.);
	float eroded=clamp(rust*(oxidised*1.065+smoothstep(.738,.96,exposure)*.936+edge*.38),.0,1.);
	float soil=clamp((1.-patina.g)*.634+(1.-drips)*.442+(1.-gr.r)*.237,.0,1.);
	vec3 coat=mix(base,scale_color*(1.3+.64*gr.g),eroded);
	coat=mix(coat,edge_metal*(.38+.63*brightness+.43*fine.g),scraped*(.61+.28*gr.a));
	coat*=1.-soil*vec3(.31,.41,.523);
	coat*=.881+gr.g*.29-wet*.148;
	if(soot){coat*=.24+.742*gr.g;}
	float height=relief*(brightness*.32+fine.r*.18+gr.g*.08-eroded*.427+lum(scale_color)*eroded*.66+scraped*.071);
	vec3 dx=dFdx(VERTEX),dy=dFdy(VERTEX);
	vec3 u=cross(dy,NORMAL),v=cross(NORMAL,dx);
	float det=dot(dx,u);
	vec3 slope=(u*dFdx(height)+v*dFdy(height))*sign(det)/max(1e-12,abs(det));
	vec3 bump=normalize(NORMAL-slope*inversesqrt(1.+dot(slope,slope)*.75));
	float rim=pow(clamp(1.-dot(bump,VIEW),0.,1.),4.);
	float ao=clamp(patina.g*.972+.093,.24,1.);
	NORMAL=bump;
	float sky_access=yard_ambient((INV_VIEW_MATRIX*vec4(VERTEX,1.)).xyz,mat3(INV_VIEW_MATRIX)*NORMAL);
	AO=clamp((ao)*sky_access,.0,1.);
	AO_LIGHT_AFFECT=(.7)*mix(.606,1.,min(sky_access,1.));
	ALBEDO=clamp(coat*(.336+ao*.693),vec3(.0006),vec3(.91));
	ROUGHNESS=clamp(rough+.183*eroded-.091*scraped+(.5-gr.r)*.164+(.5-fine.g)*.155-wet*.246,.144,.92);
	METALLIC=clamp(mix(metal,.173,eroded)+scraped*.33,.0,.88);
	SPECULAR=.446;
	EMISSION=lit*tint*(.726+fine.g*.52)+ao*vec3(.027,.032,.044)*rim*(metal+.26);
	if (floor_grating){
		// Water collects on the horizontal faces of the slats. A smeared
		// reflection along the runoff channels keeps the grating readable.
		vec3 view_dir=normalize(CAMERA_POSITION_WORLD-p);
		float edge_lit=smoothstep(.1,.94,n.y);
		float film=smoothstep(.24,.62,gr.r*.386+gr.b*.338+fine.g*.29);
		vec3 rippled=normalize(vec3(.067*(fine.b-.5),1.,.139*(gr.g-.5)));
		vec3 reflected=reflect(-view_dir,rippled);
		vec2 uv=vec2(SCREEN_UV.x,1.-SCREEN_UV.y)+rippled.xz*.264;
		vec3 mirrored=texture(water_view,uv).rgb;
		float grazing=pow(1.-clamp(view_dir.y,.0,1.),2.);
		float streak=0.;
		for(int j=0;j<5;j++){
			if (j>=lit_count){break;}
			vec3 delta=fixtures[j]-p;
			vec3 l=normalize(delta);
			vec3 axis=normalize(view_dir+l);
			float longitudinal=axis.z+rippled.z;
			float width=axis.x+rippled.x;
			float d=3.*longitudinal*longitudinal+42.*width*width;
			streak+=exp(-d)*(.164+2.42*exp(-d*5.))*(.245+.91*fine.r);
		}
		float coat_weight=clamp(.24+film*.634,.0,.88)*edge_lit;
		ROUGHNESS=mix(ROUGHNESS,.118,coat_weight);
		ALBEDO*=1.-.39*film;
		EMISSION+=film_strength*coat_weight*(mirrored*(.35+.66*grazing)+vec3(.58,.959,.942)*streak);
	}
}
