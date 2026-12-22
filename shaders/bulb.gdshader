shader_type spatial;
render_mode unshaded;
uniform sampler2D fields:repeat_enable,filter_linear_mipmap;
uniform float wattage=1.;
varying vec3 p;
varying vec3 local_cam;
void vertex(){
	p=VERTEX;
	local_cam=(inverse(MODEL_MATRIX)*vec4(CAMERA_POSITION_WORLD,1.)).xyz;
}
void fragment(){
	vec3 dir=normalize(local_cam-p);
	float angle=atan(p.x,p.z);
	vec2 uv=vec2(angle*.381,-p.y*4.85);
	vec4 gr=texture(fields,uv);
	vec4 f=texture(fields,uv*vec2(.681,2.117));
	float grime=mix(1.,.26,smoothstep(.71,.963,f.r*.664+.384*gr.a));
	vec3 center=vec3(.0,-.045,.0);
	vec3 to_light=center-p;
	float radial=length(to_light-dot(dir,to_light)*dir);
	float bulb=1.-smoothstep(.0,.109,radial);
	float element=1.-smoothstep(.0,.026+gr.g*.016,radial);
	float bottom=(1.-smoothstep(.07,.184,abs(p.y)));
	float ribs=cos(angle*28.)*.5+.5;
	float energy=clamp(bulb*.857+gr.g*.206+element*.275,.0,1.);
	vec3 tint=mix(vec3(.836,.246,.043),vec3(1.,.759,.321),energy);
	float light_amount=(.821+bottom*.445+bulb*3.721+element*3.759)*(.86+.128*ribs)*grime;
	ALBEDO=tint*wattage*light_amount;
}
