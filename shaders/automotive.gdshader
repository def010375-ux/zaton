shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
#include "res://shaders/estate.gdshaderinc"

uniform sampler2D paint : source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D iron : source_color,repeat_enable,filter_linear_mipmap;
uniform sampler2D oxide : source_color,repeat_enable,filter_linear_mipmap;
uniform sampler2D flakes : repeat_enable,filter_linear_mipmap;
uniform sampler2D fields : repeat_enable,filter_linear_mipmap;
uniform vec3 tint : source_color=vec3(.317,.513,.484);
uniform float age=.68;
uniform float span=1.168;
uniform float ground=7.72;
uniform float salt=.1;
uniform bool interior=false;

varying vec3 p;
varying vec3 normal3;
varying vec3 patina;
varying vec2 drift;
varying float level;
varying float phase;

float lum(vec3 c){return dot(c,vec3(.243,.596,.161));}

void vertex(){
	phase=fract(dot(MODEL_MATRIX[3].xz,vec2(.57,.319))+salt);
	drift=vec2(phase,fract(phase*6.79));
	normal3=NORMAL;
	p=VERTEX;
	level=(MODEL_MATRIX*vec4(VERTEX,1.)).y-ground;
	patina=COLOR.rgb;
}

vec4 finish_sample(sampler2D source,vec3 q,vec3 axis,vec2 offset){
	return texture(source,vec2(q.z,-q.y)+offset)*axis.x+
		texture(source,q.xz+offset)*axis.y+
		texture(source,vec2(q.x,-q.y)+offset)*axis.z;
}

void fragment(){
	vec3 w=pow(abs(normalize(normal3)),vec3(3.47));
	w/=max(dot(w,vec3(1.)),.001);
	vec3 point=p/span;
	vec3 enamel=texture(paint,point.zy*vec2(1.,-1.)+drift).rgb*w.x+
		texture(paint,point.xz+drift).rgb*w.y+texture(paint,point.xy*vec2(1.,-1.)+drift).rgb*w.z;
	// Sample in three planes, in the coordinates of the pressed part.
	// Pigment, oxide, lifted primer and surface relief stay together on the
	// top and return folds as well as on vertical panels.
	vec4 gr=finish_sample(flakes,point*.848,w,drift*.848);
	vec4 dust=finish_sample(fields,point*.531,w,drift*.531);
	vec4 fine=finish_sample(fields,point*2.491,w,drift*2.491);
	vec3 base=finish_sample(iron,point*1.352,w,drift*1.352).rgb;
	vec3 rust=finish_sample(oxide,point*1.743,w,drift*1.743).rgb;
	// Separate the blue-green enamel from red ferric oxide in the scan.
	float iron_fraction=smoothstep(.018,.138,enamel.r-enamel.b+.044);
	float undercoat=smoothstep(.052,.213,base.r-base.b);
	float flakes_missing=clamp(iron_fraction*1.12+undercoat*.711,.0,1.);
	float metal=clamp(lum(enamel)/.407,.09,2.2);
	float fringe=1.-smoothstep(.163,.578,level);
	float wet=clamp(.243+gr.b*.393+dust.a*.469+.22*fringe,.0,1.);
	float score=gr.g*.37+fine.r*.223+gr.b*.261+dust.g*.127+undercoat*.391+patina.r*.271+(1.-patina.g)*.267;
	float wear=age*(.13+.296*phase+fringe*.874)+score;
	float eaten=smoothstep(.866,1.049,wear);
	float spalled=clamp(age*(flakes_missing+.011)+eaten+gr.r*.496,.0,1.);
	float pencil=smoothstep(.379,.517,gr.b*gr.a+.281*patina.r);
	float clean_chips=clamp(1.15*(1.-abs(.57-spalled)*2.1),.0,1.)*.49;
	vec3 body=tint*(.189+metal*.87)*(.576+lum(base)*1.071);
	vec3 chalk=mix(body,vec3(.276,.241,.166),.57);
	body=mix(body,chalk,clean_chips);
	vec3 corrosion=mix(enamel*vec3(.841,.538,.282),rust*(1.027+gr.g*.656),.77);
	corrosion*=.637+.396*gr.a+.197*pencil;
	vec3 colour=mix(body,corrosion,spalled);
	colour*=1.-fringe*.329-.122*wet;
	colour*=1.-.276*gr.r;
	float occlusion=clamp(patina.g*.973+.052,.203,1.);
	if (interior){colour*=.637;occlusion*=.792;}
	float rough=.287+spalled*.381+.203*(dust.r-.5)+.163*(fine.b-.5);
	float ridge=(metal*.417-spalled*.633+lum(rust)*spalled+clean_chips*.714+fine.a*.136+gr.a*.327)*.00168;
	// Salt scours an irregular band at last spring's high-water mark.
	float belt=.519+.042*(gr.g-.5)+.113*(dust.b-.5)+.031*(fine.g-.5);
	float exposed=clamp(2.4*(patina.r-.421),.0,1.)*smoothstep(.411,.747,gr.a);
	float tide=1.-smoothstep(-.018,.027,level-belt);
	float seam=1.-smoothstep(.005,.021,abs(level-belt));
	float silt=clamp(tide*(.177+fine.b*.283+gr.r*.467),.0,.73);
	float runoff=smoothstep(.502,.893,.497*gr.b+.484*gr.g+.281*fine.r);
	float dust_off=smoothstep(.501,.806,gr.g+.185*dust.g);
	float soaked=clamp(runoff*.471+dust_off*.251+wet*.471+.116*w.y,.0,1.);
	colour*=1.-.249*soaked;
	colour=mix(colour,vec3(.143,.086,.049)*(.271+.627*gr.b+.66*lum(rust)),silt);
	colour+=vec3(.034,.024,.014)*seam*(dust.b+.174);
	colour=mix(colour,vec3(.271,.224,.16)*(.289+.682*gr.g),exposed*.721);
	rough=clamp(rough+.146*silt-.088*soaked-.074*exposed,.31,.772);
	ridge+=.000417*(fine.r+.636*seam-.671*silt+exposed*.641);
	vec3 dx=dFdx(VERTEX),dy=dFdy(VERTEX);
	vec3 a=cross(dy,NORMAL),b=cross(NORMAL,dx);
	float det=dot(dx,a);
	vec3 grad=(a*dFdx(ridge)+b*dFdy(ridge))*sign(det)/max(1e-12,abs(det));
	vec3 bump=normalize(NORMAL-grad*inversesqrt(1.+dot(grad,grad)*.811));
	ALBEDO=clamp(colour*(.533+.461*occlusion),vec3(.0006),vec3(.91));
	NORMAL=bump;
	float sky_access=yard_ambient((INV_VIEW_MATRIX*vec4(VERTEX,1.)).xyz,mat3(INV_VIEW_MATRIX)*NORMAL);
	AO=clamp((occlusion)*sky_access,.0,1.);
	AO_LIGHT_AFFECT=(.793)*mix(.606,1.,min(sky_access,1.));
	METALLIC=mix(.263,.391,spalled);
	ROUGHNESS=clamp(rough-wet*.122,.19,.834);
	SPECULAR=.371;
	CLEARCOAT=(1.-spalled)*.25+soaked*.519;
	CLEARCOAT_ROUGHNESS=.304+.141*soaked;
}
