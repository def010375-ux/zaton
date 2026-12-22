shader_type spatial;
render_mode cull_disabled,diffuse_lambert;
#include "res://shaders/wind.gdshaderinc"
uniform vec3 pigment:source_color=vec3(.217,.158,.121);
uniform bool fruit=false;
uniform vec3 sunlight=vec3(.316,.324,-.84);
varying float shade;
varying vec3 wp;
void vertex(){
	wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	VERTEX+=inverse(mat3(MODEL_MATRIX))*flexion(wp,COLOR.rgb,.0);
	shade=COLOR.g;
}
void fragment(){
	float mottled=.83+.21*cos(UV.y*21.467+UV.x*.77);
	float light=.03+.337*pow(max(.0,dot(normalize(wp-CAMERA_POSITION_WORLD),sunlight)),4.);
	vec3 colour=pigment*shade*mottled;
	if(fruit)colour*=mix(vec3(1.,.51,.67),vec3(1.09,1.63,.88),UV2.y);
	ALBEDO=colour;
	AO=shade;
	AO_LIGHT_AFFECT=.461;
	ROUGHNESS=fruit?.394:.815;
	SPECULAR=fruit?.441:.226;
	EMISSION=colour*(light+float(fruit)*.127);
}
