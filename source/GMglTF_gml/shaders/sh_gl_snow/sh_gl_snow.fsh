precision highp float;
varying vec2 v_at;
varying float v_light;
void main() { gl_FragColor = vec4(vec3(0.62, 0.70, 0.85) * v_light * smoothstep(1.0, 0.2, length(v_at)), 1.0); }
