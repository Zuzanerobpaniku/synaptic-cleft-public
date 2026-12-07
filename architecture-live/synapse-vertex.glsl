#version 300 es
precision highp float;
precision highp int;
precision highp sampler2D;
layout(location=0) in vec3 localPosition;
uniform mat4 uVP;
vec4 TDPos(){return vec4(localPosition,1.0);}
vec4 TDDeform(vec3 p){return vec4(p,1.0);}
vec4 TDWorldToProj(vec4 p){return uVP*p;}

uniform vec2 uSubpixelJitter;
uniform sampler2D sNeuronData;
uniform sampler2D sSynapseBranch;
uniform sampler2D sNeuronActivation;
uniform float uSynapseClock;
flat out float vSynapseArrival;
flat out float vInstanceTest;

// Normalizovana hlbka v projekcnom priestore
out float vDepth;

void main()
{
    // Identifikator aktualnej instancie
    int segmentID = gl_InstanceID;
    vInstanceTest = float(segmentID % 2);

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

    // Anatomicke suradnice segmentu
    vec3 A = texelFetch(sNeuronData, coordA, 0).xyz;
    vec3 B = texelFetch(sNeuronData, coordB, 0).xyz;

    ivec2 branchSize = textureSize(sSynapseBranch, 0);
    ivec2 branchCoord = ivec2(segmentID % branchSize.x, segmentID / branchSize.x);
    vec4 branchData = texelFetch(sSynapseBranch, branchCoord, 0);
    int neuronIndex = clamp(int(round(branchData.b)), 0, 66);
    int sequenceIndex = int(mod(floor(uSynapseClock / 5.0), 3.0));
    float neuronStart = texelFetch(sNeuronActivation, ivec2(neuronIndex, sequenceIndex), 0).r;
    vSynapseArrival = neuronStart < 0.0 ? 1000.0 : neuronStart + branchData.r;

    // Pozicia bodu na segmente
    float t = TDPos().x;
    vec3 pos = mix(A, B, t);

    // Svetovy priestor
    vec4 worldSpacePos = TDDeform(pos);

    // Projekcny priestor
    vec4 clipSpacePos = TDWorldToProj(worldSpacePos);

    // Normalizovana hlbka
    vDepth = abs(clipSpacePos.w);


    gl_Position = clipSpacePos;
    gl_Position.xy += uSubpixelJitter * gl_Position.w;

#ifdef TD_PICKING_ACTIVE
    TDWritePickingValues();
#endif
}