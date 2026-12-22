shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx;
#include "res://shaders/estate.gdshaderinc"

// Precast facade panel. The window opening and the deep perimeter gasket
// are in the mesh. Rain, erosion and chunks of missing tile cross the seams.
uniform sampler2D render_coat : source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D cement : source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D moss : source_color,repeat_enable,filter_linear_mipmap;
uniform sampler2D damage : repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D fields : repeat_enable,filter_linear_mipmap;
uniform vec3 tint : source_color=vec3(1.);
uniform vec3 tile : source_color=vec3(.11,.33,.32);
uniform bool glazed=false;
uniform bool liner=false;
uniform float foot=7.72;

varying vec3 place;
varying vec3 surface;
varying vec3 outline;
varying vec2 drift;
varying vec2 pos;
varying float id;

float hash(vec2 p) {
	vec3 u=fract(vec3(p.xyx)*vec3(.13861,.10163,.13657));
	u+=dot(u,u.yzx+23.757);
	return fract((u.x+u.y)*u.z);
}
float luma(vec3 x){return dot(x,vec3(.24,.62,.14));}

void vertex(){
	vec3 w=MODEL_MATRIX[3].xyz;
	place=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	// Place detail maps in the panel's own coordinate system, rotated for
	// the undersides of reveals. Continuous runoff uses world coordinates.
	surface=VERTEX;
	outline=COLOR.rgb;
	id=hash(vec2(w.x+.38*w.y,w.z-w.x*.542));
	drift=vec2(hash(w.zx+.246*w.y),id);
	pos=vec2(VERTEX.x+VERTEX.z*.481,-VERTEX.y+VERTEX.z*.941);
}

void fragment(){
	vec2 v=pos/3.83+drift*.763;
	vec2 drain=vec2(place.x+place.z,-place.y);
	vec4 weather=texture(damage,drain*.219+vec2(.153,.728));
	vec4 dirt=texture(fields,drain*.136+vec2(.453,.434));
	vec4 wear=texture(damage,v*1.711);
	vec3 sand=texture(render_coat,v).rgb;
	vec3 bone=texture(cement,v*2.013).rgb;
	vec3 green=texture(moss,drain*.417).rgb;
	vec4 grains=texture(fields,v*3.122);
	float from_soil=place.y-foot;
	float plinth=1.-smoothstep(.648,.666,from_soil);
	float lip=min(1.605-abs(surface.x),min(surface.y,3.04-surface.y));
	float seam=1.-smoothstep(.0,.089+.166*wear.g,lip);
	float dark=pow(max(.0,1.-weather.b),2.)+.568*pow(max(.0,1.-wear.b),2.);
	float runoff=smoothstep(.372,.75,weather.b-.491*wear.g+.25*dirt.r+seam*.292);
	float scale=mix(.81,1.193,id);
	float split=weather.r*.87+wear.r*.43+outline.r*.158;
	float scar=smoothstep(.768,.902,(1.-wear.g)*.566+dirt.r*.285+weather.a*.399+split*.4+seam*.217);
	vec3 col=mix(sand*vec3(1.081,1.042,1.028)*scale,bone*vec3(.491,.439,.394),scar)*tint;
	col*=.81+grains.g*.359;
	float relief=luma(sand)*.012+luma(bone)*.0035+wear.a*.0024-scar*.007;
	float rough=.723;
	if (glazed) {
		vec2 repeat=vec2(32.,30.);
		vec2 coord=(pos+vec2(1.605,.0))*repeat/vec2(3.21,3.04);
		vec2 idx=floor(coord);
		float t=hash(idx+drift);
		float u=hash(idx.yx+17.741);
		vec2 distance_to_grout=.5-abs(fract(coord)-.5);
		float w=min(distance_to_grout.x,distance_to_grout.y);
		float slope=clamp(.53*max(fwidth(coord.x),fwidth(coord.y)),.002,.494);
		float faience=smoothstep(.036-slope,.036+slope,w+.011*(wear.g-.5));
		float far_grid=smoothstep(.19,.492,slope);
		faience=mix(faience,.867,far_grid);
		float loss=weather.a*.25+wear.g*.263+weather.b*.186+dirt.r*.438+u*.181+split*.217+seam*.08;
		float blind=smoothstep(.822,.873,loss);
		float band=float(surface.y<.866);
		float all_over=step(.351,hash(floor(MODEL_MATRIX[3].xz*7.)));
		float glaze=max(all_over,band)*(1.-blind)*(1.-plinth);
		vec3 dye=mix(tile,tile*vec3(.681,1.,1.24),u)*(.732+t*.544+wear.a*.227);
		dye*=.531+1.178*luma(sand);
		col=mix(col,mix(bone*.843,dye,faience),glaze);
		float curve=smoothstep(.027,.124,w);
		relief=mix(relief,(.009*faience+.00147*curve+.00083*t+.00047*grains.g),glaze);
		rough=mix(rough,.227+.176*u,glaze*faience);
	}
	float green_up=max(.0,1.-smoothstep(-.13,.887,from_soil));
	float mossy=smoothstep(.691,.958,green_up*.496+weather.b*.31+wear.g*.239+dirt.a*.248+seam*.111);
	col*=mix(vec3(1.),vec3(.282,.299,.305),plinth);
	col*=max(vec3(.147),vec3(1.)-min(1.,dark)*vec3(.497,.462,.428)-runoff*vec3(.178,.26,.302));
	col=mix(col,green*vec3(.986,1.09,.835),mossy*.96);
	col*=1.-min(1.,split)*.793;
	float ao=clamp(outline.g*(1.-seam*.134)*(1.-green_up*.452),.08,1.);
	if (liner) {
		col*=.689;
		ao*=.827;
	}
	relief-=split*.01;
	relief+=green_up*grains.g*.004;
	vec3 a=dFdx(VERTEX);
	vec3 b=dFdy(VERTEX);
	vec3 m=cross(b,NORMAL);
	vec3 n=cross(NORMAL,a);
	float det=dot(a,m);
	vec3 slope=(dFdx(relief)*m+dFdy(relief)*n)*sign(det)/max(1e-12,abs(det));
	NORMAL=normalize(NORMAL-slope*inversesqrt(1.+dot(slope,slope)*1.411));
	ALBEDO=clamp(col*(.37+.65*ao),vec3(.001),vec3(.91));
	float sky_access=yard_ambient((INV_VIEW_MATRIX*vec4(VERTEX,1.)).xyz,mat3(INV_VIEW_MATRIX)*NORMAL);
	AO=clamp((ao)*sky_access,.0,1.);
	AO_LIGHT_AFFECT=(.853)*mix(.606,1.,min(sky_access,1.));
	ROUGHNESS=clamp(rough+.273*(.45-grains.g)-.23*dark-.193*runoff,.167,.91);
	SPECULAR=.373;
}
