#version 300 es
precision highp float;
vec4 passColor(vec4 c){return c;}

// ========================================================
// HIERARCHICAL GROWTH AND RESERVE VISIBILITY
// ========================================================

uniform vec4 uField;

in highp vec4 vColor;
in highp vec4 vSignalData;
in highp float vBranchProgress;
in highp vec4 vMusicalEmission;
in highp float vLineWidth;


        layout(location = 0) out vec4 fragColor;
        layout(location = 1) out vec4 emissionColor;
        

void main()
{
    

    float u = vSignalData.x;

    float activity = vSignalData.y;

    float reserveVisibility =
        vSignalData.z;

    float progress =
        vBranchProgress;

    if (
        progress <= 0.00001
        || reserveVisibility <= 0.001
    )
    {
        discard;
    }

    float visibility = 1.0;

    if (progress < 0.99999)
    {
        float fade = min(
            max(uField.x, 0.0001),
            progress
        );

        visibility = 1.0 - smoothstep(
            progress - fade,
            progress,
            u
        );
    }

    visibility *= reserveVisibility;

    if (visibility <= 0.001)
    {
        discard;
    }

    float intensity =
        visibility
        * mix(0.95, 1.35, activity);



    // Soft ribbon edges.

    
        float edgeDistance =
            0.0;

        float edgeFootprint =
            clamp(
                0.0*.5,
                .06,
                .85
            );

        float aa =
            1.0-smoothstep(
                1.0-edgeFootprint,
                1.0,
                edgeDistance
            );
        

    // Neutral morphology.

    vec3 neutral =
        vColor.rgb*intensity;

    // Musical emission.

    vec3 emission =
        vMusicalEmission.rgb
        *visibility;

    float musical =
        clamp(
            vMusicalEmission.a,
            0.0,
            1.0
        );

    // Musical signals override the neutral palette.

    vec3 color =
        mix(
            neutral,
            emission,
            musical*.85
        )
        +emission*.8;

    
    // ============================================
    // COMMUNICATION_ONLY_CONNECTIONS
    // ============================================

    bool connection =
        vSignalData.w > 0.5;

    if (connection)
    {
        float signalVisibility =
            smoothstep(
                0.015,
                0.12,
                musical
            );

        float connectionVisibility =
            signalVisibility * visibility;

        if (connectionVisibility <= 0.001)
        {
            discard;
        }

        vec3 connectionColor =
            vMusicalEmission.rgb
            * connectionVisibility
            * 1.8;

        vec3 connectionGlow =
            connectionColor
            * musical
            * aa
            * 1.4;

        fragColor = passColor(
            vec4(
                connectionColor * aa,
                1.0
            )
        );

        emissionColor = passColor(
            vec4(
                connectionGlow,
                1.0
            )
        );

        return;
    }


    fragColor = passColor(
        vec4(
            color*aa,
            1.0
        )
    );


    // Buffer 1 contains only musical emission.
    // Neutral morphology never enters the bloom.

    vec3 glow =
        emission
        *musical
        *aa
        *1.4;

    emissionColor =
        passColor(
            vec4(glow,1.0)
        );

}

