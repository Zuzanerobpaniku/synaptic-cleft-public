#version 300 es
precision highp float;
precision highp int;
layout(location=0) in vec3 P;
layout(location=1) in vec4 Cd;
layout(location=2) in float Neuronid;
layout(location=3) in float SynapseType;
layout(location=4) in vec4 SynapseEnds;
layout(location=5) in vec2 SynapseIds;
layout(location=6) in float GrowthProgress;
layout(location=7) in float FiberAcross;
layout(location=8) in float NeuriteKind;
layout(location=9) in float NeuriteBranchId;
layout(location=10) in float SynapseProgress;
layout(location=11) in float SynapseContactId;
layout(location=12) in float SynapseSourceGrowth;
layout(location=13) in float SynapseTargetGrowth;

uniform float uTime;
uniform highp sampler2D uSynapticData;
uniform vec2 center;
uniform vec2 halfsize;
vec4 fetchData(int i){return texelFetch(uSynapticData,ivec2(i % 256,i / 256),0);}

float sharedDeformationTime()
{
    if ((textureSize(uSynapticData,0).x * textureSize(uSynapticData,0).y) >= 4920)
    {
        return fetchData(3673).z;
    }

    return uTime;
}


out vec3 vSomaColor;
out float vGrowthProgress;
flat out int vSignalNeuronId;
out float vSignalTime;
flat out float vGrowthLevel;

// 32-second neuron activation cycle


float neuronSignalTime(int neuronId)
{
    if (neuronId < 0 || neuronId >= 24)
        return 0.0;

    if ((textureSize(uSynapticData,0).x * textureSize(uSynapticData,0).y) < 4920)
        return 0.0;

    return max(
        fetchData(3720 + neuronId).x,
        0.0
    );
}

float neuronGrowthLevel(int neuronId)
{
    if (neuronId < 0 || neuronId >= 24)
        return 0.0;
    if ((textureSize(uSynapticData,0).x * textureSize(uSynapticData,0).y) < 4920)
        return 0.0;
    int address = 3673 + neuronId * 2;
    return clamp(fetchData(address).w, 0.0, 1.0);
}
out vec3 vLocalPos;




flat out int vNeuriteKind;
flat out int vNeuriteBranchId;

out float vFiberAcross;
flat out float vSynapseType;
flat out float vSynapseDistance;





out float vSynapseProgress;

flat out float vSynapseSourceGrowth;
flat out float vSynapseTargetGrowth;

flat out int vSynapseSourceId;
flat out int vSynapseContactId;
flat out int vSynapseTargetId;

flat out float vSynapseSourceLevel;
flat out float vSynapseTargetLevel;

flat out vec3 vSynapseSourcePos;


vec3 deformNeuron(vec3 inputPos, int neuronId)
{
    vec3 pos = inputPos;

    // Gentle independent motion for 24 neurons
    float t = sharedDeformationTime();
    float phase = float(neuronId) * 2.39996323;


    // SHARED GPU DEFORMATION

    int sharedId = clamp(neuronId, 0, 23);

    vec4 sharedA = vec4(0.0);
    vec4 sharedB = vec4(0.0);

    if ((textureSize(uSynapticData,0).x * textureSize(uSynapticData,0).y) >= 4920)
    {
        int sharedAddress = 3672 + sharedId * 2;

        sharedA = fetchData(sharedAddress);

        sharedB = fetchData(sharedAddress + 1);
    }

    pos.xy += sharedA.xy;

    // ORGANIC BRANCH WAVE
    const vec2 somaCenters[24] = vec2[24](
    vec2(0.37645236, -0.68398451),
    vec2(-0.60742084, -0.39857654),
    vec2(0.63847228, 0.25444726),
    vec2(1.05888483, -0.59480808),
    vec2(-0.21081109, -0.67709200),
    vec2(-0.75967747, 0.00771161),
    vec2(-1.27835288, -0.43367378),
    vec2(0.40468798, 0.06471573),
    vec2(0.83546223, -0.71064179),
    vec2(1.23447529, -0.23530386),
    vec2(-1.09958622, -0.58072842),
    vec2(0.93823479, 0.14936549),
    vec2(0.09781585, 0.68128670),
    vec2(-0.32795718, 0.07493851),
    vec2(-1.07729614, -0.31971801),
    vec2(0.36634800, -0.19464166),
    vec2(-0.35051139, -0.41830988),
    vec2(-0.62915988, 0.62878261),
    vec2(-0.88792565, 0.32994259),
    vec2(-0.90881327, -0.17358416),
    vec2(1.32171305, 0.20159965),
    vec2(0.15376431, 0.26584452),
    vec2(0.92570018, 0.39743987),
    vec2(-0.73157021, -0.67377565)
    );

    int nid = clamp(int(float(neuronId) + 0.5), 0, 23);
    vec2 center = somaCenters[nid];

    vec2 relative = pos.xy - center;
    float distanceFromSoma = length(relative);

    // Suppress movement near the soma
    float influence = smoothstep(0.035, 0.48, distanceFromSoma);

    float waveTime = sharedDeformationTime() * 0.55;
    float branchPhase = float(nid) * 1.618;

    vec2 tangent = normalize(relative + vec2(0.00001));
    vec2 normal = vec2(-tangent.y, tangent.x);

    float waveA = sin(distanceFromSoma * 9.0 - waveTime + branchPhase);
    float waveB = sin(distanceFromSoma * 15.0 + waveTime * 0.73 + branchPhase * 1.4);

    float displacement = (waveA * 0.090 + waveB * 0.038) * influence;

    pos.xy += normal * displacement;

    // ORGANIC BRANCH CURL
    float curlTime = sharedDeformationTime() * 0.22;

    // Gradual rotation away from the soma
    float curlInfluence = smoothstep(
        0.10, 0.85, distanceFromSoma
    );

    float curlAngle =
        sin(curlTime + branchPhase + distanceFromSoma * 3.2) * 0.16
        + sin(curlTime * 0.63 - branchPhase * 0.7
              + distanceFromSoma * 5.1) * 0.07;

    curlAngle *= curlInfluence;

    // Rotate the already-waving position around its soma
    vec2 curlRelative = pos.xy - center;

    float curlCos = cos(curlAngle);
    float curlSin = sin(curlAngle);

    pos.xy = center + vec2(
        curlRelative.x * curlCos - curlRelative.y * curlSin,
        curlRelative.x * curlSin + curlRelative.y * curlCos
    );



    // ORGANIC BRANCH DRIFT
    float driftInfluence = smoothstep(
        0.06, 0.75, distanceFromSoma
    );

    float driftX =
        sin(sharedDeformationTime() * 0.17 + branchPhase * 1.3
            + relative.y * 4.1) * 0.024
        + sin(sharedDeformationTime() * 0.11 - relative.x * 6.3
              + branchPhase) * 0.013;

    float driftY =
        cos(sharedDeformationTime() * 0.14 + branchPhase * 0.8
            + relative.x * 4.7) * 0.024
        + sin(sharedDeformationTime() * 0.09 + relative.y * 5.6
              - branchPhase) * 0.013;

    pos.xy += vec2(driftX, driftY) * driftInfluence;



    // PRECOMPUTED SOMA REPULSION

    pos.xy += sharedA.zw;

    // PRECOMPUTED SOFT HOME ZONES

    pos.xy += sharedB.xy;


    return pos;
}

void main()
{
    vec3 pos = deformNeuron(P, int(Neuronid + 0.5));

    vSynapseDistance = 0.0;
    vSynapseProgress = 0.0;
    vSynapseSourceGrowth = 0.0;
    vSynapseTargetGrowth = 0.0;
    vSynapseSourceId = 0;
    vSynapseTargetId = 0;
    vSynapseSourceLevel = 0.0;
    vSynapseTargetLevel = 0.0;
    vSynapseSourcePos = vec3(0.0);


    if (SynapseType > 0.5 && SynapseType < 1.5)
    {
        int axonId = clamp(int(SynapseIds.x + 0.5), 0, 23);
        int dendriteId = clamp(int(SynapseIds.y + 0.5), 0, 23);
        vSynapseProgress = SynapseProgress;

        vSynapseSourceGrowth = SynapseSourceGrowth;
        vSynapseTargetGrowth = SynapseTargetGrowth;

        vSynapseSourceId = axonId;
        vSynapseTargetId = dendriteId;

        vSynapseSourceLevel = neuronGrowthLevel(axonId);
        vSynapseTargetLevel = neuronGrowthLevel(dendriteId);

        vSynapseSourcePos = vec3(SynapseEnds.xy, 0.0);


        vec3 axonTip = deformNeuron(
            vec3(SynapseEnds.xy, 0.0), axonId
        );

        vec3 dendriteTip = deformNeuron(
            vec3(SynapseEnds.zw, 0.0), dendriteId
        );

        vSynapseDistance = distance(
            axonTip.xy, dendriteTip.xy
        );
    }

    vSynapseType = SynapseType;
    vSynapseContactId = int(round(SynapseContactId));
    vLocalPos = P;
    vFiberAcross = FiberAcross;
    vNeuriteKind = int(round(NeuriteKind));
    vNeuriteBranchId = int(round(NeuriteBranchId));


    // Soma-local coordinates for rounded tissue shading
    if (SynapseType > 1.5)
    {
        int somaId = clamp(int(Neuronid + 0.5), 0, 23);

        const vec2 somaCentersLocal[24] = vec2[24](
            vec2(0.37645236, -0.68398451),
            vec2(-0.60742084, -0.39857654),
            vec2(0.63847228, 0.25444726),
            vec2(1.05888483, -0.59480808),
            vec2(-0.21081109, -0.67709200),
            vec2(-0.75967747, 0.00771161),
            vec2(-1.27835288, -0.43367378),
            vec2(0.40468798, 0.06471573),
            vec2(0.83546223, -0.71064179),
            vec2(1.23447529, -0.23530386),
            vec2(-1.09958622, -0.58072842),
            vec2(0.93823479, 0.14936549),
            vec2(0.09781585, 0.68128670),
            vec2(-0.32795718, 0.07493851),
            vec2(-1.07729614, -0.31971801),
            vec2(0.36634800, -0.19464166),
            vec2(-0.35051139, -0.41830988),
            vec2(-0.62915988, 0.62878261),
            vec2(-0.88792565, 0.32994259),
            vec2(-0.90881327, -0.17358416),
            vec2(1.32171305, 0.20159965),
            vec2(0.15376431, 0.26584452),
            vec2(0.92570018, 0.39743987),
            vec2(-0.73157021, -0.67377565)
        );

        vLocalPos.xy -= somaCentersLocal[somaId];
    }
    vSomaColor = Cd.rgb;
    vGrowthProgress = GrowthProgress;
    vSignalNeuronId = clamp(int(Neuronid + 0.5), 0, 23);
    vSignalTime = neuronSignalTime(vSignalNeuronId);
    vGrowthLevel = neuronGrowthLevel(
        clamp(int(Neuronid + 0.5), 0, 23)
    );

    // TD projection replaced for diagnostic
    gl_Position = vec4((pos.xy-center)/halfsize,0.0,1.0);


}
