#version 330

precision highp float;
uniform vec2 iResolution; // Width & height of the shader
uniform float iTime; // Time elapsed
 
// Constants
#define PI 3.1415925359
#define TWO_PI 6.2831852
#define MAX_STEPS 10000 // Mar Raymarching steps
#define MAX_DIST 50000. // Max Raymarching distance
#define VIEW_DIST 1.
#define SURF_DIST .00000001 // Surface Distance
#define D_EPS 0.000001
#define VIEW_STEEP .001
#define ITERS 100

out vec4 fragColor;

vec2 MandleBulbDist(vec3 position, float power) {
    vec3 z = position;
    float dr = 1.0;
    float r = 0.0;
    int iterations = 0;

    for (int i = 0; i < ITERS; i++) {
        iterations = i;
        r = length(z);

        if (r > 2.0) {
            break;
        }

        // convert to polar coordinates
        float theta = acos(z.z / r);
        float phi = atan(z.y, z.x);
        dr = pow(r, power - 1.0) * power * dr + 1.0;

        // scale and rotate the point
        float zr = pow(r, power);
        theta *= power;
        phi *= power;

        // convert back to cartesian coordinates
        z = zr * vec3(sin(theta) * cos(phi), sin(theta) * sin(phi), cos(theta));
        z += position;
    }

    float dst = 0.5 * log(r) * r / dr;
    return vec2(float(iterations), dst);
}

 
vec2 GetDist(vec3 p) 
{
    vec4 s = vec4(0,1,6,1); //Sphere xyz is position w is radius
    float sphereDist = length(p-s.xyz) - s.w;
	float factor = p.x*p.y/10.;
    float planeDist  = p.y - factor*factor+sin(p.x + iTime)*sin(p.z)+2.;
    return MandleBulbDist(p - vec3(0.08,3,1.1), sin(iTime/20)*20);
}
 
vec3 RayMarch(vec3 ro, vec3 rd) 
{
 	float dO = 0.; //Distane Origin
    float d1 = 0.;
	int i_max = MAX_STEPS;
  	for(int i = 0;i<MAX_STEPS;i++){
    	vec3 p = ro + rd * dO;
        vec2 returnData = GetDist(p);
    	float ds = returnData.y; // ds is Distance Scene
        d1 += returnData.x;
    	dO += ds;
    	if(dO > MAX_DIST || ds < SURF_DIST) {
            i_max = i;
        	break;   
        }
	}
    return vec3(dO, i_max, d1);
}
 
vec3 GetNormal(vec3 p)
{ 
    float d = GetDist(p).y; // Distance
    vec2 e = vec2(D_EPS,0); // Epsilon
    vec3 n = d - vec3(
    GetDist(p-e.xyy).y,
    GetDist(p-e.yxy).y,
    GetDist(p-e.yyx).y);
 
    return normalize(n);
}
float GetLight(vec3 p)
{ 
    // Directional light
    vec3 lightPos = vec3(5.*sin(iTime),5.,5.0*cos(iTime)); // Light Position
    vec3 l = normalize(lightPos-p); // Light Vector
    vec3 n = GetNormal(p); // Normal Vector
   
    float dif = dot(n,l); // Diffuse light
    dif = clamp(dif,0.,1.); // Clamp so it doesnt go below 0
   
    // Shadows
    float d = RayMarch(p+n*SURF_DIST*2., l).x; 
     
    if(d<length(lightPos-p)) dif *= .1;
 
    return dif;
}
 
void main()
{
    vec2 uv = (gl_FragCoord.xy-.5*iResolution.xy)/iResolution.y;
     
    vec3 ro = vec3(0,3,0); // Ray Origin/Camera
    vec3 rd = normalize(vec3(uv.x,uv.y,0.6)); // Ray Direction
   
    vec3 rayResult = RayMarch(ro,rd); // Distancex
    float d = rayResult.x;
    float rayCount = rayResult.y;
    float d1 = rayResult.z;
   
    vec3 p = ro + rd * d;
    float dif = 1.;
    if(d != MAX_DIST){
    	dif = GetLight(p); // Diffuse lighting   
    }
    d*= .2;
    vec3 glow_color = vec3(234, 34, 100);
    vec3 diffuse_color = vec3(13, 17, 100)/10;
    vec3 color = vec3(dif * (VIEW_DIST/(d+(1./VIEW_STEEP)*VIEW_DIST))) * diffuse_color * d1 + rayCount/10000.*glow_color;
    //color += GetNormal(p);
    //float color = GetLight(p);
 
    // Set the output color
    fragColor = vec4(color,1.0);
}