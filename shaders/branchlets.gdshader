shader_type spatial;
render_mode world_vertex_coords,cull_disabled,diffuse_lambert;
#include "res://shaders/wind.gdshaderinc"
// Each end of a twig has a centre, tangent and two signed half-widths.
// The two edges are projected off the same wind-displaced axis.
uniform vec3 sunlight=vec3(.316,.324,-.84);
uniform vec3 hardwood:source_color=vec3(.054,.026,.013);
uniform vec3 softwood:source_color=vec3(.056,.026,.014);
varying vec3 pigment;
varying float shade;
varying vec3 wp;

void vertex(){
	wp=VERTEX;
	vec3 ray=normalize(CAMERA_POSITION_WORLD-wp);
	vec3 along=normalize(NORMAL);
	vec3 side=cross(along,ray);
	side*=inversesqrt(max(.0000001,dot(side,side)));
	float radius=UV.x*length(MODEL_MATRIX[0].xyz);
	VERTEX+=side*radius+flexion(wp,COLOR.rgb,.0);
	vec3 normal=ray-dot(ray,along)*along;
	NORMAL=normalize(normal+side*sign(UV.x)*.89+vec3(.00001));
	shade=COLOR.g;
	pigment=mix(hardwood,softwood,step(.5,COLOR.a));
}
void fragment(){
	float mottled=.83+.21*cos(UV.y*21.467+.77);
	float light=.03+.337*pow(max(.0,dot(normalize(wp-CAMERA_POSITION_WORLD),sunlight)),4.);
	vec3 colour=pigment*shade*mottled;
	ALBEDO=colour;
	AO=shade;
	AO_LIGHT_AFFECT=.461;
	ROUGHNESS=.815;
	SPECULAR=.226;
	EMISSION=colour*light;
}