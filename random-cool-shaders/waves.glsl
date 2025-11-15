#version 330

precision highp float;
uniform vec2 iResolution; // Width & height of the shader
uniform vec2 iOffset;
uniform float iTime; // Time elapsed

// Constants
#define PI 3.1415925359
#define TWO_PI 6.2831852
#define MAX_STEPS 10000 // Max Raymarching steps
#define MAX_DIST 5000. // Max Raymarching distance
#define VIEW_DIST 5000.
#define SURF_DIST .001 // Surface Distance
#define D_EPS 0.1
#define VIEW_STEEP 1.

out vec4 fragColor;
 
vec2 GetDist(vec3 p) 
{
    vec4 s = vec4(0,1,6,1); //Sphere xyz is position w is radius
    float sphereDist = length(p-s.xyz) - s.w;
	float factor = p.x*p.y/10.;
    float planeDist  = p.y - factor*factor+sin(p.x + iTime)*sin(p.z)+2.;
    return vec2(0, min(sphereDist, planeDist));
}
 
vec3 RayMarch(vec3 ro, vec3 rd, float max_dist) 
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
    	if(dO > max_dist || ds < SURF_DIST) {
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
    dif = clamp(dif,0.,2.); // Clamp so it doesnt go below 0

    // dist to light
    float dist = length(lightPos - p);
   
    // Shadows
    float d = RayMarch(p+n*SURF_DIST, l, dist).x; 
     
    if(d >= dist) dif *= .1;
 
    return dif;
}

mat3 rotateX(float angle) {
    float c = cos(angle);
    float s = sin(angle);
    return mat3(
        1.0, 0.0, 0.0,
        0.0,   c,  -s,
        0.0,   s,   c
    );
}

// Rotate around Y-axis (Yaw)
mat3 rotateY(float angle) {
    float c = cos(angle);
    float s = sin(angle);
    return mat3(
          c, 0.0,   s,
        0.0, 1.0, 0.0,
         -s, 0.0,   c
    );
}

// Rotate around Z-axis (Roll)
mat3 rotateZ(float angle) {
    float c = cos(angle);
    float s = sin(angle);
    return mat3(
          c,  -s, 0.0,
          s,   c, 0.0,
        0.0, 0.0, 1.0
    );
}
 
void main()
{
    vec2 uv = (gl_FragCoord.xy-.5*iResolution.xy)/iResolution.y;
     
    vec3 ro = vec3(0,3,0); // Ray Origin/Camera
    vec3 rd = normalize(vec3(uv.x,uv.y,0.6)); // Ray Direction
    mat3 R = rotateZ(-1);
    rd = R * rd;
   
    vec3 rayResult = RayMarch(ro,rd, MAX_DIST); // Distancex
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
    vec3 color = dif * diffuse_color + rayCount/10000.*glow_color;
    //color += GetNormal(p);
    //float color = GetLight(p);
 
    // Set the output color
    fragColor = vec4(color,1.0);
    gl_FragDepth = d/MAX_DIST;
}