shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx;
#include "res://shaders/estate.gdshaderinc"

uniform sampler2D patina:repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D fields:repeat_enable,filter_linear_mipmap;
uniform sampler2D brick:source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D moss:source_color,repeat_enable,filter_linear_mipmap;
uniform sampler2D signs:repeat_disable,filter_linear_mipmap_anisotropic;
uniform vec3 oxide:source_color=vec3(.409,.257,.16);
uniform vec3 porcelain:source_color=vec3(.117,.392,.423);
uniform vec3 stripe:source_color=vec3(.139,.317,.307);
uniform vec3 mark:source_color=vec3(.978,.861,.619);
uniform vec2 tile=vec2(.336);
uniform bool emblem=true;
uniform vec2 origin=vec2(.0,.0);
uniform float line_height=.903;
uniform float waterline=.487;
uniform float age=.91;
uniform float fracture=1.;
uniform bool graded=false;
uniform float wet_coat=.0;

varying vec3 wp;
varying vec3 wn;
void vertex(){
	wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	wn=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
float random01(vec2 p){
	vec3 z=fract(p.xyx*vec3(.1031,.103,.0973));
	z+=dot(z,z.yzx+33.33);
	return fract((z.x+z.y)*z.z);
}
float lum(vec3 c){
	return dot(c,vec3(.3,.59,.11));
}
float pulse(float a,float b,float t,float e){
	return smoothstep(a-e,a,t)*(1.-smoothstep(b,b+e,t));
}
void fragment(){
	vec3 n=normalize(wn);
	vec2 m=vec2(abs(n.z)>.72?wp.x:wp.z,-wp.y)-origin;
	float hgt=-m.y;
	if(graded){hgt-=.5*clamp(wp.x-24.,.0,14.);}
	vec4 gr=texture(fields,m*.154+vec2(.46,.19));
	vec4 grit=texture(fields,m*1.786);
	vec4 damage=texture(patina,m*vec2(.242,.222));
	vec4 secondary=texture(patina,m*vec2(.51,.428)+vec2(.16,.29));
	vec3 stone=texture(brick,m*.592).rgb;
	vec3 growth=texture(moss,m*1.083).rgb;
	vec2 loc=m+(damage.a-.5)*vec2(.0023,.0016)+(gr.rg-.5)*.0034;
	vec2 grid=loc/tile;
	vec2 edge=(.5-abs(fract(grid)-.5))*tile;
	float dist=min(edge.x,edge.y);
	float width=clamp(fwidth(m.x)+fwidth(m.y),.00039,.0191)*.349;
	float joint=1.-smoothstep(.0014-width,.0038+width,dist);
	float bevel=1.-smoothstep(.0012,.012,dist);
	float trim=1.-smoothstep(.002,.047,dist);
	vec2 cell=floor(grid);
	float id=random01(cell);float id2=random01(cell+.49);
	float variation=.827+.351*id;
	float mineral=lum(stone);
	float dirt=clamp(.24*damage.b+.421*gr.r+.413*secondary.g,.0,1.);
	float foot=1.-smoothstep(waterline-.093,waterline+.72+gr.a*.471,hgt);
	float slime=smoothstep(.57,.84,foot*(.324+damage.b*.419)+gr.a*.286+damage.g*.254);
	float bruises=smoothstep(.64,.84,.381*gr.r+.414*damage.b+.352*secondary.a+trim*.103);
	float splits=clamp(.96*damage.r+.317*secondary.r,.0,1.);
	float pocks=smoothstep(.701,.819,damage.g*.781+grit.r*.342+trim*.147+splits*.14+id*.027);
	float cracks=fracture*smoothstep(.1,.527,splits)*(.417+.527*gr.g);
	float missing=smoothstep(.736,.829,(.348*gr.a+.173*secondary.b+.433*id2+.13*foot)*age+(.296*damage.g-.152)+.079*cracks);
	float expose=clamp(max(missing,pocks*(.468+.43*foot)+bruises*.227),.0,1.);
	float dry=clamp(.87-foot*.49-.348*damage.b,.0,1.);
	float salt=smoothstep(.624,.832,damage.b*.332+gr.g*.372+secondary.a*.366+trim*.13);
	float undamaged=(1.-expose)*(1.-joint);
	float celadon=pulse(line_height,line_height+.156,hgt,.009);
	vec3 glaze=mix(porcelain,stripe,celadon);
	glaze*=variation*(.79+.313*gr.g+.17*damage.a);
	vec3 mortar=mix(vec3(.113,.079,.049),vec3(.357,.303,.237),.28+.47*damage.a);
	vec3 primer=mix(stone*.58,stone*oxide*2.319,damage.g*.48+gr.r*.482);
	float pigment=.0;
	if(emblem){
		vec2 art_uv=vec2((2.26-wp.z)/6.7+.5,(1.81-wp.y)/2.11+.5);
		pigment=texture(signs,art_uv).r;
		pigment*=1.-smoothstep(.72,.923,damage.g*.588+secondary.g*.561+damage.r*.23);
		glaze=mix(glaze,mark*(.812+variation*.24),pigment);
	}
	vec3 col=mix(glaze,mortar,joint);
	col=mix(col,primer,expose);
	col=mix(col,oxide*(.304+.547*mineral),bruises*.432);
	col*=1.-vec3(.263,.362,.436)*dirt*(.733+foot*.61);
	col*=1.-.78*cracks;
	col=mix(col,vec3(.564,.507,.488)*(.67+.518*gr.g),salt*.351);
	col=mix(col,growth*vec3(.841,1.123,.752)*(.723+.481*secondary.r),slime);
	float height=.003*mineral+.0004*damage.a+.00076*damage.b+.006*id;
	height-=bevel*(.0028+.0037*joint)+.00082*cracks+.0012*bruises;
	height=mix(height,-.0017+.0078*mineral-.009*missing,expose);
	height+=.0006*salt+slime*(.0008+.0082*lum(growth));
	height*=1.-smoothstep(8.,34.,-VERTEX.z);
	vec3 dx=dFdx(VERTEX),dy=dFdy(VERTEX);
	vec3 u=cross(dy,NORMAL),v=cross(NORMAL,dx);
	float det=dot(dx,u);
	vec3 slope=(u*dFdx(height)+v*dFdy(height))*sign(det)/max(1e-12,abs(det));
	NORMAL=normalize(NORMAL-slope*inversesqrt(1.+dot(slope,slope)*1.83));
	float ao=clamp(.971-.169*foot-.246*joint-.159*cracks-.247*expose,.34,.982);
	ALBEDO=col*ao;
	float sky_access=yard_ambient((INV_VIEW_MATRIX*vec4(VERTEX,1.)).xyz,mat3(INV_VIEW_MATRIX)*NORMAL);
	AO=clamp((ao)*sky_access,.0,1.);
	AO_LIGHT_AFFECT=(.84)*mix(.606,1.,min(sky_access,1.));
	ROUGHNESS=clamp(.186+.30*dry-wet_coat*(.166+.071*gr.a)+(1.-undamaged)*.255+.162*slime+.13*(damage.a-.5)+.058*id,.134,.82);
	SPECULAR=.314+.092*undamaged+.23*wet_coat;
	METALLIC=.03;
	EMISSION=col*(.036+.032*pigment);
}
