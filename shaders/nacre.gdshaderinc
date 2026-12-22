// The ridges run along each valve, crossed by the fine accretion rings.
// Explicit derivatives of the phase antialias the lines at a distance.
float stripe(float x,float softness){
	float w=fwidth(x);
	float raw=1.-smoothstep(.0,softness+w*.41,abs(fract(x)-.5));
	return mix(raw,softness,clamp((w-.18)*1.48,.0,1.));
}
vec4 pearl(vec2 coordinates,vec3 p,vec4 grain,vec4 specks){
	vec2 st=coordinates;
	float t=st.x;
	float u=st.y;
	float mark=sin(p.x*71.+p.z*16.);
	float vein=sin(t*12.44+p.z*8.3)*.0082+grain.a*.0106+specks.r*.00316;
	float phase=u+vein+.031*sin(t*4.74);
	float flare=sin(phase*19.3+t*2.7+.3*sin(t*13.));
	float major=stripe(phase*4.697-.133,.101);
	float seam=stripe(phase*9.39-.771,.058);
	float pin=stripe(phase*22.71+.077*specks.g,.081);
	float fan=.0192*sin(u*5.2+t*18.6)+.0123*sin(u*12.+.47*t)+.002*mark+.009*grain.g;
	float plate=t+fan+.029*phase;
	float split=smoothstep(.32,.844,specks.b+grain.g*.36);
	float tide=plate*14.77+grain.r*.154+.287*sin(t*16.58)+.124*sin(phase*11.37)+.047*specks.a;
	float ring=stripe(tide,.039+.036*split)*split;
	float chips=stripe(tide*.36+sin(t*.72)*.118,.062)*smoothstep(.59,.885,grain.r+specks.r*.26);
	float thread=stripe(plate*82.32+specks.g*.064,.14);
	float chalk=clamp(.24+.767*grain.r+.28*specks.a+.097*flare,.0,1.);
	float stains=(.384*major+.351*seam+.164*pin)*(.722+.437*specks.g)+.287*ring+.121*thread+.136*chips;
	float rim=1.-smoothstep(.0,.104+.026*specks.b,min(u,1.-u));
	float tip=1.-smoothstep(.0,.177,min(t,1.-t));
	float weather=clamp(1.38-specks.g*.86-grain.g,.0,1.);
	vec3 base=mix(vec3(.107,.064,.036),vec3(.795,.694,.542),chalk);
	base*=clamp(1.15-stains-.41*weather-.163*tip-.176*rim,.096,1.24);
	float ht=.00261*flare-.00092*major-.00175*seam-.00117*ring-.000211*thread-.00044*pin-.00101*chips;
	return vec4(base,ht);
}
