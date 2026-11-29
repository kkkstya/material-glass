#version 140

// Material Glass Liquid Glass, final on-screen pass (GLSL 1.40 core profile).
//
// 1. Last dual Kawase upsample of the blurred background (same taps as KWin's blur).
// 2. Lens: within `lensWidth` of the shape's edge, the sample point is pushed inward
//    along the edge normal; the push grows quadratically toward the rim, so the
//    background looks bent by a thick piece of glass.
// 3. Dispersion: red and blue refract a bit more / less than green, which paints a
//    thin natural rainbow along the rim.
// 4. Edge light: a soft brightening of the rim, strongest on the top edge.
// 5. Optional clip to the rounded shape (decorated windows), as in KWin's rounded pass.

#include "sdf.glsl"

uniform sampler2D texUnit;
uniform mat4 colorMatrix;
uniform float offset;
uniform vec2 halfpixel;
uniform vec4 box;          // center.xy, half size.zw, device px
uniform vec4 cornerRadius; // device px
uniform float opacity;
uniform float clipToShape;
uniform float lensWidth;   // device px
uniform float lensStrength;// device px of displacement at the rim
uniform float dispersion;  // 0..1
uniform float edgeLight;   // 0..1
uniform vec2 uvPerPixel;

in vec2 uv;
in vec2 vertex;

out vec4 fragColor;

vec4 kawase(vec2 p)
{
    vec4 sum = texture(texUnit, p + vec2(-halfpixel.x * 2.0, 0.0) * offset);
    sum += texture(texUnit, p + vec2(-halfpixel.x, halfpixel.y) * offset) * 2.0;
    sum += texture(texUnit, p + vec2(0.0, halfpixel.y * 2.0) * offset);
    sum += texture(texUnit, p + vec2(halfpixel.x, halfpixel.y) * offset) * 2.0;
    sum += texture(texUnit, p + vec2(halfpixel.x * 2.0, 0.0) * offset);
    sum += texture(texUnit, p + vec2(halfpixel.x, -halfpixel.y) * offset) * 2.0;
    sum += texture(texUnit, p + vec2(0.0, -halfpixel.y * 2.0) * offset);
    sum += texture(texUnit, p + vec2(-halfpixel.x, -halfpixel.y) * offset) * 2.0;
    return sum / 12.0;
}

float shape(vec2 p)
{
    return sdfRoundedBox(p, box.xy, box.zw, cornerRadius);
}

void main(void)
{
    float f = shape(vertex);
    float rim = lensWidth > 0.0 ? clamp(1.0 - max(-f, 0.0) / lensWidth, 0.0, 1.0) : 0.0;

    vec4 color;
    if (rim > 0.0 && lensStrength > 0.0) {
        vec2 gradient = vec2(shape(vertex + vec2(1.0, 0.0)) - shape(vertex - vec2(1.0, 0.0)),
                             shape(vertex + vec2(0.0, 1.0)) - shape(vertex - vec2(0.0, 1.0)));
        vec2 normal = gradient / max(length(gradient), 1e-4); // outward, device px space
        vec2 shift = -normal * rim * rim * lensStrength * uvPerPixel;

        vec4 green = kawase(uv + shift);
        if (dispersion > 0.0) {
            float red = kawase(uv + shift * (1.0 + dispersion)).r;
            float blue = kawase(uv + shift * (1.0 - dispersion)).b;
            color = vec4(red, green.g, blue, green.a);
        } else {
            color = green;
        }

        float fromAbove = clamp(0.5 - normal.y * 0.5, 0.0, 1.0); // 1 on the top edge
        float fresnel = mix(0.28, 1.0, fromAbove);
        color.rgb += vec3(edgeLight * rim * rim * rim * fresnel) * color.a;
    } else {
        color = kawase(uv);
    }

    color = color * colorMatrix * opacity;

    if (clipToShape > 0.5) {
        float df = fwidth(f);
        color *= 1.0 - clamp(0.5 + f / df, 0.0, 1.0);
    }

    fragColor = color;
}
