shader_type canvas_item;

// Tambahkan ini:
uniform sampler2D SCREEN_TEXTURE : hint_screen_texture, filter_linear_mipmap;

uniform float strength = 1.0;

void fragment() {
    vec2 size = vec2(2.0 * strength);
    vec4 col = vec4(0.0);
    col += texture(SCREEN_TEXTURE, SCREEN_UV + vec2(-size.x, -size.y)) * 0.0625;
    col += texture(SCREEN_TEXTURE, SCREEN_UV + vec2( 0.0, -size.y)) * 0.125;
    col += texture(SCREEN_TEXTURE, SCREEN_UV + vec2( size.x, -size.y)) * 0.0625;
    col += texture(SCREEN_TEXTURE, SCREEN_UV + vec2(-size.x,  0.0)) * 0.125;
    col += texture(SCREEN_TEXTURE, SCREEN_UV + vec2( 0.0,  0.0)) * 0.25;
    col += texture(SCREEN_TEXTURE, SCREEN_UV + vec2( size.x,  0.0)) * 0.125;
    col += texture(SCREEN_TEXTURE, SCREEN_UV + vec2(-size.x,  size.y)) * 0.0625;
    col += texture(SCREEN_TEXTURE, SCREEN_UV + vec2( 0.0,  size.y)) * 0.125;
    col += texture(SCREEN_TEXTURE, SCREEN_UV + vec2( size.x,  size.y)) * 0.0625;
    COLOR = col;
}
