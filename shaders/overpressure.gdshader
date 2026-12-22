shader_type spatial;
render_mode unshaded,cull_disabled,blend_mix,depth_draw_never,skip_vertex_transform;
uniform sampler2D fields:repeat_enable,filter_linear_mipmap;
uniform sampler2D depth_map:hint_depth_texture,filter_nearest,repeat_disable;
uniform vec3 tint:source_color=vec3(.69,.85,.85);
uniform float age=0.;
uniform float phase=0.;
uniform float reach=3.38;
uniform float charge=1.;
varying vec4 key;
varying vec4 noise;
varying float skim;

void vertex(){
	// Packets shed at a turbulent nozzle. Horizontal impulse decays fast.
	// Hot condensation lofts while denser drops separate from the jet.
	vec4 grain=INSTANCE_CUSTOM;
	float emission=grain.x*.913;
	float t=max(.0,age-emission);
	float direction=grain.y*6.2831853+phase;
	float flow=1.-exp(-5.83*t);
	float warmth=1.-smoothstep(.338,.93,emission);
	float burst=(.372+.628*warmth)*charge;
	float az=cos(direction*3.1+grain.w*6.283);
	float pressure=(.932+az*.08)*burst;
	float d=min(reach,reach*flow*pressure*(.923+.156*grain.z));
	float spin=direction+3.79*t+1.83*cos(phase+t*3.21+direction);
	float rise=.07*d+(.354+.694*grain.w)*t*t;
	float radius=(.041+.078*d+.147*t)*grain.z;
	vec3 pos=vec3(-d,rise+sin(spin)*radius,cos(spin)*radius);
	vec3 origin=(MODELVIEW_MATRIX*vec4(pos,1.)).xyz;
	vec3 axis=mat3(MODELVIEW_MATRIX)*vec3(-1.,.092,.0);
	vec2 line=normalize(axis.xy+vec2(.0001));
	vec2 cross_axis=vec2(-line.y,line.x);
	float speed=exp(-6.9*t);
	float size=.079+.294*d+(.433+.466*grain.w)*t;
	size*=.73+.54*grain.y;
	float blur=(.348+.617*speed)*pressure*length(axis.xy);
	vec2 rect=(line*VERTEX.x*(size+blur)+cross_axis*VERTEX.y*size);
	VERTEX=origin+vec3(rect,.0);
	key=vec4(t,age-emission,warmth,d);
	noise=grain;
	skim=speed;
}

void fragment(){
	vec2 offset=UV*2.-1.;
	float t=key.x;
	float k=key.y;
	vec2 p=vec2(UV.x+.117*t+.137*noise.g,UV.y+.037*sin(3.21*t+noise.z*8.34));
	vec2 seed=noise.ba+phase;
	vec4 gr=texture(fields,p*vec2(.312,.25)+seed+vec2(-.21*t,.085*t));
	vec4 grit=texture(fields,p.yx*vec2(.204,.536)+seed.yx+vec2(.066*t,-.245*t));
	float smoke=clamp(gr.r*.972+grit.a*.72+gr.g*.47+grit.g*.18-.633,.0,1.176);
	float falloff=pow(max(.0,1.-dot(offset,offset)),2.0+1.7*noise.b);
	float radial=length(offset+vec2(.113*(gr.a-.5),.117*(grit.a-.5)));
	float whorl=smoothstep(.204,.346,radial)*(1.-smoothstep(.39,.687,radial));
	float form=falloff*(.731+smoke*.512)+.312*whorl*smoke;
	float raw_depth=textureLod(depth_map,SCREEN_UV,0.).x;
	vec4 scene=INV_PROJECTION_MATRIX*vec4(2.*SCREEN_UV-1.,raw_depth,1.);
	float gap=VERTEX.z-scene.z/scene.w;
	float soft=smoothstep(.0,.072+.074*key.w,gap)*smoothstep(.076,.753,-VERTEX.z);
	float alive=smoothstep(-.001,.041,k)*(1.-smoothstep(.26,1.343,t));
	float strength=.314+.686*key.z;
	float eddy=.664+.336*(1.-smoothstep(.14,.41,t));
	float depth=(.038+.455*skim+.129*exp(-2.976*t));
	float glint=.468+noise.z*.192+grit.a*.215+whorl*.132+.322*skim;
	ALBEDO=tint*glint;
	ALPHA=clamp(form*depth*smoke*soft*alive*strength*eddy*charge,.0,.632);
}
