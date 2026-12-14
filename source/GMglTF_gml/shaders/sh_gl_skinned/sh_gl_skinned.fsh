// GMglTF demo: a simple lit material (base colour x texture x vertex colour, one sun + sky / ground ambient,
// emissive x emissive texture, alpha mask). Not full PBR: metallic / roughness only dim the diffuse light a little.
varying vec3 v_normal;
varying vec4 v_colour;
varying vec2 v_uv;

uniform vec4 u_base;      // base colour factor
uniform vec3 u_emissive;  // emissive factor x strength
uniform vec4 u_uvrect;    // the base colour sprite's uvs on its texture page (left, top, right, bottom)
uniform vec4 u_emrect;    // the emissive sprite's uvs
uniform vec4 u_params;    // x: has texture, y: alpha cutoff (0 = none), z: unlit, w: metallic
uniform vec4 u_params2;   // x: has an emissive texture
uniform vec3 u_sun;       // direction the light travels, world space
uniform vec3 u_up;        // world up (for the sky / ground ambient)
uniform sampler2D u_emissive_tex;

void main()
{
    vec4 col = u_base * v_colour;
    if (u_params.x > 0.5)
    {
        vec2 uv = u_uvrect.xy + fract(v_uv) * (u_uvrect.zw - u_uvrect.xy);
        col *= texture2D(gm_BaseTexture, uv);
    }
    if (u_params.y > 0.0 && col.a < u_params.y) discard;
    if (u_params.z < 0.5)
    {
        vec3 n = normalize(v_normal);
        float sun = max(dot(n, -normalize(u_sun)), 0.0);
        float sky = 0.5 + 0.5 * dot(n, u_up);
        vec3 ambient = mix(vec3(0.20, 0.18, 0.16), vec3(0.42, 0.46, 0.52), sky);
        col.rgb *= ambient + vec3(1.0, 0.96, 0.9) * sun * (1.0 - 0.3 * u_params.w);
    }
    vec3 em = u_emissive;
    if (u_params2.x > 0.5)
    {
        vec2 euv = u_emrect.xy + fract(v_uv) * (u_emrect.zw - u_emrect.xy);
        em *= texture2D(u_emissive_tex, euv).rgb;
    }
    col.rgb += em;
    gl_FragColor = col;
}
