#version 300 es
precision highp float;
precision highp int;
precision highp sampler2D;
vec4 TDOutputSwizzle(vec4 c){return c;}
uniform float uActivationTime;
flat in float vNeuronTag;
flat in float vNeuronStartTime;
flat in float vColorIndex;
in vec3 vNeuronPos;
in float vBranchDistance;

in vec3 vNeuralNormal;
in vec3 vNeuralWorldPos;

uniform vec4 uNeuralShading;
uniform vec3 uNeuralCameraPos;
out vec4 fragColor;

void main()
{
    int ci = clamp(int(vColorIndex + 0.5), 0, 8);
    vec3 blues[9] = vec3[9](vec3(0.22745,0.52549,1.0),
        vec3(0.41569,0.63922,1.0),
        vec3(0.63137,0.77647,1.0),
        vec3(0.0,0.46667,0.71373),
        vec3(0.20784,0.57255,0.74902),
        vec3(0.45882,0.68235,0.78824),
        vec3(0.058824,0.094118,0.454902),
        vec3(0.231373,0.262745,0.498039),
        vec3(0.450980,0.470588,0.584314));
    vec3 reds[9] = vec3[9](
        vec3(0.850980,0.545098,0.545098),
        vec3(0.831373,0.282353,0.282353),
        vec3(0.756863,0.070588,0.121569),
        vec3(0.874510,0.627451,0.576471),
        vec3(0.894118,0.419608,0.329412),
        vec3(0.901961,0.223529,0.149020),
        vec3(0.788235,0.549020,0.600000),
        vec3(0.764706,0.294118,0.407843),
        vec3(0.619608,0.070588,0.219608)
    );
    vec3 blue = blues[ci];

    // NEURAL SHADING V1.1

    vec3 N = normalize(vNeuralNormal);

    vec3 cameraDelta =
        uNeuralCameraPos - vNeuralWorldPos;

    float cameraDistance =
        length(cameraDelta);

    vec3 V = normalize(cameraDelta);

    vec3 L = normalize(
        vec3(0.35, 0.65, 0.68)
    );

    float diffuse = max(dot(N,L),0.0);

    float rim = pow(
        1.0 - clamp(abs(dot(N,V)),0.0,1.0),
        2.0
    );

    float depth = smoothstep(
        150.0,
        1500.0,
        cameraDistance
    );

    float diffuseFactor = mix(
        1.0,
        diffuse,
        uNeuralShading.x
    );

    float rimFactor =
        1.0 + rim * uNeuralShading.y;

    float depthFactor =
        1.0 - depth * uNeuralShading.z;

    blue *= diffuseFactor *
            rimFactor *
            depthFactor;

    // END NEURAL SHADING V1.1
    vec3 red1 = reds[ci];
    vec3 yellows[9] = vec3[9](
        vec3(0.847059,0.780392,0.478431),
        vec3(0.921569,0.823529,0.309804),
        vec3(1.000000,0.823529,0.101961),
        vec3(0.850980,0.737255,0.513725),
        vec3(0.909804,0.725490,0.305882),
        vec3(1.000000,0.725490,0.137255),
        vec3(0.776471,0.788235,0.541176),
        vec3(0.850980,0.878431,0.352941),
        vec3(0.913725,0.960784,0.168627)
    );
    vec3 yellow = yellows[ci];
    float elapsed = mod(uActivationTime, 5.0);
    float startTime = vNeuronStartTime;
    float zMin = -375.504;
    float zMax = 458.544;
    vec3 activatedColor = red1;

    if (vNeuronTag >= 1.5 && vNeuronTag < 6.5)
    {
        zMin = -399.568;
        zMax = 461.616;
        activatedColor = red1;
    }
    else if (vNeuronTag >= 6.5)
    {
        zMin = -376.016;
        zMax = 502.064;
        activatedColor = red1;
    }

    float progress = clamp(elapsed - startTime, 0.0, 1.0);
    float normalizedZ = clamp((vNeuronPos.z - zMin) / (zMax - zMin), 0.0, 1.0);
    if (vBranchDistance >= 0.0)
        normalizedZ = vBranchDistance;
    float distanceToFront = normalizedZ - progress;
    float frontAA = clamp(
        fwidth(distanceToFront) * 0.5,
        0.00001,
        0.005
    );

    vec3 color = blue;
    if (vNeuronStartTime >= 0.0 && elapsed >= startTime)
    {
        float activationEdge = 1.0 - smoothstep(
            -frontAA,
            frontAA,
            distanceToFront
        );
        color = mix(blue, activatedColor, activationEdge);
        if (elapsed < startTime + 1.0)
        {
            float wave = 1.0 - smoothstep(0.0, 0.06, abs(distanceToFront));
            color = mix(color, yellow, wave);
        }
    }

    // Postupne doznievanie aktivacie podla poradia neuronov.
    if (vNeuronStartTime >= 0.0) {
        float fadeStart = vNeuronStartTime;
        float fadeEnd = fadeStart + 4.0;
        float fade = smoothstep(fadeStart, fadeEnd, elapsed);
        color = mix(color, blue, fade);
    }
    fragColor = TDOutputSwizzle(vec4(color, 1.0));
}