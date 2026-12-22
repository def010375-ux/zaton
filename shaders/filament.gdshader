shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, diffuse_burley, specular_schlick_ggx;

// The Y axis spans the two animated attachments. Gravity and drag bend
// the centreline. A travelling bulge forms a drop before a strand parts.
varying float soft;
varying float depth;
varying float hot;
void vertex(){
	vec4 fluid=INSTANCE_CUSTOM;
	float t=clamp(VERTEX.y+.5,.0,1.);
	float bow=t*(1.-t)*4.;
	float r=fluid.y;
	float h=max(fluid.x,.001);
	vec3 radial=vec3(VERTEX.x,0.,VERTEX.z);
	float offset=fluid.w;
	float bead=1.-smoothstep(.0,.117,abs(t-fluid.z));
	float near_lip=1.-smoothstep(.0,.161,min(t,1.-t));
	bool flying=fluid.z>1.41;
	float k=flying?sqrt(max(.006,bow)):(.671+.251*cos(t*5.31)+bead*1.14+near_lip*1.57);
	float twist=sin(t*5.07+fluid.z*3.1)*.119*bow;
	vec3 p=vec3(bow*offset,t*h,twist*offset);
	VERTEX=p+radial*r*k;
	vec3 tangent=normalize(vec3(offset*4.*(1.-2.*t),h,0.));
	float bulge=flying?(.5-t)*-2.:clamp((t-fluid.z)*7.,-1.,1.)*bead;
	NORMAL=normalize(radial-tangent*dot(tangent,radial)+tangent*bulge);
	vec3 v=(MODELVIEW_MATRIX*vec4(VERTEX,1.)).xyz;
	soft=smoothstep(.058,.237,-v.z);
	depth=flying?.894:.719+.173*near_lip;
	hot=bead+(flying?.169:.0);
}
void fragment(){
	if(!FRONT_FACING) NORMAL=-NORMAL;
	float silhouette=pow(1.-abs(dot(NORMAL,VIEW)),2.25);
	vec3 whiteness=vec3(.497,.578,.562);
	ALBEDO=whiteness*(.19+.23*hot);
	EMISSION=whiteness*(.081+.217*silhouette+.157*hot);
	ROUGHNESS=.159;
	SPECULAR=.91;
	ALPHA=soft*depth*(.51+.269*silhouette+.09*hot);
}
