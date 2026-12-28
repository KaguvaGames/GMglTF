// What is bright, blurred along one line
precision highp float;
varying vec2 v_at;
uniform vec3 u_way;     // one step, and how bright something must be
void main()
{
    vec3 c = vec3(0.0);
    float all = 0.0;
    for (int i = -7; i <= 7; i++)
    {
        float k = exp(-float(i * i) / 18.0);
        c += max(texture2D(gm_BaseTexture, v_at + u_way.xy * float(i)).rgb - u_way.z, 0.0) * k;
        all += k;
    }
    gl_FragColor = vec4(c / all, 1.0);
}
