#version 300 es
precision highp float; precision highp int;
in vec3 P;

// ========================================================
// SYNAPTIC RESONANCE
// Parametric stochastic L-system
// Network Kuramoto dynamics
// ========================================================

uniform vec4 uMotion;
uniform vec4 uControl;
uniform vec4 uField;

uniform vec4 uPhase0;
uniform vec4 uPhase1;
uniform vec4 uPhase2;
uniform vec4 uPhase3;

uniform vec4 uActivity0;
uniform vec4 uActivity1;
uniform vec4 uActivity2;
uniform vec4 uActivity3;

in vec4 identity;
in vec4 growthData;
in vec4 morphology;
in vec4 branchTiming;
in vec4 branchMeta;
in vec4 neuronCenter;

out highp vec4 vColor;
out highp vec4 vSignalData;
out highp float vBranchProgress;
out highp vec4 vMusicalEmission;
out highp float vLineWidth;

const float TAU = 6.28318530718;

// ========================================================
// PACKED NEURON PARAMETERS
// ========================================================

float phaseAt(int id)
{
    id = clamp(id, 0, 15);

    mat4 phases = mat4(
        uPhase0,
        uPhase1,
        uPhase2,
        uPhase3
    );

    return phases[id >> 2][id & 3];
}

float activityAt(int id)
{
    id = clamp(id, 0, 15);

    mat4 activity = mat4(
        uActivity0,
        uActivity1,
        uActivity2,
        uActivity3
    );

    return clamp(
        activity[id >> 2][id & 3],
        0.0,
        1.0
    );
}

// ========================================================
// ORGANIC NEURON GROWTH
// ========================================================

float organicGrowth(int id, float globalGrowth)
{
    id = clamp(id, 0, 15);

    float pairID = float(id >> 1);
    float member = float(id & 1);

    float pairSeed = fract(
        sin(pairID * 127.1 + 17.3)
        * 43758.5453
    );

    float neuronSeed = fract(
        sin(float(id) * 73.7 + 5.1)
        * 43758.5453
    );

    float delay =
        pairSeed * 0.22
        + member * 0.035;

    float finish =
        0.82 + neuronSeed * 0.18;

    float progress = clamp(
        (globalGrowth - delay)
        / max(finish - delay, 0.001),
        0.0,
        1.0
    );

    float organic =
        progress * progress
        * (3.0 - 2.0 * progress);

    return mix(
        progress,
        organic,
        0.75
    );
}

float neuronGrowth(int id)
{
    return mix(uControl.y, 1.0, activityAt(id));
}

// ========================================================
// SHARED OSCILLATORY FIELD
// ========================================================



struct Field
{
    vec4 angles;
    float shimmer;
    float seed;
};

Field prepareField(vec3 p)
{
    Field f;

    float x = p.x * uMotion.z;

    f.angles = vec4(
        x,
        x * 2.0 + p.y * 0.65,
        x * 3.0 + p.y * 1.2,
        p.y * 2.0 + x * 0.5
    );

    f.seed = 0.0;
    f.shimmer = p.x * 8.0 - p.y * 4.0 + uMotion.x * 1.8;
    return f;
}

vec2 displacement(
    int id,
    float activity,
    Field f
)
{
    float theta = phaseAt(id);

    vec4 angles = f.angles
        - theta * vec4(
            1.0, 2.0, 3.0, 1.0
        );

    vec4 waves = sin(angles);

    float amplitude =
        uMotion.y
        * mix(0.70, 1.0, activity);

    float macro =
        waves.x * amplitude;

    float meso =
        uControl.z * (
            waves.y * 0.64
            + waves.z * 0.26
        );

    float micro =
        uControl.z
        * sin(f.shimmer + fract(sin(float(id) * 73.7 + 5.1) * 43758.5453) * TAU)
        * 0.22;

    return vec2(
        waves.w * 0.025 * uControl.z,
        macro + meso + micro
    );
}

// ========================================================
// MAIN
// ========================================================


const vec3 NEUTRAL_PALETTE[24] = vec3[24](
    vec3(0.34901961, 0.43137255, 0.36078431),
    vec3(0.53725490, 0.60784314, 0.54117647),
    vec3(0.72549020, 0.78823529, 0.72941176),
    vec3(0.44313725, 0.38431373, 0.33725490),
    vec3(0.63921569, 0.58039216, 0.52549020),
    vec3(0.81568627, 0.76078431, 0.70980392),
    vec3(0.29019608, 0.38039216, 0.44705882),
    vec3(0.47058824, 0.55294118, 0.60784314),
    vec3(0.67450980, 0.74901961, 0.80000000),
    vec3(0.42352941, 0.34901961, 0.43529412),
    vec3(0.61176471, 0.53725490, 0.61176471),
    vec3(0.80392157, 0.72549020, 0.80784314),
    vec3(0.50980392, 0.45098039, 0.34509804),
    vec3(0.70588235, 0.64705882, 0.54509804),
    vec3(0.87843137, 0.81960784, 0.71372549),
    vec3(0.50588235, 0.29803922, 0.23137255),
    vec3(0.71764706, 0.47450980, 0.38823529),
    vec3(0.86666667, 0.68627451, 0.60784314),
    vec3(0.47450980, 0.35294118, 0.37647059),
    vec3(0.67843137, 0.55686275, 0.56862745),
    vec3(0.84313725, 0.72549020, 0.73725490),
    vec3(0.44705882, 0.48627451, 0.52156863),
    vec3(0.65882353, 0.68627451, 0.70980392),
    vec3(0.84313725, 0.87058824, 0.89019608)
);


vec3 neutralColor(
    int pairID,
    int neuronType,
    float depth
)
{
    pairID = clamp(pairID, 0, 7);

    int shade = clamp(neuronType, 0, 1);

    if (depth >= 2.0)
    {
        shade = 2;
    }

    return NEUTRAL_PALETTE[
        pairID * 3 + shade
    ];
}

































uniform highp sampler2D signalTex;
vec4 sig(int i){return texelFetch(signalTex,ivec2(i,0),0);}
const vec3 SIGNAL_PALETTE[32] = vec3[32](
vec3(0.22745098,0.52549020,1.00000000),
vec3(0.14117647,0.33333333,0.78039216),
vec3(0.14901961,0.23529412,0.56862745),
vec3(0.00000000,0.55294118,0.80784314),
vec3(0.18823529,0.27843137,0.65882353),
vec3(0.09019608,0.35294118,0.50196078),
vec3(0.39215686,0.56078431,0.69019608),
vec3(0.27058824,0.27058824,0.78039216),
vec3(1.00000000,0.78431373,0.11764706),
vec3(0.91372549,0.64313725,0.00000000),
vec3(0.95686275,0.93725490,0.33333333),
vec3(0.78823529,0.60392157,0.19607843),
vec3(0.96470588,0.85490196,0.52549020),
vec3(0.84313725,0.90980392,0.29019608),
vec3(0.87450980,0.68627451,0.34117647),
vec3(0.96078431,0.89019608,0.62745098),
vec3(0.61568627,0.30588235,0.86666667),
vec3(0.39607843,0.19607843,0.78823529),
vec3(0.75294118,0.35686275,0.89019608),
vec3(0.53725490,0.33333333,0.72156863),
vec3(0.69411765,0.62745098,0.94901961),
vec3(0.31764706,0.14901961,0.55686275),
vec3(0.70588235,0.23137255,0.64705882),
vec3(0.46666667,0.43921569,0.84313725),
vec3(0.75294118,0.02745098,0.02745098),
vec3(0.89411765,0.27843137,0.16078431),
vec3(0.64705882,0.10588235,0.25882353),
vec3(0.93333333,0.40784314,0.34509804),
vec3(0.51764706,0.14509804,0.22745098),
vec3(0.87843137,0.17254902,0.22352941),
vec3(0.71372549,0.30196078,0.22352941),
vec3(0.83921569,0.32549020,0.45098039)
);
const float SIGNAL_DISTANCE[512] = float[512](
0.000000,1.000000,1.538462,1.428571,3.076923,2.500000,4.333333,4.038462,5.871795,5.576923,5.833333,6.833333,7.371795,7.261905,8.910256,8.333333,
2.500000,3.500000,1.428571,1.818182,1.000000,0.000000,2.538462,1.818182,4.076923,3.500000,3.333333,4.333333,4.871795,4.761905,6.410256,5.833333,
5.833333,6.410256,4.761905,5.151515,4.333333,3.333333,3.076923,4.076923,1.538462,2.538462,0.000000,1.000000,1.538462,1.428571,3.076923,2.500000,
8.333333,8.910256,7.261905,7.651515,6.833333,5.833333,5.576923,6.151515,4.038462,4.333333,2.500000,3.500000,1.428571,1.818182,1.000000,0.000000,
3.076923,4.076923,1.538462,2.538462,0.000000,1.000000,1.538462,1.428571,3.076923,2.500000,4.333333,4.038462,5.871795,5.576923,5.833333,6.833333,
5.576923,4.761905,4.038462,5.038462,2.500000,3.500000,1.428571,1.818182,1.000000,0.000000,2.538462,1.818182,4.076923,3.500000,3.333333,4.333333,
8.910256,8.095238,7.371795,8.228438,5.833333,6.410256,4.761905,5.151515,4.333333,3.333333,3.076923,4.076923,1.538462,2.538462,0.000000,1.000000,
1.428571,1.818182,1.000000,0.000000,2.538462,1.818182,4.076923,3.500000,5.615385,5.038462,5.151515,6.151515,6.689977,6.580087,8.228438,7.651515,
6.833333,5.833333,5.576923,6.151515,4.038462,4.333333,2.500000,3.500000,1.428571,1.818182,1.000000,0.000000,2.538462,1.818182,4.076923,3.500000,
0.000000,1.000000,1.538462,1.428571,3.076923,2.500000,4.333333,4.038462,5.871795,5.576923,5.833333,6.833333,7.371795,7.261905,8.910256,8.333333,
2.500000,3.500000,1.428571,1.818182,1.000000,0.000000,2.538462,1.818182,4.076923,3.500000,3.333333,4.333333,4.871795,4.761905,6.410256,5.833333,
5.833333,6.410256,4.761905,5.151515,4.333333,3.333333,3.076923,4.076923,1.538462,2.538462,0.000000,1.000000,1.538462,1.428571,3.076923,2.500000,
8.333333,8.910256,7.261905,7.651515,6.833333,5.833333,5.576923,6.151515,4.038462,4.333333,2.500000,3.500000,1.428571,1.818182,1.000000,0.000000,
3.076923,4.076923,1.538462,2.538462,0.000000,1.000000,1.538462,1.428571,3.076923,2.500000,4.333333,4.038462,5.871795,5.576923,5.833333,6.833333,
5.576923,4.761905,4.038462,5.038462,2.500000,3.500000,1.428571,1.818182,1.000000,0.000000,2.538462,1.818182,4.076923,3.500000,3.333333,4.333333,
8.910256,8.095238,7.371795,8.228438,5.833333,6.410256,4.761905,5.151515,4.333333,3.333333,3.076923,4.076923,1.538462,2.538462,0.000000,1.000000,
4.333333,3.333333,3.076923,4.076923,1.538462,2.538462,0.000000,1.000000,1.538462,1.428571,3.076923,2.500000,4.615385,4.038462,4.761905,5.576923,
6.833333,5.833333,5.576923,6.151515,4.038462,4.333333,2.500000,3.500000,1.428571,1.818182,1.000000,0.000000,2.538462,1.818182,4.076923,3.500000,
0.000000,1.000000,1.538462,1.428571,3.076923,2.500000,4.333333,4.038462,5.871795,5.576923,5.833333,6.833333,7.371795,7.261905,8.910256,8.333333,
2.500000,3.500000,1.428571,1.818182,1.000000,0.000000,2.538462,1.818182,4.076923,3.500000,3.333333,4.333333,4.871795,4.761905,6.410256,5.833333,
5.833333,6.410256,4.761905,5.151515,4.333333,3.333333,3.076923,4.076923,1.538462,2.538462,0.000000,1.000000,1.538462,1.428571,3.076923,2.500000,
8.333333,8.910256,7.261905,7.651515,6.833333,5.833333,5.576923,6.151515,4.038462,4.333333,2.500000,3.500000,1.428571,1.818182,1.000000,0.000000,
3.076923,4.076923,1.538462,2.538462,0.000000,1.000000,1.538462,1.428571,3.076923,2.500000,4.333333,4.038462,5.871795,5.576923,5.833333,6.833333,
5.576923,4.761905,4.038462,5.038462,2.500000,3.500000,1.428571,1.818182,1.000000,0.000000,2.538462,1.818182,4.076923,3.500000,3.333333,4.333333,
1.000000,0.000000,2.538462,1.818182,4.076923,3.500000,3.333333,4.333333,4.871795,4.761905,6.410256,5.833333,7.948718,7.371795,8.095238,8.910256,
4.333333,3.333333,3.076923,4.076923,1.538462,2.538462,0.000000,1.000000,1.538462,1.428571,3.076923,2.500000,4.615385,4.038462,4.761905,5.576923,
6.833333,5.833333,5.576923,6.151515,4.038462,4.333333,2.500000,3.500000,1.428571,1.818182,1.000000,0.000000,2.538462,1.818182,4.076923,3.500000,
0.000000,1.000000,1.538462,1.428571,3.076923,2.500000,4.333333,4.038462,5.871795,5.576923,5.833333,6.833333,7.371795,7.261905,8.910256,8.333333,
2.500000,3.500000,1.428571,1.818182,1.000000,0.000000,2.538462,1.818182,4.076923,3.500000,3.333333,4.333333,4.871795,4.761905,6.410256,5.833333,
5.833333,6.410256,4.761905,5.151515,4.333333,3.333333,3.076923,4.076923,1.538462,2.538462,0.000000,1.000000,1.538462,1.428571,3.076923,2.500000,
8.333333,8.910256,7.261905,7.651515,6.833333,5.833333,5.576923,6.151515,4.038462,4.333333,2.500000,3.500000,1.428571,1.818182,1.000000,0.000000,
3.076923,4.076923,1.538462,2.538462,0.000000,1.000000,1.538462,1.428571,3.076923,2.500000,4.333333,4.038462,5.871795,5.576923,5.833333,6.833333
);

vec4 signalAt(int i)
{
    switch(i)
    {
case 0: return sig(0);
case 1: return sig(1);
case 2: return sig(2);
case 3: return sig(3);
case 4: return sig(4);
case 5: return sig(5);
case 6: return sig(6);
case 7: return sig(7);
case 8: return sig(8);
case 9: return sig(9);
case 10: return sig(10);
case 11: return sig(11);
case 12: return sig(12);
case 13: return sig(13);
case 14: return sig(14);
case 15: return sig(15);
case 16: return sig(16);
case 17: return sig(17);
case 18: return sig(18);
case 19: return sig(19);
case 20: return sig(20);
case 21: return sig(21);
case 22: return sig(22);
case 23: return sig(23);
case 24: return sig(24);
case 25: return sig(25);
case 26: return sig(26);
case 27: return sig(27);
case 28: return sig(28);
case 29: return sig(29);
case 30: return sig(30);
case 31: return sig(31);

    }
    return vec4(0.0);
}


float signalHash(float x)
{
    return fract(sin(x*127.1+311.7)*43758.5453);
}

float signalWave(int i, float t, float x, float p)
{
    float q = x*12.0;
    float a = 6.2831853*p;

    switch(i)
    {
        // DETROIT

        case 0:
            return exp(-t*8.0)*sin(q-t*24.0);

        case 1:
            return exp(-t*5.0)*sin(q*1.5-t*32.0);

        case 2:
            return exp(-t*12.0)
                *pow(abs(sin(q*4.0-t*70.0)),8.0);

        case 3:
            return tanh(2.5*sin(q*.6-a));

        case 4:
            return (
                sin(q-a)
                +.5*sin(q*1.25-a)
                +.33*sin(q*1.5-a)
            )/1.83;

        case 5:
            return step(
                .65,
                fract(p*5.0-x*3.0)
            )*sin(q-a);

        case 6:
            return sin(q-t*(8.0+22.0*t));

        case 7:
            return sin(q-a+2.0*sin(a*3.0));

        // MINIMAL

        case 8:
            return exp(-t*7.0)
                *step(.72,fract(q*.2-t*5.0));

        case 9:
            return exp(-t*16.0)
                *pow(abs(sin(q*3.0)),12.0);

        case 10:
            return sin(q-a+1.8*sin(q*.5-a));

        case 11:
            return sin(q-a*3.0)*sin(q*.8-a*4.0);

        case 12:
            return exp(-t*22.0)*sin(q*2.0-t*40.0);

        case 13:
            return (
                signalHash(floor(q*3.0)+floor(t*40.0))
                *2.0-1.0
            )*exp(-t*6.0);

        case 14:
            return sin(q*.25-a);

        case 15:
            return exp(-t*9.0)*sin(q-t*48.0);

        // ACID PSYTRANCE

        case 16:
            return sin(q-a+3.0*sin(a*2.0+q*.4));

        case 17:
            return pow(
                abs(sin(q*2.0-a*8.0)),
                10.0
            );

        case 18:
            return (
                signalHash(floor(q)+floor(t*30.0))
                *2.0-1.0
            )*step(.45,fract(p*12.0));

        case 19:
            return exp(-t*6.0)
                *tanh(4.0*sin(q-t*25.0));

        case 20:
            return exp(-t*3.0)*sin(q*.7-t*12.0);

        case 21:
            return sin(q-t*12.0-t*t*35.0);

        case 22:
            return sin(q*.7-a)
                *(.5+.5*sin(a*8.0));

        case 23:
            return exp(-t*8.0)*(
                signalHash(floor(q*4.0)+floor(t*50.0))
                *2.0-1.0
            );

        // ANALOG

        case 24:
            return tanh(
                2.0*(sin(q*.5-a)+.4*sin(q-a*2.0))
            );

        case 25:
            return (
                exp(-abs(t-.02)*80.0)
                +exp(-abs(t-.045)*80.0)
                +exp(-abs(t-.075)*80.0)
            )*sin(q*2.0);

        case 26:
            return (
                signalHash(floor(q*2.0)+floor(t*35.0))
                -signalHash(floor(q*2.0)-1.0+floor(t*35.0))
            )*exp(-t*12.0);

        case 27:
            return exp(-t*8.0)*sin(q*.8-t*28.0);

        case 28:
            return exp(-t*4.0)*sin(q*1.4-t*18.0);

        case 29:
            return sin(q-floor(p*8.0)*.785398);

        case 30:
            return exp(-t*7.0)*(
                .5*sin(q-t*30.0)
                +signalHash(floor(q*3.0)+floor(t*45.0))
                -.5
            );

        case 31:
            return sin(q-a)*cos(q*1.3-a*1.5);
    }

    return 0.0;
}

struct SignalField
{
    float deformation;
    vec3 emission;
    float energy;
};



const float SIGNAL_GAIN[32] = float[32](

    // DETROIT
    1.50,1.25,0.65,1.45,
    1.10,0.95,1.35,1.15,

    // MINIMAL
    1.35,0.60,1.15,1.10,
    0.95,0.65,1.40,0.85,

    // ACID
    1.40,0.65,1.00,1.65,
    0.75,1.30,1.50,1.15,

    // ANALOG
    1.40,1.10,0.60,1.50,
    0.75,1.05,1.15,1.25
);

SignalField evaluateSignals(
    int nid,
    float distanceAlong,
    float theta
)
{
    SignalField result;

    result.deformation = 0.0;
    result.emission = vec3(0.0);
    result.energy = 0.0;

    float coupling =
        clamp(sig(32).x,0.0,1.0);

    float reach =
        .15 + coupling*9.0;

    for(int i=0;i<32;i++)
    {
        vec4 s = sig(i);

        if(s.x < .5)
            continue;

        float d =
            SIGNAL_DISTANCE[
                i*16+clamp(nid,0,15)
            ];

        if(d > reach)
            continue;

        float delay =
            d*.045
            +distanceAlong*.085;

        

        // Four recent events.
        // Select the strongest local wavefront.

        vec4 ages = sig(33+i);

        float t = -1.0;
        float bestEnvelope = -1.0;

        for(int h=0;h<4;h++)
        {
            float candidate =
                ages[h]-delay;

            if(
                candidate<0.0
                ||candidate>.65
            )
                continue;

            float q =
                (candidate-.045)/.055;

            float candidateEnvelope =
                .72*exp(-q*q)
                +.28*exp(-candidate*7.0)
                *smoothstep(
                    0.0,.025,candidate
                );

            if(
                candidateEnvelope
                >bestEnvelope
            )
            {
                bestEnvelope =
                    candidateEnvelope;

                t = candidate;
            }
        }
        

        if(t < 0.0 || t > .65)
            continue;

        // Localized travelling wavefront.

        float frontDistance =
            (t-.045)/.055;

        float front =
            exp(-frontDistance*frontDistance);

        // Decaying signal trail.

        float tail =
            exp(-t*7.0)
            *smoothstep(0.0,.025,t);

        float envelope =
            .72*front+.28*tail;

        // Graph-based spatial attenuation.

        float spatial =
            exp(
                -d/(.5+coupling*5.0)
            );

        float strength =
            max(s.y,.32);

        // Preserve all 32 mathematical transformations.

        float w = signalWave(
            i,
            t,
            distanceAlong+theta*.03,
            s.w
        );

        float energy =
            spatial*envelope*strength;

        // Individual deformation amplitude.

        result.deformation +=
            w*energy*SIGNAL_GAIN[i];

        float light =
            energy*(.25+.75*abs(w));

        // Preserve the original signal palette
        // while increasing saturation.

        vec3 c = SIGNAL_PALETTE[i];

        float luminance =
            dot(
                c,
                vec3(.2126,.7152,.0722)
            );

        c = clamp(
            mix(vec3(luminance),c,1.35),
            0.0,
            1.0
        );

        // Increased signal intensity.

        result.emission +=
            c*light*2.5;

        result.energy +=
            light*2.5;
    }

    // Limit extreme deformation.

    result.deformation =
        tanh(result.deformation)*.42;

    // Prevent excessive accumulation.

    result.emission /=
        max(1.0,result.energy*.65);

    result.energy =
        clamp(result.energy,0.0,1.0);

    return result;
}


// ========================================
// K7 - SPATIAL SEPARATION
// ========================================

float spatialSeparation(int id)
{
    id = clamp(id, 0, 15);

    int pairID = id >> 1;
    int member = id & 1;

    const float pairSpread[8] = float[8](
        0.85,
        1.45,
        1.05,
        1.75,
        1.25,
        1.85,
        1.15,
        1.60
    );

    float direction =
        member == 0 ? 1.0 : -1.0;

    float separation =
        clamp(uMotion.w, 0.0, 1.0);

    return direction
        * pairSpread[pairID]
        * separation;
}



// =============================================
// INDEPENDENT_K7_MORPHOLOGY
// =============================================

vec2 integratedMorphology(
    vec2 p,
    vec2 center,
    int nid
)
{
    vec2 q = p-center;

    float seed = float(nid)*2.39996323;

    float individuality =
        1.0+0.14*sin(seed);

    float longitudinal =
        q.x*2.65*individuality
        +q.y*(0.45+0.18*cos(seed));

    float rawX =
        center.x+longitudinal;

    float x = rawX/pow(
        1.0+pow(abs(rawX)/5.25,6.0),
        1.0/6.0
    );

    float density =
        0.72+0.28*sin(
            x*1.9+seed*0.35
        );

    float y =
        center.y*0.18
        +q.y*0.30*density;

    return vec2(x,y);
}



const float LIGHT_SPEED = 4.0;
const float LIGHT_WIDTH = 0.32;
const float LIGHT_GAIN = 3.2;

const float LIGHT_ROUTE[512] = float[512](
0.00000000, 0.47941627, 1.21178800, 1.45800442, 2.67474910, 2.70103390, 3.86322614, 3.91977807,
5.33839787, 5.42880172, 6.10008613, 6.73028006, 7.46884917, 7.50517198, 8.65925077, 8.73243012,
2.70103390, 2.91822632, 1.61379770, 1.49008611, 0.49279403, 0.00000000, 1.82338883, 1.22523524,
3.29856056, 2.73425890, 3.39905222, 4.03004664, 4.76781527, 4.80413808, 5.96470794, 6.03139622,
6.10008613, 6.14744458, 5.01284993, 4.88913833, 3.89184625, 3.39905222, 2.76363471, 3.45054159,
1.28846298, 1.94456452, 0.00000000, 0.63099442, 1.36876304, 1.40508585, 2.93253080, 2.63234400,
8.73243012, 8.71392782, 7.64519393, 7.52148233, 6.52419025, 6.03139622, 5.33011794, 5.42577468,
3.85494622, 3.91675103, 2.63234400, 2.50455124, 1.62090994, 1.35120527, 0.68630199, 0.00000000,
2.67474910, 3.15416537, 1.46296110, 1.98288014, 0.00000000, 0.49279403, 1.33059480, 1.40078615,
2.80576653, 2.78022028, 3.89184625, 4.19764873, 5.26060930, 5.29693211, 6.01066932, 6.52419025,
5.42880172, 5.03816455, 4.21701373, 4.22434500, 2.78022028, 2.73425890, 1.65435468, 1.50902365,
0.65610154, 0.00000000, 1.94456452, 1.42597800, 3.22839048, 2.57932396, 3.23044904, 3.91675103,
8.65925077, 8.26861360, 7.44746277, 7.45479404, 6.01066932, 5.96470794, 4.88480372, 4.73947269,
3.88655058, 3.23044904, 2.93253080, 3.19085323, 1.56376775, 2.03750726, 0.00000000, 0.68630199,
1.45800442, 1.42814021, 0.54691179, 0.00000000, 1.98288014, 1.49008611, 3.31347494, 2.71532135,
4.78864667, 4.22434500, 4.88913833, 5.52013275, 6.25790137, 6.29422418, 7.45479404, 7.52148233,
6.73028006, 6.25086380, 5.64299173, 5.52013275, 4.19764873, 4.03004664, 2.86705393, 2.93500165,
1.51169973, 1.42597800, 0.63099442, 0.00000000, 1.80241248, 1.15334596, 3.19085323, 2.50455124,
0.00000000, 0.47941627, 1.21178800, 1.45800442, 2.67474910, 2.70103390, 3.86322614, 3.91977807,
5.33839787, 5.42880172, 6.10008613, 6.73028006, 7.46884917, 7.50517198, 8.65925077, 8.73243012,
2.70103390, 2.91822632, 1.61379770, 1.49008611, 0.49279403, 0.00000000, 1.82338883, 1.22523524,
3.29856056, 2.73425890, 3.39905222, 4.03004664, 4.76781527, 4.80413808, 5.96470794, 6.03139622,
6.10008613, 6.14744458, 5.01284993, 4.88913833, 3.89184625, 3.39905222, 2.76363471, 3.45054159,
1.28846298, 1.94456452, 0.00000000, 0.63099442, 1.36876304, 1.40508585, 2.93253080, 2.63234400,
8.73243012, 8.71392782, 7.64519393, 7.52148233, 6.52419025, 6.03139622, 5.33011794, 5.42577468,
3.85494622, 3.91675103, 2.63234400, 2.50455124, 1.62090994, 1.35120527, 0.68630199, 0.00000000,
2.67474910, 3.15416537, 1.46296110, 1.98288014, 0.00000000, 0.49279403, 1.33059480, 1.40078615,
2.80576653, 2.78022028, 3.89184625, 4.19764873, 5.26060930, 5.29693211, 6.01066932, 6.52419025,
5.42880172, 5.03816455, 4.21701373, 4.22434500, 2.78022028, 2.73425890, 1.65435468, 1.50902365,
0.65610154, 0.00000000, 1.94456452, 1.42597800, 3.22839048, 2.57932396, 3.23044904, 3.91675103,
8.65925077, 8.26861360, 7.44746277, 7.45479404, 6.01066932, 5.96470794, 4.88480372, 4.73947269,
3.88655058, 3.23044904, 2.93253080, 3.19085323, 1.56376775, 2.03750726, 0.00000000, 0.68630199,
3.86322614, 3.38380987, 2.79355590, 3.31347494, 1.33059480, 1.82338883, 0.00000000, 0.68690689,
1.47517173, 1.65435468, 2.76363471, 2.86705393, 4.13239775, 3.97891267, 4.88480372, 5.33011794,
6.73028006, 6.25086380, 5.64299173, 5.52013275, 4.19764873, 4.03004664, 2.86705393, 2.93500165,
1.51169973, 1.42597800, 0.63099442, 0.00000000, 1.80241248, 1.15334596, 3.19085323, 2.50455124,
0.00000000, 0.47941627, 1.21178800, 1.45800442, 2.67474910, 2.70103390, 3.86322614, 3.91977807,
5.33839787, 5.42880172, 6.10008613, 6.73028006, 7.46884917, 7.50517198, 8.65925077, 8.73243012,
2.70103390, 2.91822632, 1.61379770, 1.49008611, 0.49279403, 0.00000000, 1.82338883, 1.22523524,
3.29856056, 2.73425890, 3.39905222, 4.03004664, 4.76781527, 4.80413808, 5.96470794, 6.03139622,
6.10008613, 6.14744458, 5.01284993, 4.88913833, 3.89184625, 3.39905222, 2.76363471, 3.45054159,
1.28846298, 1.94456452, 0.00000000, 0.63099442, 1.36876304, 1.40508585, 2.93253080, 2.63234400,
8.73243012, 8.71392782, 7.64519393, 7.52148233, 6.52419025, 6.03139622, 5.33011794, 5.42577468,
3.85494622, 3.91675103, 2.63234400, 2.50455124, 1.62090994, 1.35120527, 0.68630199, 0.00000000,
2.67474910, 3.15416537, 1.46296110, 1.98288014, 0.00000000, 0.49279403, 1.33059480, 1.40078615,
2.80576653, 2.78022028, 3.89184625, 4.19764873, 5.26060930, 5.29693211, 6.01066932, 6.52419025,
5.42880172, 5.03816455, 4.21701373, 4.22434500, 2.78022028, 2.73425890, 1.65435468, 1.50902365,
0.65610154, 0.00000000, 1.94456452, 1.42597800, 3.22839048, 2.57932396, 3.23044904, 3.91675103,
0.47941627, 0.00000000, 1.69120426, 1.42814021, 3.15416537, 2.91822632, 3.38380987, 4.07071676,
4.85898160, 5.03816455, 6.14744458, 6.25086380, 7.51620762, 7.36272254, 8.26861360, 8.71392782,
3.86322614, 3.38380987, 2.79355590, 3.31347494, 1.33059480, 1.82338883, 0.00000000, 0.68690689,
1.47517173, 1.65435468, 2.76363471, 2.86705393, 4.13239775, 3.97891267, 4.88480372, 5.33011794,
6.73028006, 6.25086380, 5.64299173, 5.52013275, 4.19764873, 4.03004664, 2.86705393, 2.93500165,
1.51169973, 1.42597800, 0.63099442, 0.00000000, 1.80241248, 1.15334596, 3.19085323, 2.50455124,
0.00000000, 0.47941627, 1.21178800, 1.45800442, 2.67474910, 2.70103390, 3.86322614, 3.91977807,
5.33839787, 5.42880172, 6.10008613, 6.73028006, 7.46884917, 7.50517198, 8.65925077, 8.73243012,
2.70103390, 2.91822632, 1.61379770, 1.49008611, 0.49279403, 0.00000000, 1.82338883, 1.22523524,
3.29856056, 2.73425890, 3.39905222, 4.03004664, 4.76781527, 4.80413808, 5.96470794, 6.03139622,
6.10008613, 6.14744458, 5.01284993, 4.88913833, 3.89184625, 3.39905222, 2.76363471, 3.45054159,
1.28846298, 1.94456452, 0.00000000, 0.63099442, 1.36876304, 1.40508585, 2.93253080, 2.63234400,
8.73243012, 8.71392782, 7.64519393, 7.52148233, 6.52419025, 6.03139622, 5.33011794, 5.42577468,
3.85494622, 3.91675103, 2.63234400, 2.50455124, 1.62090994, 1.35120527, 0.68630199, 0.00000000,
2.67474910, 3.15416537, 1.46296110, 1.98288014, 0.00000000, 0.49279403, 1.33059480, 1.40078615,
2.80576653, 2.78022028, 3.89184625, 4.19764873, 5.26060930, 5.29693211, 6.01066932, 6.52419025
);
const float LIGHT_EDGE[256] = float[256](
0.00000000, 0.47941627, 1.21178800, 1.45800442, 0.00000000, 2.70103390, 0.00000000, 0.00000000,
0.00000000, 0.00000000, 0.00000000, 0.00000000, 0.00000000, 0.00000000, 0.00000000, 0.00000000,
0.47941627, 0.00000000, 0.00000000, 1.42814021, 0.00000000, 0.00000000, 3.38380987, 0.00000000,
0.00000000, 0.00000000, 0.00000000, 0.00000000, 0.00000000, 0.00000000, 0.00000000, 0.00000000,
1.21178800, 0.00000000, 0.00000000, 0.54691179, 1.46296110, 1.61379770, 0.00000000, 2.70799008,
0.00000000, 0.00000000, 0.00000000, 0.00000000, 0.00000000, 0.00000000, 0.00000000, 0.00000000,
1.45800442, 1.42814021, 0.54691179, 0.00000000, 0.00000000, 1.49008611, 0.00000000, 0.00000000,
0.00000000, 0.00000000, 0.00000000, 0.00000000, 0.00000000, 0.00000000, 0.00000000, 0.00000000,
0.00000000, 0.00000000, 1.46296110, 0.00000000, 0.00000000, 0.49279403, 1.33059480, 1.40078615,
0.00000000, 2.78022028, 0.00000000, 0.00000000, 0.00000000, 0.00000000, 0.00000000, 0.00000000,
2.70103390, 0.00000000, 1.61379770, 1.49008611, 0.49279403, 0.00000000, 0.00000000, 1.22523524,
0.00000000, 0.00000000, 3.39905222, 0.00000000, 0.00000000, 0.00000000, 0.00000000, 0.00000000,
0.00000000, 3.38380987, 0.00000000, 0.00000000, 1.33059480, 0.00000000, 0.00000000, 0.68690689,
1.47517173, 1.65435468, 0.00000000, 2.86705393, 0.00000000, 0.00000000, 0.00000000, 0.00000000,
0.00000000, 0.00000000, 2.70799008, 0.00000000, 1.40078615, 1.22523524, 0.68690689, 0.00000000,
0.00000000, 1.50902365, 0.00000000, 0.00000000, 0.00000000, 0.00000000, 0.00000000, 0.00000000,
0.00000000, 0.00000000, 0.00000000, 0.00000000, 0.00000000, 0.00000000, 1.47517173, 0.00000000,
0.00000000, 0.65610154, 1.28846298, 1.51169973, 0.00000000, 2.50374094, 0.00000000, 0.00000000,
0.00000000, 0.00000000, 0.00000000, 0.00000000, 2.78022028, 0.00000000, 1.65435468, 1.50902365,
0.65610154, 0.00000000, 0.00000000, 1.42597800, 0.00000000, 0.00000000, 3.23044904, 0.00000000,
0.00000000, 0.00000000, 0.00000000, 0.00000000, 0.00000000, 3.39905222, 0.00000000, 0.00000000,
1.28846298, 0.00000000, 0.00000000, 0.63099442, 1.36876304, 1.40508585, 0.00000000, 2.63234400,
0.00000000, 0.00000000, 0.00000000, 0.00000000, 0.00000000, 0.00000000, 2.86705393, 0.00000000,
1.51169973, 1.42597800, 0.63099442, 0.00000000, 0.00000000, 1.15334596, 0.00000000, 0.00000000,
0.00000000, 0.00000000, 0.00000000, 0.00000000, 0.00000000, 0.00000000, 0.00000000, 0.00000000,
0.00000000, 0.00000000, 1.36876304, 0.00000000, 0.00000000, 0.64906651, 1.56376775, 1.62090994,
0.00000000, 0.00000000, 0.00000000, 0.00000000, 0.00000000, 0.00000000, 0.00000000, 0.00000000,
2.50374094, 0.00000000, 1.40508585, 1.15334596, 0.64906651, 0.00000000, 0.00000000, 1.35120527,
0.00000000, 0.00000000, 0.00000000, 0.00000000, 0.00000000, 0.00000000, 0.00000000, 0.00000000,
0.00000000, 3.23044904, 0.00000000, 0.00000000, 1.56376775, 0.00000000, 0.00000000, 0.68630199,
0.00000000, 0.00000000, 0.00000000, 0.00000000, 0.00000000, 0.00000000, 0.00000000, 0.00000000,
0.00000000, 0.00000000, 2.63234400, 0.00000000, 1.62090994, 1.35120527, 0.68630199, 0.00000000
);

vec4 travellingLight(
    int nid,
    float pathDistance,
    bool connection,
    int source,
    int target,
    float edgeU
)
{
    vec3 emission = vec3(0.0);
    float energy = 0.0;

    float coupling = 1.0;

    float intensityControl = mix(
        0.25,
        2.0,
        clamp(sig(32).x,0.0,1.0)
    );

    float reach = 1e6;

    for(int i=0;i<32;i++)
    {
        vec4 s = sig(i);

        if(s.x<.5)
            continue;

        float d = SIGNAL_DISTANCE[
            i*16+clamp(nid,0,15)
        ];

        float delay;

        if(connection)
        {
            if(coupling<=.001)
                continue;

            float da = SIGNAL_DISTANCE[
                i*16+clamp(source,0,15)
            ];

            float db = SIGNAL_DISTANCE[
                i*16+clamp(target,0,15)
            ];

            d = mix(da,db,edgeU);

            if(max(da,db)>reach)
                continue;

            

            
            int a = clamp(source,0,15);
            int b = clamp(target,0,15);

            float routeA = LIGHT_ROUTE[i*16+a];
            float routeB = LIGHT_ROUTE[i*16+b];

            float edgeLength = LIGHT_EDGE[a*16+b];

            float fromA =
                routeA+edgeLength*edgeU;

            float fromB =
                routeB+edgeLength*(1.0-edgeU);

            delay =
                min(fromA,fromB)/LIGHT_SPEED;
    
        }
        else
        {
            delay = (
                LIGHT_ROUTE[i*16+clamp(nid,0,15)]
                +pathDistance
            )/LIGHT_SPEED;
        }

        if(d>reach)
            continue;

        float pulse = 0.0;

        for(int block=0;block<8;block++)
        {
            vec4 ages =
                sig(33+i+block*32);

            vec4 delta =
                (ages-vec4(delay))
                *LIGHT_SPEED;

            vec4 q =
                delta/LIGHT_WIDTH;

            vec4 fronts =
                exp(-2.77258872*q*q);

            pulse = max(
                pulse,
                max(
                    max(fronts.x,fronts.y),
                    max(fronts.z,fronts.w)
                )
            );
        }

        float attenuation =
            exp(-d/(.5+coupling*5.0));

        float light =
            pulse*attenuation
            *max(s.y,.32)*LIGHT_GAIN;

        emission += SIGNAL_PALETTE[i]*light;
        energy += light;
    }

    emission /= max(1.0,energy*.65);

    return vec4(
        emission * intensityControl,
        clamp(energy,0.0,1.0)
    );
}


void main()
{
    vec3 pos = P;

    ivec3 ids = ivec3(
        round(identity.xyz)
    );

    int nid = ids.x;

    bool connection =
        identity.w > 0.5;

    float activity = activityAt(nid);

    
    // K7 modifies geometry BEFORE
    // the original oscillatory field.

    float separation =
        clamp(uMotion.w,0.0,1.0);

    float morph =
        smoothstep(0.0,1.0,separation);

    vec2 integrated;

    if(connection)
    {
        float t = growthData.w;

        vec2 sourceCenter =
            neuronCenter.xy;

        vec2 targetCenter =
            neuronCenter.zw;

        vec2 sourcePosition =
            integratedMorphology(
                sourceCenter,
                sourceCenter,
                ids.y
            );

        vec2 targetPosition =
            integratedMorphology(
                targetCenter,
                targetCenter,
                ids.z
            );

        vec2 originalAxis =
            mix(sourceCenter,targetCenter,t);

        vec2 localCurve =
            pos.xy-originalAxis;

        integrated =
            mix(sourcePosition,targetPosition,t)
            +vec2(
                localCurve.x,
                localCurve.y*0.30
            );
    }
    else
    {
        integrated = integratedMorphology(
            pos.xy,
            neuronCenter.xy,
            nid
        );
    }

    pos.xy = mix(
        integrated,
        pos.xy,
        morph
    );

    // Original oscillation follows
    // the transformed geometry.

    Field field = prepareField(pos);


    vec2 offset;

    float growth;

    if (connection)
    {
        vec2 endpointActivity = vec2(
            activityAt(ids.y),
            activityAt(ids.z)
        );

        offset = mix(
            displacement(
                ids.y,
                endpointActivity.x,
                field
            ),

            displacement(
                ids.z,
                endpointActivity.y,
                field
            ),

            growthData.w
        );

        activity = min(
            endpointActivity.x,
            endpointActivity.y
        );

        growth = min(
            neuronGrowth(ids.y),
            neuronGrowth(ids.z)
        );
    }
    else
    {
        offset = displacement(
            nid,
            activity,
            field
        );

        growth = neuronGrowth(nid);
    }

    
    
float localDepth =
        clamp(morphology.x / 4.0, 0.0, 1.0);

    if (!connection && localDepth > 0.0)
    {
        float branchEnvelope =
            sin(3.14159265 * growthData.z);

        float localSeed =
            fract(sin(
                branchMeta.x * 91.7 + 13.5
            ) * 43758.5453);

        float localWave = sin(
            pos.x * 8.0
            + pos.y * 4.0
            - uMotion.x * 2.4
            + localSeed * 6.2831853
        );

        offset.y +=
            localWave
            * branchEnvelope
            * localDepth
            * uControl.z
            * 0.48;
    }

    
    SignalField musical;

    if(connection)
    {
        SignalField sa = evaluateSignals(
            ids.y,growthData.x,phaseAt(ids.y)
        );

        SignalField sb = evaluateSignals(
            ids.z,growthData.x,phaseAt(ids.z)
        );

        musical.deformation = mix(
            sa.deformation,sb.deformation,growthData.w
        );

        musical.emission = mix(
            sa.emission,sb.emission,growthData.w
        );

        musical.energy = mix(
            sa.energy,sb.energy,growthData.w
        );
    }
    else
    {
        musical = evaluateSignals(
            nid,growthData.x,phaseAt(nid)
        );
    }

    offset.y += musical.deformation * 0.0;

    vMusicalEmission = travellingLight(
        nid,
        growthData.x,
        connection,
        ids.y,
        ids.z,
        growthData.w
    );

    
    // Move entire neurons and preserve connections.

    float spatialOffset;

    if (connection)
    {
        spatialOffset = mix(
            spatialSeparation(ids.y),
            spatialSeparation(ids.z),
            clamp(growthData.w, 0.0, 1.0)
        );
    }
    else
    {
        spatialOffset = spatialSeparation(nid);
    }

    offset.y += spatialOffset;

    pos.xy += offset;
    
    



    // Hierarchical segment timing.

    float birth = branchTiming.x;

    float duration = max(
        branchTiming.y,
        0.00001
    );

    float progress = clamp(
        (growth - birth) / duration,
        0.0,
        1.0
    );

    // Smooth nonlinear segment growth.

    progress =
        progress * progress
        * (3.0 - 2.0 * progress);

    // Reserve morphology.
    // Inherited thresholds preserve parent dependencies.

    float reserveVisibility = 1.0;

    if (branchTiming.z > 0.5)
    {
        float threshold = branchTiming.w;

        reserveVisibility = smoothstep(
            threshold,
            threshold + 0.08,
            min(activity, uControl.w)
        );
    }

    
    float depth = clamp(morphology.x,0.0,4.0);

    
        const float depthWeights[5] =
            float[5](
                1.0,
                0.94,
                0.82,
                0.68,
                0.54
            );
        

    float hierarchy =
        depthWeights[int(round(depth))];

    if (connection)
    {
        hierarchy = 0.65;
    }

    
    int pairID = int(round(morphology.z));
    int neuronType = int(round(morphology.w));

    vec3 baseColor = neutralColor(
        pairID,
        neuronType,
        morphology.x
    );

    if (connection)
    {
        baseColor = vec3(0.72);
    }

    vColor = vec4(baseColor, 1.0);


    vColor.rgb *= hierarchy;


    vSignalData = vec4(
        growthData.z,
        activity,
        reserveVisibility,
        identity.w
    );

    
        vBranchProgress = progress;

        
        const float widths[5] = float[5](
            4.5,
            2.8,
            1.6,
            1.0,
            0.65
        );
        

        int depthIndex =
            int(
                clamp(
                    round(morphology.x),
                    0.0,
                    4.0
                )
            );

        float width =
            widths[depthIndex];

        float taper =
            mix(
                1.0,
                .72,
                growthData.z
            );

        vLineWidth =
            connection
            ? .85
            : width*taper;
        

    gl_Position = vec4(pos.x/5.6,pos.y/(5.6*1080.0/1280.0),0.0,1.0);
}
