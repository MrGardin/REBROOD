shader_type canvas_item;
render_mode unshaded;
uniform float age;
uniform float won;
void fragment() {
    float opacity = COLOR.a;
    vec2 unit = TEXTURE_PIXEL_SIZE;
    float mask = texture(TEXTURE, UV).r;
    vec2 d = UV * 2.0 - 1.0;
    float edge = (1.0 - length(d)) / unit.x * 0.5;
    vec2 p = UV / unit;
    float flow = sin(p.x * .17 + sin(p.y * .14) + age*.8) + sin(p.y * .19 - age*.7);
    vec3 syrup = mix(vec3(.70,.22,.55), vec3(1.,.49,.69), .53 + .13*flow);
    float north = texture(TEXTURE,UV-vec2(0.,unit.y)*2.).r;
    float south = texture(TEXTURE,UV+vec2(0.,unit.y)*2.).r;
    float sides = min(texture(TEXTURE, UV-vec2(unit.x,0.)).r,texture(TEXTURE, UV+vec2(unit.x,0.)).r);
    syrup = mix(vec3(.51,.20,.46),syrup,south);
    syrup = mix(vec3(1.,.76,.84),syrup,min(north,sides));
    // Tiny four-point glints in the nectar, anchored in world space.
    vec2 cell = floor(p/19.);
    float phase = fract(dot(cell,vec2(.357,.743)) + sin(cell.x + cell.y*3.));
    vec2 star = abs(fract(p/19.) - .28 - vec2(phase,fract(phase*7.))*.44);
    float sparkle = smoothstep(.56,1.,sin(phase*47.+age*2.8));
    syrup += vec3(.29,.45,.26)*sparkle*(1.-smoothstep(.12,.19,star.x+star.y+star.x*star.y*30.));
    vec4 paint = vec4(syrup,.92 - .38*won);
    vec4 base = vec4(.13,.26,.25,.47 + .06*flow + .11*cos(edge*.32)*exp(-max(edge,0.)*.08));
    COLOR = mix(base, paint, smoothstep(.22,.78,mask));
    COLOR.a *= opacity * smoothstep(-.25,.45,edge) * (1.-.5*won);
}
