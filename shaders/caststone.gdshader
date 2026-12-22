shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx;
#include "res://shaders/estate.gdshaderinc"

// Chipped terrazzo. Vertex channels store edge polish, AO and casting batch.
uniform sampler2D base_map : source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D patina : repeat_enable,filter_linear_mipmap;
uniform sampler2D fields : repeat_enable,filter_linear_mipmap_anisotropic;
uniform vec3 tint : source_color=vec3(.86,.826,.744);
uniform float wetness=1.;
uniform float skylight=1.;
varying vec3 wp;
varying vec3 wn;
varying vec3 channels;

void vertex(){
	wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	wn=normalize(MODEL_NORMAL_MATRIX*NORMAL);
	channels=COLOR.rgb;
}
float lum(vec3 c){return dot(c,vec3(.299,.587,.114));}
void fragment(){
	vec3 n=normalize(wn);
	vec2 m=vec2(wp.z,wp.x+wp.y);
	float polish=channels.r;
	float occlusion=channels.g;
	vec4 gr=texture(fields,.416*m);
	vec4 small=texture(fields,3.717*m);
	vec4 pat=texture(patina,.576*m);
	vec3 stone=texture(base_map,m*1.782+vec2(.34,.26)).rgb;
	float scale=lum(stone);
	float distance_to_wall=1.943-abs(wp.z+39.);
	float edge=1.-smoothstep(.0,.377,distance_to_wall);
	float streak=texture(fields,m*vec2(.751,.078)).a;
	float tread=clamp(smoothstep(.22,.91,n.y),.0,1.);
	float fracture=smoothstep(.12,.67,pat.r);
	float pore=smoothstep(.77,.935,small.g*.74+pat.a*.32+pat.g*.11);
	float exposed=clamp(.17+polish*.743+scale*.29-.32*edge,.0,1.);
	float slime=clamp(edge*(.17+.627*gr.a)+.25*streak,.0,1.);
	float moisture=wetness*smoothstep(.42,.662,.478*streak+.413*gr.g+.116*small.r+.264*edge+.211*tread+.121*polish);
	float calcite=smoothstep(.72,.867,pat.g*.452+small.r*.414+.295*gr.r);
	float band=(1.-smoothstep(1.11,1.767,abs(wp.z+39.)))*(.36+.711*gr.a);
	vec3 col=stone*tint*(.58+.561*channels.b+.184*gr.r);
	col*=.624+.314*occlusion+.184*exposed;
	col*=1.-.41*moisture;
	col*=1.-.52*fracture-.39*pore;
	col*=1.-slime*vec3(.612,.482,.49);
	col=mix(col,vec3(.371,.316,.242),calcite*.55);
	col*=.72+.28*tread;
	float height=.00152*small.g+.00451*scale-.0028*fracture+.0007*calcite-.0018*pore+.00067*pat.b;
	height*=1.-.57*moisture;
	vec3 dx=dFdx(VERTEX),dy=dFdy(VERTEX);
	vec3 u=cross(dy,NORMAL),v=cross(NORMAL,dx);
	float det=dot(dx,u);
	vec3 slope=(u*dFdx(height)+v*dFdy(height))*sign(det)/max(1e-12,abs(det));
	NORMAL=normalize(NORMAL-slope*inversesqrt(1.+dot(slope,slope)*1.23));
	float ao=clamp((1.-edge*.411-.23*fracture)*occlusion+.037,.23,1.);
	ALBEDO=col*ao;
	float sky_access=yard_ambient((INV_VIEW_MATRIX*vec4(VERTEX,1.)).xyz,mat3(INV_VIEW_MATRIX)*NORMAL);
	AO=clamp((ao)*sky_access,.0,1.);
	AO_LIGHT_AFFECT=(.84)*mix(.606,1.,min(sky_access,1.));
	ROUGHNESS=clamp(.583-.236*exposed+.105*(1.-gr.r)-.323*moisture+.127*edge,.153,.85);
	SPECULAR=.32+.212*moisture;
	METALLIC=.013;
	// Narrow reflections of the daylight aperture in patches of rainwater.
	vec3 dir=normalize(CAMERA_POSITION_WORLD-wp);
	vec3 rough_normal=normalize((INV_VIEW_MATRIX*vec4(NORMAL,.0)).xyz);
	vec3 ray=reflect(-dir,rough_normal);
	vec3 aim=normalize(vec3(39.56,10.503,-38.751)-wp);
	vec3 miss=ray-aim;
	float spot=exp(-19.*miss.y*miss.y-8.*miss.z*miss.z)*smoothstep(.01,.62,ray.x);
	float pool=moisture*(.012+.99*spot)*smoothstep(23.83,33.168,wp.x)*tread;
	float rim=polish*band*smoothstep(24.,36.,wp.x)*(.55+.78*small.a);
	EMISSION=col*.048+vec3(1.,.616,.281)*skylight*(pool*.759+rim*.245);
}
