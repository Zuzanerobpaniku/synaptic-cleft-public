#version 300 es
precision highp float;
precision highp int;

in vec3 vSomaColor;
in float vGrowthProgress;
flat in int vSignalNeuronId;
in float vSignalTime;
flat in float vGrowthLevel;
in vec3 vLocalPos;
in float vFiberAcross;
flat in int vNeuriteKind;
flat in int vNeuriteBranchId;

flat in float vSynapseType;
flat in float vSynapseDistance;
in float vSynapseProgress;

flat in float vSynapseSourceGrowth;
flat in float vSynapseTargetGrowth;

flat in int vSynapseSourceId;
flat in int vSynapseContactId;
flat in int vSynapseTargetId;

flat in float vSynapseSourceLevel;
flat in float vSynapseTargetLevel;

flat in vec3 vSynapseSourcePos;


out vec4 oFragColor;

uniform highp sampler2D uSynapticData;
vec4 fetchData(int i){return texelFetch(uSynapticData,ivec2(i % 256,i / 256),0);}
int dataSize(){return textureSize(uSynapticData,0).x * textureSize(uSynapticData,0).y;}
vec4 TDOutputSwizzle(vec4 c){return c;}

// BLOCK_B_DISCRETE_MEMORY

float discreteSignalStrength(int nid,float g)
{
    if (nid < 0 || nid >= 24)
        return 0.0;

    if (dataSize() < 4944)
        return 0.0;

    vec4 header = fetchData(4920+nid
    );

    int start = int(header.x+0.5);
    int count = int(header.y+0.5);
    int group = nid/3;

    float result = 0.0;

    for (int k=0;k<count;k++)
    {
        int address = start+k*4;

        if (address+3 >= dataSize())
            break;

        vec4 record = fetchData(address
        );

        float c = record.x;
        int mask = int(record.y+0.5);

        float strength = 0.0;

        if (group == 0)
        {
            float d = c*0.23-g;

            strength =
                exp(-pow(d/0.018,2.0))
                +0.32*exp(-max(d,0.0)*24.0)
                *step(0.0,d);
        }

        else if (group == 1)
        {
            for (int i=0;i<5;i++)
            {
                if ((mask & (1<<i)) == 0)
                    continue;

                float d =
                    (c-float(i)*0.32)*0.27-g;

                strength +=
                    exp(-pow(d/0.010,2.0))
                    +0.18*exp(-max(d,0.0)*48.0)
                    *step(0.0,d);
            }
        }

        else if (group == 3)
        {
            int r = clamp(
                int(floor(g*12.0)),0,11
            );

            if ((mask & (1<<r)) == 0)
                continue;

            vec4 limits = fetchData(address+1+r/4
            );

            if (g > limits[r%4])
                continue;

            float rp = float(r)/11.0;

            float a =
                c-3.8*(1.0-pow(1.0-rp,2.0));

            float flash =
                smoothstep(0.0,0.035,a)
                *(1.0-smoothstep(0.06,0.28,a));

            float residual =
                exp(-max(a,0.0)*1.8)
                *step(0.0,a)*0.15;

            float collective =
                smoothstep(3.95,4.15,c)
                *(1.0-smoothstep(4.6,5.5,c));

            strength = (
                flash*(0.45+0.55*rp)
                +residual+collective*0.90
            )*(0.85+0.15*sin(
                record.z*38.0+g*20.0
            ));
        }

        else if (group == 4)
        {
            float front = c*0.23;

            float expansion =
                smoothstep(0.3,3.5,c);

            float width =
                0.012+expansion*0.045;

            float a = (g-front)/width;

            float b = (
                g-(front-expansion*0.16)
            )/(width*1.4);

            float splitting =
                smoothstep(0.5,1.8,c);

            float modulation =
                0.75+0.25*cos(g*85.0-c*14.0);

            float envelope =
                smoothstep(0.0,0.2,c)
                *(1.0-smoothstep(4.2,5.8,c));

            strength = (
                exp(-a*a)
                +exp(-b*b)*splitting*0.85
            )*modulation*envelope*1.4;
        }

        else if (group == 5)
        {
            for (int i=0;i<9;i++)
            {
                if ((mask & (1<<i)) == 0)
                    continue;

                float index = float(i);

                float variation =
                    sin(index*2.399+0.8);

                float offset =
                    0.25+index*0.085
                    +variation*0.025;

                float speed =
                    0.65+0.18*variation;

                float width =
                    0.009+0.007*
                    (0.5+0.5*variation);

                float amp =
                    0.65+0.35*
                    (0.5+0.5*sin(index*3.7));

                float d =
                    (g-(c-offset)*speed)/width;

                strength += exp(-d*d)*amp;
            }

            strength *= 1.8;

            strength +=
                smoothstep(0.3,0.8,c)
                *(1.0-smoothstep(1.8,2.6,c))
                *0.10;
        }

        result = max(result,strength);
    }

    return clamp(result,0.0,1.0);
}



float continuousSignalAmplitude(int neuronId)
{
    if (neuronId < 0 || neuronId >= 24)
        return 0.0;

    if (dataSize() < 4920)
        return 0.0;

    return clamp(
        fetchData(3720 + neuronId
        ).w,
        0.0, 1.0
    );
}



// ==========================================
// COMPACT PACKED DIRECT LUT
// ==========================================

const int SYN_HEADER_COUNT = 1112;
const int SYN_RECORD_OFFSET = 1112;
const int SYN_RECORD_CAPACITY = 1024;

const int SYN_LUT_OFFSET = 2136;
const int SYN_SOMA_OFFSET = 1064;
const int SYN_AXON_OFFSET = 1088;

const int SYN_TOTAL_TEXELS = 3672;

bool unifiedBufferReady()
{
    return dataSize()
        >= SYN_TOTAL_TEXELS;
}

ivec2 getImpulseHeader(int address)
{
    if (!unifiedBufferReady() ||
        address < 0 ||
        address >= SYN_HEADER_COUNT)
    {
        return ivec2(0);
    }

    vec4 header = fetchData(address
    );

    int start = int(round(header.x));
    int count = int(round(header.y));

    if (count <= 0 ||
        start < SYN_RECORD_OFFSET ||
        start >= SYN_LUT_OFFSET)
    {
        return ivec2(0);
    }

    count = min(
        count,
        SYN_LUT_OFFSET - start
    );

    return ivec2(start, count);
}

int getBranchGpuIndex(
    int neuronId,
    int neuriteKind,
    int localBranchId
)
{
    if (!unifiedBufferReady() ||
        neuronId < 0 ||
        neuronId >= 24 ||
        neuriteKind != 0 ||
        localBranchId < 0 ||
        localBranchId >= 512)
    {
        return -1;
    }

    int index =
        (neuronId << 9) + localBranchId;

    int texelIndex = index >> 3;
    int component = (index >> 1) & 3;

    vec4 packed = fetchData(SYN_LUT_OFFSET + texelIndex
    );

    uint value = uint(packed[component]);

    uint shift = uint(
        (index & 1) * 10
    );

    uint compactId =
        (value >> shift) & 1023u;

    if (compactId == 0u ||
        compactId > 648u)
    {
        return -1;
    }

    return 415 + int(compactId);
}


vec3 getImpulseColor(int signalType)
{
    const vec3 palette[8] = vec3[8](
        vec3(36.0, 120.0, 255.0) / 255.0,
        vec3(121.0, 24.0, 207.0) / 255.0,
        vec3(0.0, 200.0, 83.0) / 255.0,
        vec3(255.0, 196.0, 0.0) / 255.0,
        vec3(255.0, 96.0, 0.0) / 255.0,
        vec3(235.0, 32.0, 53.0) / 255.0,
        vec3(0.0, 184.0, 181.0) / 255.0,
        vec3(232.0, 58.0, 156.0) / 255.0
    );

    return palette[clamp(signalType, 0, 7)];
}



float hash21(vec2 p)
{
    p = fract(p * vec2(123.34, 456.21));
    p += dot(p, p + 45.32);
    return fract(p.x * p.y);
}

float noise2D(vec2 p)
{
    vec2 i = floor(p);
    vec2 f = fract(p);

    vec2 u = f * f * (3.0 - 2.0 * f);

    return mix(
        mix(hash21(i), hash21(i + vec2(1.0, 0.0)), u.x),
        mix(hash21(i + vec2(0.0, 1.0)),
            hash21(i + vec2(1.0, 1.0)), u.x),
        u.y
    );
}


// ==========================================
// OPTIMIZED INTEGER POWERS
// ==========================================

float synPow2(float x)
{
    return x * x;
}

float synPow4(float x)
{
    float x2 = x * x;
    return x2 * x2;
}

float synPow5(float x)
{
    float x2 = x * x;
    float x4 = x2 * x2;
    return x4 * x;
}

float synPow6(float x)
{
    float x2 = x * x;
    float x4 = x2 * x2;
    return x4 * x2;
}

float synPow7(float x)
{
    float x2 = x * x;
    float x4 = x2 * x2;
    return x4 * x2 * x;
}

float synPow8(float x)
{
    float x2 = x * x;
    float x4 = x2 * x2;
    return x4 * x4;
}

float synPow12(float x)
{
    float x2 = x * x;
    float x4 = x2 * x2;
    float x8 = x4 * x4;
    return x8 * x4;
}




// ==========================================
// INDIVIDUAL ACTIVATION EVENTS
// ==========================================

const int ACT_HEADER_OFFSET = 3744;
const int ACT_FRONT_OFFSET = 3768;
const int ACT_TOTAL_TEXELS = 4920;
const int ACT_CAPACITY = 192;
const int ACT_STRIDE = 48;


vec4 getActivationHeader(int neuronId)
{
    if (neuronId < 0 || neuronId >= 24)
        return vec4(0.0);

    if (dataSize() < ACT_TOTAL_TEXELS)
        return vec4(0.0);

    return fetchData(ACT_HEADER_OFFSET + neuronId
    );
}


float getActivationFront(int address, int index)
{
    vec4 packed = fetchData(address + (index >> 2)
    );

    return packed[index & 3];
}


float activationPulseProfile(float delta)
{
    float normalized = delta / 0.018;

    float head = exp(
        -normalized * normalized
    );

    float trail = exp(
        -max(delta, 0.0) * 24.0
    ) * step(0.0, delta);

    return clamp(
        head + trail * 0.32,
        0.0,
        1.0
    );
}


float getSomaActivationStrength(int neuronId)
{
    vec4 header = getActivationHeader(neuronId);

    if (header.x <= 0.0)
        return 0.0;

    return clamp(header.z, 0.0, 1.0);
}


float getNeuriteActivationStrength(
    int neuronId,
    float growthPosition
)
{
    vec4 header = getActivationHeader(neuronId);

    int count = clamp(
        int(header.x + 0.5),
        0,
        ACT_CAPACITY
    );

    if (count == 0)
        return 0.0;

    int address = int(header.y + 0.5);

    if (address != ACT_FRONT_OFFSET +
                   neuronId * ACT_STRIDE)
        return 0.0;

    int lo = 0;
    int hi = count;

    // Lower-bound binary search.

    for (int iteration = 0;
         iteration < 8;
         iteration++)
    {
        if (lo >= hi)
            break;

        int mid = (lo + hi) >> 1;

        float front = getActivationFront(
            address, mid
        );

        if (front < growthPosition)
            lo = mid + 1;
        else
            hi = mid;
    }

    float strength = 0.0;

    // Nearest front on the left.

    if (lo > 0)
    {
        float front = getActivationFront(
            address, lo - 1
        );

        strength = activationPulseProfile(
            front - growthPosition
        );
    }

    // Nearest front on the right.

    if (lo < count)
    {
        float front = getActivationFront(
            address, lo
        );

        strength = max(
            strength,
            activationPulseProfile(
                front - growthPosition
            )
        );
    }

    return strength;
}


void main()
{
    // No TD picking/clip discard in this diagnostic.

    // Dynamic white synaptic connections
    if (vSynapseType > 0.5 && vSynapseType < 1.5)
    {
        // Original engine source_ready and target_ready conditions.
        if (vSynapseSourceLevel <= 0.0 || vSynapseTargetLevel <= 0.0 ||
            vSynapseSourceLevel < vSynapseSourceGrowth ||
            vSynapseTargetLevel < vSynapseTargetGrowth) discard;
        float visibility = 1.0 - smoothstep(
            0.02, 0.05, vSynapseDistance
        );

        // Spatial dithering without material blending
        float dither = hash21(floor(gl_FragCoord.xy));

        if (dither > visibility)
            discard;




        // UNIFIED SYNAPTIC TRANSFER

        vec3 synapseColor = vec3(1.0);

        ivec2 header = getImpulseHeader(
            vSynapseContactId
        );

        float progress = clamp(
            vSynapseProgress, 0.0, 1.0
        );

        vec3 accumulatedColor = vec3(0.0);
        float accumulatedStrength = 0.0;

        for (int i = 0; i < header.y; ++i)
        {
            vec4 impulse = fetchData(header.x + i
            );

            float front = clamp(
                impulse.x, 0.0, 1.0
            );

            float amplitude = clamp(
                impulse.y, 0.0, 1.0
            );

            int signalType = int(round(impulse.z));

            float delta = front - progress;

            float normalized = delta / 0.12;

            float head = exp(
                -normalized * normalized
            );

            float trail = exp(
                -max(delta, 0.0) * 8.0
            ) * step(0.0, delta);

            float strength = clamp(
                (head + trail * 0.30)
                * amplitude * 1.8,
                0.0,
                1.0
            );

            accumulatedColor +=
                getImpulseColor(signalType)
                * strength;

            accumulatedStrength += strength;
        }

        if (accumulatedStrength > 0.0001)
        {
            vec3 blendedColor =
                accumulatedColor /
                accumulatedStrength;

            synapseColor = mix(
                vec3(1.0),
                blendedColor,
                clamp(
                    accumulatedStrength,
                    0.0,
                    1.0
                )
            );
        }

        oFragColor = TDOutputSwizzle(
            vec4(synapseColor, 1.0)
        );
        return;
    }

    // Progressive neuron branch growth
    // Soma vertices have GrowthProgress = 0.0
    if (vGrowthLevel <= 0.0)
        discard;

    if (vGrowthProgress > vGrowthLevel)
        discard;


    // UNIVERSAL RECEIVED IMPULSES

    vec3 receivedColor = vec3(0.0);
    float receivedStrength = 0.0;


    // DYNAMIC ACTIVITY EARLY EXIT

    uint receivedActivityMask = 0u;

    if (unifiedBufferReady())
    {
        if (vSynapseType > 1.5)
        {
            receivedActivityMask = uint(
                fetchData(0).w
            );
        }
        else if (vNeuriteKind == 0)
        {
            receivedActivityMask = uint(
                fetchData(0).z
            );
        }
        else if (vNeuriteKind == 1)
        {
            receivedActivityMask = uint(
                fetchData(1).z
            );
        }
    }

    uint receivedNeuronBit =
        1u << uint(vSignalNeuronId);

    bool receivedNeuronActive =
        (receivedActivityMask &
         receivedNeuronBit) != 0u;

    if (receivedNeuronActive)
    {
        int receivedAddress = -1;

        // ======================================
        // SOMA ADDRESS
        // ======================================

        if (vSynapseType > 1.5)
        {
            receivedAddress =
                SYN_SOMA_OFFSET + vSignalNeuronId;
        }

        // ======================================
        // DENDRITE ADDRESS
        // ======================================

        else if (vNeuriteKind == 0)
        {
            receivedAddress = getBranchGpuIndex(
                vSignalNeuronId,
                0,
                vNeuriteBranchId
            );
        }

        // ======================================
        // AXON ADDRESS
        // ======================================

        else if (vNeuriteKind == 1)
        {
            receivedAddress =
                SYN_AXON_OFFSET + vSignalNeuronId;
        }

        // ======================================
        // FETCH LOCAL IMPULSES
        // ======================================

        ivec2 receivedHeader = getImpulseHeader(
            receivedAddress
        );

        for (int i = 0; i < receivedHeader.y; ++i)
        {
            vec4 impulse = fetchData(receivedHeader.x + i
            );

            float front = impulse.x;

            float amplitude = clamp(
                impulse.y, 0.0, 1.0
            );

            int signalType = int(
                round(impulse.z)
            );

            float strength = 0.0;

            // ==================================
            // SOMA ACTIVATION
            // ==================================

            if (vSynapseType > 1.5)
            {
                // Amplitude already included
                // by the CPU propagation engine.

                strength = clamp(
                    front, 0.0, 1.0
                );
            }

            // ==================================
            // DENDRITIC PROPAGATION
            // ==================================

            else if (vNeuriteKind == 0)
            {
                float delta =
                    vGrowthProgress - front;

                float normalized =
                    delta / 0.030;

                float head = exp(
                    -normalized * normalized
                );

                float trail = exp(
                    -max(delta, 0.0) * 30.0
                ) * step(0.0, delta);

                strength = clamp(
                    (head + trail * 0.25)
                    * amplitude,
                    0.0,
                    1.0
                );
            }

            // ==================================
            // AXONAL PROPAGATION
            // ==================================

            else if (vNeuriteKind == 1)
            {
                float delta =
                    front - vGrowthProgress;

                float normalized =
                    delta / 0.018;

                float head = exp(
                    -normalized * normalized
                );

                float trail = exp(
                    -max(delta, 0.0) * 24.0
                ) * step(0.0, delta);

                strength = clamp(
                    (head + trail * 0.32)
                    * amplitude,
                    0.0,
                    1.0
                );
            }

            // ==================================
            // ACCUMULATE ALL LOCAL IMPULSES
            // ==================================

            receivedColor +=
                getImpulseColor(signalType)
                * strength;

            receivedStrength += strength;
        }

        // ======================================
    }

    // NORMALIZE COLOR MIX
    // ======================================

    if (receivedStrength > 0.0001)
    {
        receivedColor /= receivedStrength;
    }

    receivedStrength = clamp(
        receivedStrength * 1.25,
        0.0,
        1.0
    );

    // SOMA POLARIZATION
    if (vSynapseType > 1.5)
    {
        float activation = smoothstep(
            0.0, 0.22, vGrowthLevel
        );

        if (activation <= 0.001)
            discard;

        vec2 somaPos = vLocalPos.xy;

        float polarizationNoise = noise2D(
            somaPos * 45.0
        );

        float membraneVariation = noise2D(
            somaPos * 110.0
        );

        float threshold = mix(
            0.95,
            -0.15,
            activation
        );

        float polarization = (
            polarizationNoise * 0.75
            + membraneVariation * 0.25
        );

        if (polarization < threshold)
            discard;

        float brightness = mix(
            0.35,
            1.0,
            activation
        );

        // Biological tissue pigmentation
        vec3 deepTissue = vec3(0.65490, 0.54118, 0.53333);
        vec3 softTissue = vec3(0.87451, 0.75686, 0.72157);
        vec3 membrane = vec3(0.94510, 0.85098, 0.80392);

        float tissuePattern = noise2D(somaPos * 85.0);

        // Warped biological membrane folds
        vec2 warp = vec2(
            noise2D(somaPos * 35.0),
            noise2D(somaPos * 35.0 + vec2(13.7, 29.4))
        );

        vec2 foldPos = somaPos + (warp - 0.5) * 0.025;

        float foldA = sin(
            foldPos.x * 220.0 +
            foldPos.y * 95.0
        );

        float foldB = sin(
            foldPos.y * 175.0 -
            foldPos.x * 65.0
        );

        float foldPattern = (
            foldA * 0.65 + foldB * 0.35
        );

        float microFolds = smoothstep(
            0.45, 0.95, foldPattern
        );

        // Softer biological pigmentation
        float softPigment = smoothstep(
            0.05, 0.95, tissuePattern
        );

        softPigment = mix(
            0.5, softPigment, 0.38
        );

        vec3 somaColor = mix(
            deepTissue,
            softTissue,
            softPigment
        );

        somaColor = mix(
            somaColor,
            membrane,
            synPow5(microFolds) * 0.35
        );

        // Procedural pseudo-normal for 2D soma
        // Smooth rounded soma surface
        float somaRadius = 0.065;

        vec2 radial = somaPos / somaRadius;
        float r2 = dot(radial, radial);

        // Hemisphere-inspired pseudo-normal
        float nz = sqrt(max(0.08, 1.0 - r2));

        vec3 N = normalize(vec3(
            radial.x * 0.75,
            radial.y * 0.75,
            nz
        ));
        const vec3 L = vec3(-0.4355405266, 0.5323273103, 0.7259008777);

        float NdotL = dot(N, L);

        // Wrapped diffuse lighting
        float wrappedDiffuse = max(
            0.0, (NdotL + 0.5) / 1.5
        );

        // Approximate red subsurface scattering
        float scatterMask =
            smoothstep(-0.5, 0.5, NdotL) *
            (1.0 - smoothstep(0.0, 0.8, NdotL));

        vec3 subsurfaceColor = vec3(0.76863, 0.58431, 0.54118);

        vec3 diffuse = somaColor * (
            0.28 + 0.95 * wrappedDiffuse
        );

        vec3 scattering =
            subsurfaceColor * scatterMask * 0.45;

        // Dual-lobe specular: tissue + moist membrane
        vec3 V = vec3(0.0, 0.0, 1.0);
        const vec3 H = vec3(-0.2344259309, 0.2865205822, 0.9289512575);

        float NdotH = max(dot(N, H), 0.0);
        float NdotV = max(dot(N, V), 0.0);

        float fresnel = 0.028 + 0.972 *
            synPow5(1.0 - NdotV);

        float broadSpec = synPow12(NdotH) * 0.18;
        float tightSpec = pow(NdotH, 90.0) * 0.22;

        float specVariation = mix(
            0.55, 1.0, microFolds
        );

        vec3 specular = vec3(1.0, 0.82, 0.76) *
            (broadSpec + tightSpec) *
            (0.35 + fresnel * 2.0) *
            specVariation;

        somaColor = (
            diffuse + scattering + specular
        ) * brightness *
            (0.82 + 0.25 * polarizationNoise);



        // Individual soma activation flash.

        float activationStrength =
            getSomaActivationStrength(
                vSignalNeuronId
            );

        if (activationStrength > 0.0)
        {
            vec3 activationColor =
                getImpulseColor(
                    vSignalNeuronId / 3
                );

            somaColor = mix(
                somaColor,
                activationColor,
                activationStrength
            );
        }

        oFragColor = TDOutputSwizzle(vec4(mix(somaColor, receivedColor, receivedStrength), 1.0));

        return;
    }

    vec2 p = vLocalPos.xy;

    // Fine organic texture
    float fineNoise = noise2D(p * 650.0);

    // Larger internal variations
    float organicNoise = noise2D(p * 130.0);

    // Subtle cellular grain
    float grain = noise2D(p * 1100.0);

    float structure =
        0.65
        + 0.25 * organicNoise
        + 0.12 * fineNoise
        + 0.05 * grain;

    // Fibrous biological tissue
    vec3 darkFiber = vec3(0.70196, 0.59216, 0.56863);
    vec3 tissueFiber = vec3(0.90980, 0.80000, 0.75294);
    vec3 lightFiber = vec3(0.97255, 0.90588, 0.86275);

    float fibrousPattern = noise2D(
        vec2(p.x * 180.0, p.y * 35.0)
    );

    float membraneDetail = noise2D(p * 420.0);

    vec3 color = mix(
        darkFiber,
        tissueFiber,
        smoothstep(0.15, 0.85, organicNoise)
    );

    color = mix(
        color,
        lightFiber,
        synPow4(fibrousPattern) * 0.32
    );

    color *= structure * (
        0.85 + 0.20 * membraneDetail
    );

    // Rounded biological membrane profile
    float across = clamp(vFiberAcross, -1.0, 1.0);
    float curvature = sqrt(max(0.0, 1.0 - across * across));

    // Soft cylindrical volume without changing XY geometry
    float diffuse = 0.78 + 0.42 * curvature;

    // Subtle asymmetric membrane reflection
    float highlight = exp(
        -synPow2((across + 0.28) * 3.2)
    );

    // Slightly darker lateral membrane edges
    float edgeDarkening = 1.0 - 0.22 * synPow2(across);

    // Preserve organic pigmentation
    color *= diffuse * edgeDarkening;

    // Soft biological surface sheen
    color += lightFiber * highlight * 0.12;


    // LEVEL 1: BLUE ACTION POTENTIAL
    if (vSignalNeuronId < 3 && vSynapseType < 0.5)
    {
        float signalStrength = discreteSignalStrength(vSignalNeuronId,vGrowthProgress);

        vec3 signalBlue = vec3(0.14118, 0.47059, 1.00000);

        // Saturated blue activation
        color = mix(
            color,
            signalBlue,
            signalStrength * 0.75
        );

        color += signalBlue *
                 signalStrength * 0.30;
    }


    // LEVEL 2: PURPLE PULSE TRAIN
    if (vSignalNeuronId >= 3 &&
        vSignalNeuronId < 6 &&
        vSynapseType < 0.5)
    {
        float signalStrength = discreteSignalStrength(vSignalNeuronId,vGrowthProgress);

        vec3 signalPurple = vec3(0.47451, 0.09412, 0.81176);

        // Saturated purple activation
        color = mix(
            color,
            signalPurple,
            signalStrength * 0.85
        );

        color += signalPurple *
                 signalStrength * 0.25;
    }




    // LEVEL 3: GREEN BIDIRECTIONAL INTERFERENCE
    if (vSignalNeuronId >= 6 &&
        vSignalNeuronId < 9 &&
        vSynapseType < 0.5)
    {
        float g = vGrowthProgress;
        float t = vSignalTime;

        // Outward traveling wave
        float waveA = 0.5 + 0.5 * sin(
            g * 28.0 - t * 5.0
        );

        // Inward traveling wave
        float waveB = 0.5 + 0.5 * sin(
            g * 21.0 + t * 3.7
        );

        // Localized wave peaks
        waveA = synPow6(waveA);
        waveB = synPow6(waveB);

        // Constructive interference
        float collision = waveA * waveB;

        float backgroundActivity =
            (waveA + waveB) * 0.18;

        float signalStrength = clamp(
            backgroundActivity +
            collision * 1.8,
            0.0, 1.0
        );

        signalStrength *=
            continuousSignalAmplitude(
                vSignalNeuronId
            );

        vec3 signalGreen = vec3(
            0.0,
            0.78431,
            0.32549
        );

        color = mix(
            color,
            signalGreen,
            signalStrength * 0.85
        );

        color += signalGreen *
                 signalStrength * 0.35;
    }


    // LEVEL 4: YELLOW CASCADE ACTIVATION
    if (vSignalNeuronId >= 9 &&
        vSignalNeuronId < 12 &&
        vSynapseType < 0.5)
    {
        float signalStrength = discreteSignalStrength(vSignalNeuronId,vGrowthProgress);

        vec3 signalYellow = vec3(1.00000, 0.76863, 0.00000);

        color = mix(
            color,
            signalYellow,
            signalStrength * 0.85
        );

        color += signalYellow *
                 signalStrength * 0.30;
    }




    // LEVEL 5: ORANGE EXPANDING WAVE PACKETS
    if (vSignalNeuronId >= 12 &&
        vSignalNeuronId < 15 &&
        vSynapseType < 0.5)
    {
        float signalStrength = discreteSignalStrength(vSignalNeuronId,vGrowthProgress);

        vec3 signalOrange = vec3(1.00000, 0.37647, 0.00000);

        color = mix(
            color,
            signalOrange,
            signalStrength * 0.98
        );

        color += signalOrange *
                 signalStrength * 0.18;
    }


    // LEVEL 6: RED BURST FIRING
    if (vSignalNeuronId >= 15 &&
        vSignalNeuronId < 18 &&
        vSynapseType < 0.5)
    {
        float signalStrength = discreteSignalStrength(vSignalNeuronId,vGrowthProgress);

        vec3 signalRed = vec3(0.92157, 0.12549, 0.20784);

        color = mix(
            color,
            signalRed,
            signalStrength * 0.98
        );

        color += signalRed *
                 signalStrength * 0.22;
    }


    // LEVEL 7: TURQUOISE ASYNCHRONOUS PROPAGATION
    if (vSignalNeuronId >= 18 &&
        vSignalNeuronId < 21 &&
        vSynapseType < 0.5)
    {
        float t = vSignalTime;
        float g = vGrowthProgress;

        float neuronIndex =
            float(vSignalNeuronId - 18);

        vec3 p = vLocalPos;

        // Independent spatial phase delays
        float localDelay =
            0.35 * sin(
                p.x * 8.0 +
                p.y * 11.0 +
                p.z * 6.0
            );

        // Independent neuronal frequencies
        float frequency =
            2.8 + neuronIndex * 0.85;

        // Variable propagation velocity
        float velocityModulation =
            0.65 * sin(
                t * 0.8 +
                neuronIndex * 2.1
            );

        float phase =
            g * 18.0 -
            t * frequency +
            localDelay +
            velocityModulation +
            neuronIndex * 2.399;

        // Primary traveling activity
        float wave =
            0.5 + 0.5 * cos(phase);

        wave = synPow8(wave);

        // Secondary delayed activity
        float secondary =
            0.5 + 0.5 * cos(
                phase * 1.65 +
                sin(g * 12.0 + neuronIndex)
            );

        secondary = synPow12(secondary);

        // Irregular amplitude modulation
        float amplitude =
            0.65 + 0.35 * sin(
                t * 1.7 +
                g * 8.0 +
                neuronIndex
            );

        float signalStrength = clamp(
            (wave + secondary * 0.35) *
            amplitude * 1.65,
            0.0, 1.0
        );

        signalStrength *=
            continuousSignalAmplitude(
                vSignalNeuronId
            );

        vec3 signalTurquoise = vec3(0.0, 0.72157, 0.70980);

        color = mix(
            color,
            signalTurquoise,
            signalStrength * 0.98
        );

        color += signalTurquoise * signalStrength * 0.12;
    }


    // LEVEL 8: PINK PHASE SYNCHRONIZATION
    if (vSignalNeuronId >= 21 &&
        vSignalNeuronId < 24 &&
        vSynapseType < 0.5)
    {
        float t = vSignalTime;
        float g = vGrowthProgress;

        float neuronIndex =
            float(vSignalNeuronId - 21);

        float cycle = mod(t, 12.0);

        // Gradual phase synchronization
        float synchronization =
            smoothstep(1.0, 7.0, cycle) *
            (1.0 - smoothstep(
                10.0, 12.0, cycle
            ));

        // Initial phase differences
        float phaseOffset =
            neuronIndex * 2.094395;

        // Progressive phase alignment
        float phase =
            g * 16.0 -
            t * 4.0 +
            phaseOffset *
            (1.0 - synchronization);

        float wave =
            0.5 + 0.5 * cos(phase);

        float travelingPulse =
            synPow7(wave);

        // Collective synchronized pulsation
        float collectivePulse =
            0.5 + 0.5 * cos(t * 4.0);

        collectivePulse =
            synPow5(collectivePulse);

        // Transition to coherent activity
        float signalStrength = clamp(
            travelingPulse *
            (0.65 + synchronization * 0.55) +
            collectivePulse *
            synchronization * 0.55,
            0.0, 1.0
        );

        signalStrength *=
            continuousSignalAmplitude(
                vSignalNeuronId
            );

        vec3 signalPink = vec3(0.90980, 0.22745, 0.61176);

        color = mix(
            color,
            signalPink,
            signalStrength * 0.98
        );

        color += signalPink *
                 signalStrength * 0.22;
    }



    // Activation pulses on grown neurites.

    if (vSynapseType < 0.5)
    {
        float activationStrength =
            getNeuriteActivationStrength(
                vSignalNeuronId,
                vGrowthProgress
            );

        if (activationStrength > 0.0)
        {
            vec3 activationColor =
                getImpulseColor(
                    vSignalNeuronId / 3
                );

            color = mix(
                color,
                activationColor,
                activationStrength
            );
        }
    }

    oFragColor = TDOutputSwizzle(vec4(mix(color, receivedColor, receivedStrength), 1.0));
}
