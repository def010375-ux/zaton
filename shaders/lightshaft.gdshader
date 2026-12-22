shader_type spatial;
render_mode blend_add,unshaded,fog_disabled,cull_front,depth_draw_never,depth_test_disabled;
uniform sampler2D fields:repeat_enable,filter_linear_mipmap;
uniform sampler2D depth_map:hint_depth_texture,filter_nearest,repeat_disable;
uniform vec3 start;
uniform vec3 end_point;
uniform vec2 radii;
uniform float brightness=.24;
uniform float proximity=0.;
uniform float aperture=.0;
uniform float softness=.54;
uniform float bands=.3;
uniform vec3 color:source_color=vec3(.52,.75,.88);
void fragment(){
	float raw=textureLod(depth_map,SCREEN_UV,0.).x;
	vec4 far_p=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,max(.000001,raw),1.);
	float scene=length(far_p.xyz/far_p.w);
	vec3 dir=normalize(mat3(INV_VIEW_MATRIX)*VERTEX);
	vec3 cam=CAMERA_POSITION_WORLD;
	vec3 span=end_point-start;
	vec3 axis=normalize(span);
	float extent=length(span);
	float along=dot(axis,dir);
	vec3 e=cam-start;
	float c=dot(axis,e);
	float nearest=(along*c-dot(e,dir))/max(.001,1.-along*along);
	float reach=max(radii.x,radii.y)*inversesqrt(max(.036,1.-along*along));
	float lo=max(.03,nearest-reach);
	float hi=min(scene,min(length(VERTEX),nearest+reach));
	// Analytic distance to the light axis, integrated along the visible portion of the ray.
	float sum=.0;
	float step_size=max(0.,hi-lo)*.07142857;
	vec3 x=normalize(cross(axis,vec3(.532,.021,.841)));
	vec3 y=cross(axis,x);
	float flicker=fract(52.982*.01*fract(dot(FRAGCOORD.xy,vec2(.06711056,.00583715))));
	for(int i=0;i<14;i++){
		float t=lo+(float(i)+.29+flicker)*step_size;
		vec3 sample_p=e+t*dir;
		float h=dot(axis,sample_p)/extent;
		vec3 off=sample_p-span*h;
		float r=mix(radii.x,radii.y,clamp(h,.0,1.));
		float d=length(off)/max(.001,r);
		float fog=(1.-smoothstep(softness,1.,d))*(1.-smoothstep(.16,1.1,h));
		fog*=smoothstep(-.013,.11,h)*smoothstep(.0,.45,t);
		vec2 noise_uv=vec2(dot(off,x),dot(off,y))/r*.32;
		float rays=textureLod(fields,noise_uv+vec2(TIME*.0016,.3),1.).r;
		fog*=mix(1.,smoothstep(.19,.89,rays),bands);
		sum+=fog*step_size;
	}
	float spread=1.;
	if(proximity>.0){
		float distance_to_center=length(vec3(cam.x-start.x,.0,cam.z-start.z));
		spread=smoothstep(proximity*.34,proximity,distance_to_center)*mix(1.,.345,1.-smoothstep(3.,16.,distance_to_center));
	}
	ALBEDO=color*brightness*max(0.,sum)*spread;
	ALPHA=1.;
}
