#extension GL_OES_standard_derivatives : enable

// Material Glass Liquid Glass, final on-screen pass (legacy GLSL / GLES 2).
// Same algorithm as glass_core.frag; see that file for the description.

#include "sdf.glsl"

uniform sampler2D texUnit;
uniform mat4 colorMatrix;
uniform float offset;
uniform vec2 halfpixel;
uniform vec4 box;
uniform vec4 cornerRadius;
uniform float opacity;
uniform float clipToShape;
uniform float lensWidth;
uniform float lensStrength;
uniform float dispersion;
uniform float edgeLight;
uniform vec2 uvPerPixel;

varying vec2 uv;
varying vec2 vertex;

vec4 kawase(vec2 p)
{
    vec4 sum = texture2D(texUnit, p + vec2(-halfpixel.x * 2.0, 0.0) * offset);
    sum += texture2D(texUnit, p + vec2(-halfpixel.x, halfpixel.y) * offset) * 2.0;
    sum += texture2D(texUnit, p + vec2(0.0, halfpixel.y * 2.0) * offset);
    sum += texture2D(texUnit, p + vec2(halfpixel.x, halfpixel.y) * offset) * 2.0;
    sum += texture2D(texUnit, p + vec2(halfpixel.x * 2.0, 0.0) * offset);
    sum += texture2D(texUnit, p + vec2(halfpixel.x, -halfpixel.y) * offset) * 2.0;
    sum += texture2D(texUnit, p + vec2(0.0, -halfpixel.y * 2.0) * offset);
    sum += texture2D(texUnit, p + vec2(-halfpixel.x, -halfpixel.y) * offset) * 2.0;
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
        vec2 normal = gradient / max(length(gradient), 1e-4);
        vec2 shift = -normal * rim * rim * lensStrength * uvPerPixel;

        vec4 green = kawase(uv + shift);
        if (dispersion > 0.0) {
            float red = kawase(uv + shift * (1.0 + dispersion)).r;
            float blue = kawase(uv + shift * (1.0 - dispersion)).b;
            color = vec4(red, green.g, blue, green.a);
        } else {
            color = green;
        }

        float fromAbove = clamp(0.5 - normal.y * 0.5, 0.0, 1.0);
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

    gl_FragColor = color;
}
