shader_type spatial;
render_mode unshaded;
uniform vec3 sea : source_color;
uniform vec3 land : source_color;
uniform float seed_offset;
varying vec3 local;
void vertex() { local = normalize(VERTEX); }
float hash3(vec3 p) {
	p = fract(p * 0.1031);
	p += dot(p, p.yzx + 33.33);
	return fract((p.x + p.y) * p.z);
}
float field(vec3 p) {
	vec3 a = floor(p);
	vec3 b = smoothstep(vec3(0.), vec3(1.), fract(p));
	vec2 v = vec2(0.,1.);
	return mix(mix(mix(hash3(a),hash3(a+v.yxx),b.x),mix(hash3(a+v.xyx),hash3(a+v.yyx),b.x),b.y),
		mix(mix(hash3(a+v.xxy),hash3(a+v.yxy),b.x),mix(hash3(a+v.xyy),hash3(a+v.yyy),b.x),b.y),b.z);
}
void fragment(){
	vec3 p = normalize(local)*3.5 + seed_offset;
	float f = field(p)*0.6 + field(p*2.8)*0.25 + field(p*7.)*0.1 + field(p*19.)*0.05;
	vec3 tint = mix(sea,vec3(1.,0.79,0.39),smoothstep(0.46,0.5,f));
	tint = mix(tint,land,smoothstep(0.5,0.51,f));
	float ridge = 1.0 - abs(2.0 * field(p * 12.0) - 1.0);
	tint *= 0.76 + 0.35 * ridge;
	tint = mix(tint, vec3(0.82,0.94,1.0), smoothstep(0.78,0.95,abs(local.y) + 0.16*(f-0.5)));
	float clouds = field(p*vec3(2.,5.,2.) + TIME*0.016)*0.75 + field(p*13.)*0.25;
	tint = mix(tint,vec3(1.),smoothstep(0.57,0.68,clouds)*0.88);
	float rim = pow(1.-max(dot(NORMAL,VIEW),0.),3.);
	float sun = smoothstep(-0.36,0.6,dot(NORMAL,normalize(vec3(-0.7,0.6,0.4))));
	float cities = step(0.84,hash3(floor(p*65.0))) * smoothstep(0.49,0.51,f) * (1.0-smoothstep(0.52,0.56,f));
	ALBEDO = vec3(1.0,0.55,0.16)*cities*(1.0-sun) + tint*(0.13+sun*1.25) + vec3(0.16,0.7,1.)*rim*1.5 + vec3(0.028,0.014,0.085);
}
