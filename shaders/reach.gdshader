shader_type spatial;
render_mode unshaded,cull_back;

uniform sampler2D soundings : repeat_disable,filter_linear_mipmap_anisotropic;
uniform sampler2D planar : source_color,filter_linear,repeat_disable;
uniform sampler2D fetch : repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D fields : repeat_enable,filter_linear_mipmap;
uniform vec3 light_tint:source_color=vec3(1.,.693,.37);
uniform vec3 solar_ray=vec3(.356,.288,-.89);
uniform vec3 base_tint:source_color=vec3(.146,.2,.214);
uniform float clock=0.;
uniform vec4 pulse[8];
uniform vec4 hull=vec4(30.,-300.,.21,.965);
uniform float speed=0.;
uniform sampler2D wake_field : repeat_disable,filter_linear;
uniform sampler2D spume : repeat_enable,filter_linear_mipmap_anisotropic;
uniform vec2 chart_origin=vec2(-2.,-235.);
uniform vec2 chart_gain=vec2(.015625,.00925926);
uniform float wake_on=.0;
uniform vec4 flare=vec4(0.);
uniform vec3 pilot=vec3(30.,12.,-300.);
uniform vec3 lamp_source=vec3(30.,12.,-300.);
uniform vec4 lamp_beam=vec4(.0,.0,1.,.0);
uniform float running=0.;
uniform vec4 mark=vec4(.0);
uniform vec3 lens=vec3(.0);
uniform float reflectivity=1.;
varying vec3 wp;
varying vec2 slope;
varying float ridge;

const float TWOPI=6.28318530718;

// Integrate the displaced surface and its analytical derivatives. Ground
// swell is damped near the wall, high frequencies fade with tessellation.
void train(inout vec3 displacement,inout vec2 incline,vec2 p,vec2 wind,float period,float height,float phase,float distance_fall){
	vec2 axis=normalize(wind);
	float k=TWOPI/period;
	float a=dot(axis,p)*k-sqrt(k*9.81)*clock+phase;
	float A=height*(1.-smoothstep(.41,1.,distance_fall));
	float x=sin(a)*A;
	float z=cos(a)*A;
	displacement+=vec3(.49*axis.x*z,x,.49*axis.y*z);
	incline-=z*k*axis;
}

void vertex(){
	// Concentrate vertices in the near field around the pontoon.
	float span=abs(VERTEX.x)/478.5;
	float depth=clamp((171.5-VERTEX.z)/343.,.0,1.);
	VERTEX.x=sign(VERTEX.x)*478.5*(.031*span+.969*pow(span,3.456));
	VERTEX.z=171.5-343.*(.038*depth+.962*pow(depth,3.492));
	// Past the quay the water continues around the wooded headland.
	// Preserve the mesh density along the landing and the wake channel.
	float bend=smoothstep(29.,64.,abs(VERTEX.x));
	VERTEX.z+=207.*bend*(1.-smoothstep(.0,.38,depth));
	vec3 start=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	vec2 p=start.xz;
	float distance_fall=length(p-vec2(30.,-139.));
	vec3 displacement=vec3(0.);
	vec2 incline=vec2(0.);
	train(displacement,incline,p,vec2(.24,.94),9.163,.041,.33,distance_fall/256.);
	train(displacement,incline,p,vec2(-.371,.92),6.476,.023,3.941,distance_fall/181.);
	train(displacement,incline,p,vec2(.588,.72),4.813,.017,2.273,distance_fall/142.);
	train(displacement,incline,p,vec2(-.311,-.97),2.483,.011,4.231,distance_fall/58.);
	train(displacement,incline,p,vec2(.74,-.39),1.37,.0061,2.63,distance_fall/24.);
	float damp=mix(.56,1.,smoothstep(.0,7.,-p.y-132.6));
	if(wake_on>.01){
		vec2 chart=(p-chart_origin)*chart_gain;
		float swell=textureLod(wake_field,chart,0.).r;
		displacement.y+=min(.208,swell*.281);
	}
	VERTEX+=displacement*damp;
	wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	slope=incline*damp;
	ridge=displacement.y;
}

vec2 film(vec3 r,mat4 v,mat4 projection){
	vec3 eye=mat3(v)*(r*vec3(1.,-1.,1.));
	vec4 clip=projection*vec4(eye,.0);
	return clip.xy/max(clip.w,.227)*.5;
}
vec2 ring_wave(vec2 radius,float age,float strength,out float froth){
	float r=length(radius);
	float g=r-age*1.78;
	float trail=1.-smoothstep(-.02,.244,abs(g));
	float rise=cos(g*33.)*trail+.66*cos(g*31.-4.27)*(1.-smoothstep(.015,.22,abs(g+.183)));
	froth=trail*(1.-smoothstep(.0,.566,age))*strength;
	return radius/max(.001,r)*rise*strength*(1.-smoothstep(.14,1.71,age))/(.51+r);
}

vec2 windlet(vec2 pos,vec2 axis,float k,float phase,float warmth,float age){
	float crest=dot(pos,axis)*k-sqrt(k*9.81)*age+phase;
	float taper=1.-smoothstep(.72,3.83,fwidth(crest));
	return axis*(cos(crest)+.19*cos(2.*crest+.34))*warmth*taper;
}

void fragment(){
	vec2 p=wp.xz;
	float dist=length(VERTEX);
	vec3 eye=normalize(CAMERA_POSITION_WORLD-wp);
	vec2 local=vec2(p.x-30.,p.y+139.);
	vec2 duv=local*.0806452;
	vec2 current=vec2(-.146,.681);
	vec2 shear=vec2(.266,.382);
	vec4 capillary=texture(fetch,duv-current*clock*.0806);
	vec4 secondary=texture(fetch,vec2(duv.x,-duv.y)*1.913+shear*clock*.084+.38);
	vec4 hair=texture(fetch,duv*4.29-current*clock*.148+secondary.rb*.024);
	vec2 irregular=texture(fields,duv*.37+current*clock*.016).gb;
	float pressure=smoothstep(.22,.75,irregular.x*.86+irregular.y*.367);
	float glum=mix(.48,1.,pressure);
	vec2 rolling=capillary.rg-.5;
	vec2 shearing=(secondary.rg-.5)*vec2(.857,-1.);
	vec2 ripple=(rolling*.212+shearing*.167+(hair.rg-.5)*.142)*glum;
	vec2 wave=slope+ripple;
	vec2 s=local+.337*irregular+.12*vec2(capillary.b,secondary.b);
	wave+=windlet(s,vec2(.17,.985),7.691,.1,.036,clock);
	wave+=windlet(s,vec2(.426,.905),10.263,1.3,.028,clock);
	wave+=windlet(s,vec2(-.371,.928),14.759,.9,.026,clock);
	wave+=windlet(s,vec2(-.162,-.987),26.57,3.1,.022,clock);
	wave+=windlet(s,vec2(.743,.669),41.63,3.6,.019,clock);
	wave+=windlet(s,vec2(-.531,.847),89.71,2.4,.016,clock);
	wave+=windlet(s,vec2(.327,.945),179.91,2.6,.013,clock);
	// The relief map follows the actual cross-section of every fixed structure.
	vec2 chart=(p+vec2(87.,260.))/vec2(256.,128.);
	vec2 edge=min(chart,1.-chart)*vec2(256.,128.);
	float in_chart=smoothstep(.0,8.31,min(edge.x,edge.y));
	vec2 churn=rolling*.133+shearing*.131+.045*vec2(sin(clock*.71+p.y),cos(p.x*.219+clock*.466));
	vec3 coverage=texture(soundings,chart+churn/vec2(256.,128.)).rgb*in_chart;
	float wet_edge=coverage.b;
	float shore=smoothstep(.59,.986,wet_edge);
	float eddy=smoothstep(.279,.847,wet_edge+.184*rolling.x);
	float fizz=smoothstep(.192,.965,capillary.b*.476+hair.a*.634+secondary.a*.433);
	float breaker=clamp(ridge*7.61+capillary.a*.661+secondary.b*.541,.0,1.);
	wave+=eddy*(rolling*.132+shearing*.147);
	float bubbles=.493*eddy*breaker*(.267+1.056*fizz);
	bubbles+=.262*shore*fizz;
	vec2 around=p-mark.xy;
	float span=length(around);
	float barrel=1.-smoothstep(.0,.921,max(.0,span-1.228));
	float lift=max(.0,span-1.217);
	float slap=exp(-lift*1.173);
	float circular=.046*cos(11.42*lift-clock*9.826+.618*irregular.g)*slap;
	wave+=around/max(.188,span)*circular*(.697+abs(mark.z)*3.413);
	bubbles+=barrel*(.146+.714*fizz)*(.482+abs(mark.z));
	for(int i=0;i<8;i++){
		vec4 q=pulse[i];
		if(q.w<=.0)continue;
		float wake=.0;
		wave+=ring_wave(p-q.xy,q.z,q.w,wake);
		bubbles+=wake;
	}
	// Persistent wash from the actual ground track. The packets remain in
	// world space as the launch heels and turns across the basin.
	vec2 abeam=vec2(-hull.w,hull.z);
	float along=dot(p-hull.xy,hull.zw);
	float lateral=dot(p-hull.xy,abeam);
	float side=abs(lateral);
	float pale=.0;
	if(wake_on>.01 && dist<129.){
		vec2 churn_uv=local*.13812155+clock*vec2(.011,-.0426)+churn*.066;
		vec4 haze=texture(spume,churn_uv);
		vec4 tail=texture(spume,(churn_uv.yx+vec2(.0,.121))*.536+vec2(clock*.0137,.0));
		vec2 swirl=texture(fields,local*.117+clock*vec2(.023,-.067)).gb-.5;
		vec2 drift=.931*swirl+1.723*(irregular-.5)+.291*(haze.rr-tail.rg);
		vec2 offset=(p-chart_origin+churn*.831+drift)*chart_gain;
		vec2 tap=.103*chart_gain;
		vec3 sheet=textureLod(wake_field,offset,.0).rgb;
		float east=textureLod(wake_field,offset+vec2(tap.x,.0),.0).r-textureLod(wake_field,offset-vec2(tap.x,.0),.0).r;
		float north=textureLod(wake_field,offset+vec2(.0,tap.y),.0).r-textureLod(wake_field,offset-vec2(.0,tap.y),.0).r;
		float displaced=1.-exp(-sheet.b*2.67);
		wave-=vec2(east,north)*1.163;
		wave+=(rolling*.417+shearing*.313+hair.rg*.204-.102)*displaced;
		float turbulence=.23+1.433*haze.g+.741*tail.r+.317*fizz+.26*hair.a;
		pale=min(1.,sheet.b*3.23)*(.227+.38*tail.r+.49*haze.g);
		float density=sheet.g+.067*sheet.b;
		float air=(1.-exp(-.769*density));
		float modulate=smoothstep(.193,.773,haze.r*.51+tail.g*.199+secondary.b*.253+hair.a*.177);
		bubbles+=air*(turbulence-.511)*modulate*(.629+.94*haze.a);
		float stem=side-2.952+pow(max(.0,along-3.912),2.)*.121;
		float bow=1.-smoothstep(.067,.623,abs(stem+rolling.x*.21));
		float thrust=smoothstep(.04,4.657,speed);
		float froth=bow*thrust*smoothstep(-7.87,-4.71,along)*(1.-smoothstep(7.86,8.52,along));
		wave+=froth*abeam*sign(lateral)*.254;
		bubbles+=froth*(.084+1.281*haze.g+.426*fizz);
	}
	float foam=smoothstep(.24,.72,bubbles*(.463+capillary.a*.893+hair.a*.39)+.164*secondary.b);

	vec3 n=normalize(vec3(wave.x,1.,wave.y));
	vec3 reflected=reflect(-eye,n);
	vec3 still=reflect(-eye,vec3(.0,1.,.0));
	vec2 uv=vec2(SCREEN_UV.x,1.-SCREEN_UV.y);
	vec2 d=film(reflected,VIEW_MATRIX,PROJECTION_MATRIX)-film(still,VIEW_MATRIX,PROJECTION_MATRIX);
	vec2 motion=clamp(d,vec2(-.15),vec2(.15));
	float border=smoothstep(.0,.123,min(min(uv.x,1.-uv.x),min(uv.y,1.-uv.y)));
	vec2 at=clamp(uv+motion*vec2(.653,.781)*(.473+.527*border),vec2(.001),vec2(.999));
	vec3 mirror=texture(planar,at).rgb;
	mirror+=.51*texture(planar,clamp(at+vec2(.0011,-.002),vec2(.001),vec2(.999))).rgb;
	mirror*=.66225;
	float facing=clamp(dot(n,eye),.0,1.);
	float fresnel=.026+.974*pow(1.-facing,4.65);
	float near_bank=1.-smoothstep(.0,7.,-wp.z-132.473);
	float shade=1.-.537*near_bank;
	float contact=max(barrel*.897,max(coverage.g,.881*shore));
	float shadowing=coverage.r;
	// Keep the dynamic ferry independent from the baked bridge and quay.
	float hull_distance=length(vec2(lateral*.337,(along+.29)*.138));
	float vessel=1.-smoothstep(.839,1.254,hull_distance);
	contact=max(contact,vessel);
	shadowing=max(shadowing,vessel);
	shade*=1.-.638*contact;
	vec3 ground=base_tint*(.329+capillary.b*.448+ridge*.733-wave.y*.93)*shade;
	ground+=vec3(.016,.023,.032)*(.21+.561*pressure)+vec3(.027,.029,.031)*smoothstep(.306,.923,capillary.a+wave.y);
	vec3 reflected_light=mirror*reflectivity*mix(.086,1.053,fresnel)*(1.-.443*contact);
	// A brighter thread at successive wave crests, broken up by wind ripples.
	vec3 source=normalize(solar_ray);
	float facing_sun=max(.0,dot(reflected,source));
	float sun_path=pow(facing_sun,428.)*2.661+pow(facing_sun,2963.)*10.472;
	float distant=1.-smoothstep(108.,262.,dist);
	vec3 glitter=light_tint*vec3(1.,.616,.542)*sun_path*(.326+.961*capillary.a)*distant*(1.-.94*shadowing);
	vec3 lamp=pilot-wp;
	float beacon=max(.0,dot(reflected,normalize(lamp)));
	glitter+=vec3(1.,.41,.109)*running*(pow(beacon,194.)*.863+pow(beacon,4129.)*5.45)/(1.+dot(lamp,lamp)*.00184);
	vec3 shaft=lamp_source-wp;
	float aim=dot(-lamp_beam.xyz,normalize(shaft));
	float spot=smoothstep(.9797,.9988,aim)*lamp_beam.w;
	float lamp_range=1.-smoothstep(27.,58.,length(shaft));
	float stripe=pow(max(.0,dot(reflected,normalize(shaft))),236.);
	vec3 exposure=vec3(1.,.713,.332)*spot*lamp_range;
	glitter+=exposure*(.081+.104*capillary.a+stripe*5.16);
	if(mark.w>.016){
		vec3 optic=lens-wp;
		float beam=max(.0,dot(reflected,normalize(optic)));
		glitter+=vec3(1.,.049,.011)*mark.w*(pow(beam,176.)*.324+pow(beam,818.)*1.658)/(1.+dot(optic,optic)*.0196);
	}
	if(flare.w>.0){
		vec3 direct=normalize(flare.xyz-wp);
		float red=max(.0,dot(reflected,direct));
		glitter+=vec3(1.,.092,.047)*flare.w*(pow(red,137.)*.758+pow(red,798.)*3.961);
	}
	vec3 colour=ground*(1.-fresnel)+reflected_light+glitter*shade;
	colour=mix(colour,colour*.623+vec3(.183,.239,.237),pale*.763);
	colour*=mix(vec3(1.),vec3(.689,.752,.829),shadowing);
	colour+=vec3(.047,.036,.023)*shore*capillary.a;
	float shimmer=.121+secondary.g*.445+hair.g*.52;
	shimmer*=1.-.41*pale*(1.-hair.a);
	colour=mix(colour,vec3(.68,.586,.489)*shimmer*(1.-.354*shadowing),foam);
	ALBEDO=max(vec3(.0026),colour);
}
