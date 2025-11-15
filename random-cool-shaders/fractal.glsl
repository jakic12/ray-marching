#version 330

precision highp float;
uniform vec2 iResolution; // Width & height of the shader
uniform float iTime; // Time elapsed
uniform vec2 iOffset;
 
// Constants
#define PI 3.1415925359
#define TWO_PI 6.2831852
#define MAX_STEPS 500 // Max Raymarching steps
#define RAY_DIVIDE_GLOW 8000.
#define MAX_DIST 5000. // Max Raymarching distance
#define VIEW_DIST 1.
#define SURF_DIST .0001 // Surface Distance
#define D_EPS 0.1
#define VIEW_STEEP .1
#define ITERS 100

out vec4 fragColor;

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

vec2 MandleBulbDist(vec3 pos, float power) {
    vec3 position = pos * rotateX(iTime * 0.1);
    vec3 z = position;
    float dr = 1.0;
    float r = 0.0;
    int iterations = 0;

    for (int i = 0; i < ITERS; i++) {
        iterations = i;
        r = length(z);

        if (r > 2) {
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

float mod(float a, float b) {
    return a - b * round(a / b);
}

vec3 opCheapBend( vec3 p, float k )
{
    float c = cos(k*p.x);
    float s = sin(k*p.x);
    mat2  m = mat2(c,-s,s,c);
    return vec3(m*p.xy,p.z);
}

 
float GetDist(vec3 p) 
{
    //p = opCheapBend(p, 4);
    //p = vec3(mod(p.x, 2), mod(p.y,2), p.z);
    vec4 s = vec4(0,0,0,1.1); //Sphere xyz is position w is radius
    float sphereDist = length(p-s.xyz) - s.w;
	float factor = p.x*p.y/10.;
    float planeDist  = p.y - factor*factor+sin(p.x + iTime)*sin(p.z)+2.;

    vec2 mandleDist = MandleBulbDist(p, 7); //sin(68.2/20)*20);
    return mandleDist.y;
}
 
vec2 RayMarch(vec3 ro, vec3 rd, float max_dist) 
{
 	float dO = 0.; //Distane Origin
	int i_max = MAX_STEPS;
  	for(int i = 0;i<MAX_STEPS;i++){
    	vec3 p = ro + rd * dO;
        float ds = GetDist(p);
        dO += ds;
    	if(dO > max_dist || ds < SURF_DIST) {
            i_max = i;
        	break;   
        }
	}
    return vec2(dO, i_max);
}
 
vec3 GetNormal(vec3 p)
{ 
    float d = GetDist(p); // Distance
    vec2 e = vec2(D_EPS,0); // Epsilon
    vec3 n = d - vec3(
    GetDist(p-e.xyy),
    GetDist(p-e.yxy),
    GetDist(p-e.yyx));
 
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

    float dist = length(lightPos - p);
   
    // Shadows
    float d = RayMarch(p+n*SURF_DIST*2., l, dist).x; 
     
    if(d<length(lightPos-p)) dif *= .1;
 
    return dif;
}
 
void main()
{
    vec2 uv = ((gl_FragCoord.xy + iOffset)-.5*iResolution.xy)/iResolution.y;

    float alpha = iTime + PI/2;
    float r = 2;
     
    vec3 ro = vec3(sin(alpha)*r,0,-cos(alpha)*r);
    vec3 rd = normalize(vec3(uv.x,uv.y,0.6)); // Ray Direction

    mat3 R = rotateY(alpha);
    rd = R * rd;
   
    vec2 rayResult = RayMarch(ro,rd,MAX_DIST); // Distancex
    float d = rayResult.x;
    float rayCount = rayResult.y;
   
    vec3 p = ro + rd * d;
    float dif = 1.;
    if(d != MAX_DIST){
        dif = 0;
    	//dif = GetLight(p); // Diffuse lighting   
    }
    d*= .2;
    vec3 glow_color = vec3(234, 34, 100);
    vec3 diffuse_color = vec3(255, 255, 255)*0.01;
    // vec3(dif * (VIEW_DIST/(d+(1./VIEW_STEEP)*VIEW_DIST))) * diffuse_color * d1) + 
    vec3 color = rayCount/RAY_DIVIDE_GLOW*glow_color + dif * diffuse_color;
    //color += GetNormal(p);
    //float color = GetLight(p);
 
    // Set the output color
    fragColor = vec4(color,1.0);
    gl_FragDepth = 0.5;
}