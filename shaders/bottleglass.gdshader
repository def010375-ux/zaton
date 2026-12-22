shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
#include "res://shaders/estate.gdshaderinc"

uniform sampler2D patina : repeat_enable,filter_linear_mipmap;
uniform sampler2D fields : repeat_enable,filter_linear_mipmap;
uniform vec3 pigment : source_color=vec3(.105,.142,.137);
varying vec2 pane_uv;
varying vec3 world;
varying float id;
varying float occlusion;

void vertex(){
	vec3 w=MODEL_MATRIX[3].xyz;
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	id=fract(w.y*.0973+w.x*.327+w.z*.661);
	pane_uv=vec2(VERTEX.x+VERTEX.z,-VERTEX.y)+vec2(id,fract(w.y*.277));
	occlusion=COLOR.g;
}
void fragment(){
	vec4 e=texture(patina,pane_uv*.678);
	vec4 gr=texture(fields,pane_uv*1.173);
	float film=smoothstep(.219,.742,gr.g*.4+e.g*.27+e.b*.43);
	float breakage=e.r*smoothstep(.372,.764,e.a+.243*gr.a);
	float chalk=smoothstep(.462,.89,e.g*.34+e.b*.627+gr.g*.134);
	vec3 wrinkled=normalize(NORMAL+vec3(e.g-.5,e.a-.5,e.b-.5)*.046+vec3(gr.g-.5,gr.r-.5,.0)*.021);
	vec3 refl=(INV_VIEW_MATRIX*vec4(reflect(-VIEW,wrinkled),0.)).xyz;
	float fresnel=pow(1.-clamp(abs(dot(VIEW,wrinkled)),.0,1.),3.);
	float high=smoothstep(-.171,.53,refl.y+id*.154);
	float sky=high*(.43+.64*id);
	float haze=film*.634+.164*gr.r;
	vec3 milky=vec3(.216,.232,.235);
	ALBEDO=mix(pigment*(.329+id*.526)*(.625+e.b*.864),milky,clamp(chalk*.268+breakage,.0,.816));
	NORMAL=wrinkled;
	float sky_access=yard_ambient((INV_VIEW_MATRIX*vec4(VERTEX,1.)).xyz,mat3(INV_VIEW_MATRIX)*NORMAL);
	AO=clamp((occlusion)*mix(1.,sky_access,.73),.0,1.);
	AO_LIGHT_AFFECT=(.11)*mix(.606,1.,min(sky_access,1.));
	EMISSION=vec3(.048,.059,.068)*sky*(.299+.58*fresnel+.678*haze);
	ROUGHNESS=.116+chalk*.214+haze*.084;
	METALLIC=.333+.316*film;
	SPECULAR=.363+.286*fresnel;
}
