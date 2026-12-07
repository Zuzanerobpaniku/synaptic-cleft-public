#version 300 es
precision highp float;
precision highp int;
precision highp sampler2D;
layout(location=0) in vec3 localPosition;
uniform mat4 uVP;
uniform int uInstanceOffset;
vec4 TDPos(){return vec4(localPosition,1.0);}
vec4 TDDeform(vec3 p){return vec4(p,1.0);}
vec4 TDWorldToProj(vec4 p){return uVP*p;}

uniform vec2 uSubpixelJitter;
uniform sampler2D sNeuronData;
uniform sampler2D sNeuronDistance;
uniform sampler2D sNeuronActivation;
uniform sampler2D sNeuronRadii;
uniform sampler2D sNeuronTangents;
uniform sampler2D sNeuronSoma;
uniform float uActivationTime;
flat out float vNeuronTag;
flat out float vNeuronStartTime;
flat out float vColorIndex;
out vec3 vNeuronPos;
out float vBranchDistance;
out vec3 vNeuralNormal;
out vec3 vNeuralWorldPos;

void main()
{
    // Identifikator aktualnej instancie
    int segmentID = gl_InstanceID + uInstanceOffset;

    if (segmentID >= 620050) {
        int somaID = segmentID - 620050;
        vec4 soma = texelFetch(sNeuronSoma, ivec2(somaID, 0), 0);
        vec3 localP = TDPos().xyz;
        float theta = localP.x * 3.141592653589793;
        vec2 radial = normalize(localP.yz);
        float somaRadius = soma.w;
        vec3 sphere = vec3(cos(theta), sin(theta)*radial.x, sin(theta)*radial.y);
        // Jemne ovalne somaticke telo
        float orientation = float(somaID) * 2.39996323;
        float cs = cos(orientation);
        float sn = sin(orientation);
        vec3 oval = vec3(sphere.x * 1.12, sphere.y * 0.94, sphere.z * 0.94);
        vec3 rotated = vec3(
            oval.x * cs - oval.y * sn,
            oval.x * sn + oval.y * cs,
            oval.z
        );
        vec3 pos = soma.xyz + rotated * somaRadius;

        vec3 somaN = normalize(
            sphere / vec3(1.12, 0.94, 0.94)
        );

        vNeuralNormal = normalize(vec3(
            somaN.x * cs - somaN.y * sn,
            somaN.x * sn + somaN.y * cs,
            somaN.z
        ));

        vNeuralWorldPos = TDDeform(pos).xyz;
        vNeuronPos = pos;
        vNeuronTag = float(somaID + 1);
        
        int firstSeq = 0;
        float firstTime = -1.0;
        for (int seq = 0; seq < 3; seq++) {
            float activation = texelFetch(sNeuronActivation, ivec2(somaID, seq), 0).r;
            if (activation >= 0.0) {
                firstSeq = seq;
                firstTime = activation;
                break;
            }
        }
        int level = firstTime < 1.0 ? 0 : (firstTime < 2.0 ? 1 : 2);
        vColorIndex = float(firstSeq * 3 + level);

        int sequenceIndex = int(mod(floor(uActivationTime / 5.0), 3.0));
        vNeuronStartTime = texelFetch(sNeuronActivation, ivec2(somaID, sequenceIndex), 0).r;
        vBranchDistance = -1.0;
        gl_Position = TDWorldToProj(TDDeform(pos));
    gl_Position.xy += uSubpixelJitter * gl_Position.w;
        if (soma.w <= 0.0) gl_Position = vec4(0.0, 0.0, 0.0, 0.0);
        return;
    }

    // Kazdy segment zabera 2 pixely
    int pixelA = segmentID * 2;
    int pixelB = pixelA + 1;

    ivec2 texSize = textureSize(sNeuronData, 0);

    ivec2 coordA = ivec2(
        pixelA % texSize.x,
        pixelA / texSize.x
    );

    ivec2 coordB = ivec2(
        pixelB % texSize.x,
        pixelB / texSize.x
    );

    // Skutocne anatomicke suradnice
    vec4 dataA = texelFetch(sNeuronData, coordA, 0);
    vec3 A = dataA.xyz;
    vNeuronTag = dataA.w;
    int neuronIndex = clamp(int(round(vNeuronTag)) - 1, 0, 66);
    
        int firstSeq = 0;
        float firstTime = -1.0;
        for (int seq = 0; seq < 3; seq++) {
            float activation = texelFetch(sNeuronActivation, ivec2(neuronIndex, seq), 0).r;
            if (activation >= 0.0) {
                firstSeq = seq;
                firstTime = activation;
                break;
            }
        }
        int level = firstTime < 1.0 ? 0 : (firstTime < 2.0 ? 1 : 2);
        vColorIndex = float(firstSeq * 3 + level);

    int sequenceIndex = int(mod(floor(uActivationTime / 5.0), 3.0));
    vNeuronStartTime = texelFetch(sNeuronActivation, ivec2(neuronIndex, sequenceIndex), 0).r;
    vec3 B = texelFetch(sNeuronData, coordB, 0).xyz;

    // line2 ma body (0,0,0) a (1,0,0)
    vec3 localP = TDPos().xyz;
    float t = localP.x;
    vec3 axis = B - A;
    float segLen = length(axis);
    vec3 direction = segLen > 0.000001 ? axis / segLen : vec3(1.0, 0.0, 0.0);
    vec3 reference = abs(direction.y) < 0.9 ? vec3(0.0, 1.0, 0.0) : vec3(0.0, 0.0, 1.0);
    vec3 side = normalize(cross(direction, reference));
    vec3 up = cross(direction, side);
    ivec2 radiusSize = textureSize(sNeuronRadii, 0);
    ivec2 radiusCoord = ivec2(segmentID % radiusSize.x, segmentID / radiusSize.x);
    vec2 segmentRadii = texelFetch(sNeuronRadii, radiusCoord, 0).rg;
    float radiusScale = mix(segmentRadii.x, segmentRadii.y, t) / 32.0;
    int tangentPixelA = pixelA;
    int tangentPixelB = pixelB;
    ivec2 tangentSize = textureSize(sNeuronTangents, 0);
    vec3 tangentA = texelFetch(sNeuronTangents, ivec2(tangentPixelA % tangentSize.x, tangentPixelA / tangentSize.x), 0).xyz;
    vec3 tangentB = texelFetch(sNeuronTangents, ivec2(tangentPixelB % tangentSize.x, tangentPixelB / tangentSize.x), 0).xyz;
    float t2 = t * t;
    float t3 = t2 * t;
    vec3 hermitePos = (2.0*t3 - 3.0*t2 + 1.0)*A + (t3 - 2.0*t2 + t)*tangentA + (-2.0*t3 + 3.0*t2)*B + (t3 - t2)*tangentB;
    vec3 centerPos = mix(A, B, t);
    vec3 curveTangent = (6.0*t2 - 6.0*t)*A
        + (3.0*t2 - 4.0*t + 1.0)*tangentA
        + (-6.0*t2 + 6.0*t)*B
        + (3.0*t2 - 2.0*t)*tangentB;
    vec3 curveDirection = direction;
    vec3 curveReference = abs(dot(curveDirection, side)) < 0.99 ? side : up;
    vec3 curveSide = normalize(cross(curveDirection, curveReference));
    vec3 curveUp = cross(curveDirection, curveSide);
    
    

vec3 pos = centerPos + radiusScale * (localP.y * curveSide + localP.z * curveUp);

    vNeuralNormal = normalize(
        localP.y * curveSide +
        localP.z * curveUp
    );

    vNeuralWorldPos = TDDeform(pos).xyz;

    vNeuronPos = pos;
    vBranchDistance = -1.0;
    if (segmentID < 620050) {
        ivec2 distSize = textureSize(sNeuronDistance, 0);
        ivec2 distA = ivec2(pixelA % distSize.x, pixelA / distSize.x);
        ivec2 distB = ivec2(pixelB % distSize.x, pixelB / distSize.x);
        float dA = texelFetch(sNeuronDistance, distA, 0).r;
        float dB = texelFetch(sNeuronDistance, distB, 0).r;
        if (dA >= 0.0 && dB >= 0.0)
            vBranchDistance = mix(dA, dB, t);
    }

    vec4 worldSpacePos = TDDeform(pos);
    gl_Position = TDWorldToProj(worldSpacePos);
    gl_Position.xy += uSubpixelJitter * gl_Position.w;

#ifdef TD_PICKING_ACTIVE
    TDWritePickingValues();
#endif
}