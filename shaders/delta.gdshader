shader_type sky;
render_mode disable_fog;

// Azimuthal irradiance map, integrated in Tools/cloudfield.py.
uniform sampler2D overcast : filter_linear_mipmap,repeat_disable;
uniform sampler2D lightbreak : source_color,filter_linear_mipmap,repeat_disable;
uniform sampler2D turbulence : filter_linear_mipmap,repeat_enable;
uniform vec3 sun_direction=vec3(.36,.29,-.89);
uniform float opening=0.;
uniform float threshold_light=0.;
uniform float breeze=0.;

void sky(){
	vec3 ray=EYEDIR;
	vec3 sun=normalize(sun_direction);
	float y=clamp(ray.y,-.997,1.);
	float altitude=asin(y);
	float elev=asin(sun.y);
	vec2 forward=normalize(sun.xz);
	vec2 unit=ray.xz/max(length(ray.xz),.0001);
	float azimuth=atan(dot(unit,vec2(-forward.y,forward.x)),dot(unit,forward)+.00003);
	float falloff=length(ray-sun);
	float toward=max(.0,dot(sun,ray));
	float hazy=1.-smoothstep(-.095,.473,y);
	float distance_to_cloud=acos(max(.0,y))/3.14159265;
	vec2 spherical=vec2(.5)+distance_to_cloud*unit;
	vec2 push=vec2(.000238,.00016)*breeze;
	vec2 eddy=textureLod(turbulence,1.67*spherical+push,.0).rg-.5;
	float movement=smoothstep(.017,.755,y);
	vec3 sky_volume=textureLod(overcast,clamp(spherical+(push*.74+eddy*.00328)*movement,vec2(.0),vec2(1.)),.0).rgb;
	vec3 tint=mix(vec3(.206,.316,.436),vec3(.105,.157,.239),opening);
	vec3 vault=mix(tint,vec3(.481,.557,.607),.682*hazy);
	vec3 bounce=mix(vec3(.112,.131,.157),vec3(.077,.071,.089),opening);
	vec3 fill=mix(vec3(.521,.604,.666),vec3(.432,.392,.371),opening);
	vec3 key=mix(vec3(.966,.911,.844),vec3(1.51,.693,.264),opening);
	vec3 bank=bounce*sky_volume.r+fill*sky_volume.b+key*sky_volume.g*(.68+1.71*pow(toward,12.));
	vec3 hemisphere=vault*(1.-sky_volume.r)+bank;
	hemisphere*=mix(vec3(1.),vec3(.633,.676,.771),opening);
	// Narrow gap in the front, lit from behind. Keep the bright disc, the
	// direct shadows and the specular track on the water on a common axis.
	float panorama_angle=azimuth*inversesqrt(1.+.129*azimuth*azimuth);
	vec2 uv=vec2(.509+panorama_angle*.2911,.818-(altitude-elev)*mix(.615,.998,opening*smoothstep(-.143,.291,altitude-elev)));
	uv+=vec2(.0064,.00189)*sin(breeze*.047)*smoothstep(.043,.69,falloff);
	vec2 drift=textureLod(turbulence,.406*ray.xz+.292*ray.yy,.0).gb-.5;
	float sep=length(vec2(azimuth,(altitude-elev)*1.624));
	sep+=.145*drift.x+.137*drift.y+.211*sky_volume.b+.097*sky_volume.g-.12;
	float sweep=(1.-smoothstep(.724,1.754,sep))*(1.-smoothstep(.852,1.081,altitude));
	vec3 weather=textureLod(lightbreak,clamp(uv,vec2(.001),vec2(.999)),.0).rgb;
	float luminosity=dot(weather,vec3(.25,.68,.07));
	vec3 grey=vec3(.119,.153,.201)+vec3(.81,.914,1.04)*luminosity*1.181;
	vec3 aureole=pow(weather,vec3(1.291))*vec3(1.342,1.147,.994)+bounce*.061;
	aureole+=weather*weather*vec3(.817,.593,.398)*exp(-falloff*2.841);
	vec3 front=mix(grey,aureole,opening);
	float portion=sweep*mix(.694,1.,opening);
	vec3 result=mix(hemisphere,front,portion);
	vec3 low=mix(vec3(.644,.69,.748),vec3(.853,.385,.214),opening);
	low=mix(low,low*vec3(1.431,1.347,1.194),toward*opening);
	result=mix(result,low,(1.-smoothstep(-.031,.15,y))*.79);
	result=mix(vec3(.092,.074,.061),result,smoothstep(-.43,-.052,y));
	float solar=1.-smoothstep(.0207,.0223,falloff);
	float gleam=exp(-falloff*26.)*2.74+exp(-falloff*7.31)*.481;
	result+=vec3(1.,.363,.062)*gleam*(.037+opening);
	result+=vec3(1.,.842,.438)*solar*mix(.113,17.92,opening*opening);
	result+=vec3(1.46,1.173,.652)*threshold_light;
	COLOR=max(vec3(.0),result);
}
