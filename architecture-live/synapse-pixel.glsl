#version 300 es
precision highp float;
precision highp int;
precision highp sampler2D;
vec4 TDOutputSwizzle(vec4 c){return c;}
flat in float vSynapseArrival;
uniform float uSynapseClock;
out vec4 fragColor;

void main()
{
    float t = mod(uSynapseClock, 5.0);
    float dt = t - vSynapseArrival;
    float flash = step(0.0, dt) * pow(clamp(1.0 - dt / 0.6, 0.0, 1.0), 2.0);

    vec3 inactiveColor = (vec3(123.0, 44.0, 191.0) / 255.0) * 0.35;
    vec3 activeColor = (vec3(157.0, 255.0, 50.0) / 255.0) * 3.0;
    vec3 color = mix(inactiveColor, activeColor, flash);

    fragColor = TDOutputSwizzle(vec4(color, 1.0));
}
