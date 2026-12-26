#version 440
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec3 cam;
    float yaw;
    float pitch;
    float aspect;
    float tanFov;
    float time;
    float shadows;
    float fade;
    float aimId;
    float capture;
    float lit;
    float stride; float bodyYaw; float sitLow;
    float striding;
    float parcels;
    float privacy;
    float flip;
    float party;
    float partyOn;
    float spin;
    float leap;
    float dizzy;
    float sips;
    float glass;
    float chairOut;
    float hatchPing;
    float sip; float bowl; float toss; float booksTall; float hands;
    vec4 cat;
    mat4 cb0; mat4 cb1; mat4 cb2; mat4 cb3; mat4 cb4; mat4 cb5; mat4 cb6; mat4 cb7; mat4 cb8; mat4 cb9; mat4 cb10; mat4 cb11;   // her bones (catBones in logic.mjs)
    vec4 wool;
    vec4 treat;
    vec4 touch;
    vec4 woolTurn;
    vec4 hoopBall; vec4 hoopTurn;                                    // the ball of the hoop on the door, and in w how the net swells; which way it has turned
    mat4 thr0; mat4 thr1;       // its loose end (threadDrawn in logic.mjs)
    vec4 dart0; vec4 dart1; vec4 dart2;
    vec4 mus; vec4 musDo;
};
layout(binding = 1) uniform sampler2D floorTex;
layout(binding = 3) uniform sampler2D noiseTex;
layout(binding = 4) uniform sampler2D leatherTex;
layout(binding = 6) uniform sampler2D paintingTex;
layout(binding = 8) uniform sampler2D screensTex;
layout(binding = 10) uniform sampler2D lightTex;
layout(binding = 11) uniform sampler2D labelTex;
layout(binding = 12) uniform sampler2D woodTex;
layout(binding = 13) uniform sampler2D spinesTex;
layout(binding = 14) uniform sampler2D armsTex;
layout(binding = 15) uniform sampler2D boardTex;
layout(binding = 2) uniform sampler2D notesTex;
layout(binding = 5) uniform sampler2D artTex;
layout(binding = 7) uniform sampler2D stationTex;
layout(binding = 9) uniform sampler2D catTex;
layout(binding = 16) uniform sampler2D readingTex;
