#version 440

layout(location = 0) in vec2 coord;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float refraction;   // сдвиг картинки у кромки, пиксели
    float blur;         // радиус размытия, пиксели
    vec2 size;          // размер стекла
    vec2 origin;        // где оно на экране
    vec2 screenSize;
    vec2 imageSize;     // размер текстуры обоев
    vec4 radii;         // углы: tl, tr, br, bl
    vec4 flush;         // 1, если сторона прижата к кромке экрана: left, top, right, bottom
    vec4 tint;          // подложка: цвет и её плотность в alpha
};

layout(binding = 1) uniform sampler2D wallpaper;

// Расстояние до прямоугольника со своими радиусами углов: меньше нуля внутри
float sdGlass(vec2 p) {
    // Прижатые стороны уводим далеко за кромку, чтобы у них не было ни преломления, ни блика
    vec2 lo = -flush.xy * 100.0;
    vec2 hi = size + flush.zw * 100.0;
    vec2 q = p - (lo + hi) * 0.5;
    float r = q.x < 0.0 ? (q.y < 0.0 ? radii.x : radii.w) : (q.y < 0.0 ? radii.y : radii.z);
    r = min(r, min(size.x, size.y) * 0.5);
    vec2 d = abs(q) - (hi - lo) * 0.5 + r;
    return length(max(d, 0.0)) + min(max(d.x, d.y), 0.0) - r;
}

// Обои так же, как их кладёт awww: по центру, с обрезкой до заполнения экрана
vec3 sampleWallpaper(vec2 screenPos, float lod) {
    float scale = max(screenSize.x / imageSize.x, screenSize.y / imageSize.y);
    vec2 uv = (screenPos - screenSize * 0.5) / (imageSize * scale) + 0.5;
    return textureLod(wallpaper, clamp(uv, 0.0, 1.0), lod).rgb;
}

vec3 blurred(vec2 screenPos) {
    if (blur < 0.5)
        return sampleWallpaper(screenPos, 0.0);
    float scale = max(screenSize.x / imageSize.x, screenSize.y / imageSize.y);
    float lod = max(0.0, log2(blur / scale / 4.0));
    vec3 sum = vec3(0.0);
    // Точки по спирали с золотым углом: ровный круг без заметной сетки
    for (int i = 0; i < 32; ++i) {
        float r = sqrt((float(i) + 0.5) / 32.0) * blur;
        float a = float(i) * 2.39996323;
        sum += sampleWallpaper(screenPos + vec2(cos(a), sin(a)) * r, lod);
    }
    return sum / 32.0;
}

void main() {
    float d = sdGlass(coord);
    float shape = 1.0 - smoothstep(-0.5, 0.5, d);

    // Нормаль к кромке (наружу)
    vec2 grad = vec2(sdGlass(coord + vec2(1.0, 0.0)) - sdGlass(coord - vec2(1.0, 0.0)),
                     sdGlass(coord + vec2(0.0, 1.0)) - sdGlass(coord - vec2(0.0, 1.0)));
    vec2 n = length(grad) > 0.0001 ? normalize(grad) : vec2(0.0);

    // Фаска: в середине стекло плоское, к кромке изгибается всё сильнее
    float bevel = max(min(size.x, size.y) * 0.5, 1.0);
    float edge = 1.0 - clamp(-d / bevel, 0.0, 1.0);
    vec2 shift = n * refraction * edge * edge * edge;

    // Цвета преломляются чуть по-разному: лёгкая радужная кайма
    vec2 p = origin + coord;
    vec3 c = blurred(p + shift);
    c.r = mix(c.r, blurred(p + shift * 1.12).r, edge);
    c.b = mix(c.b, blurred(p + shift * 0.88).b, edge);

    c = mix(c, tint.rgb, tint.a);

    // Перелив по высоте: заметен и там, где обои под стеклом ровные и преломлять нечего
    float h = coord.y / max(size.y, 1.0);
    c += 0.09 * (1.0 - smoothstep(0.0, 0.6, h)) + 0.04 * smoothstep(0.7, 1.0, h);

    // Блик по кромке: ярче со стороны света (слева сверху) и напротив неё
    float rim = smoothstep(-1.8, -0.2, d);
    float light = abs(dot(n, normalize(vec2(-0.45, -1.0))));
    c += rim * (0.10 + 0.55 * light * light);
    // Мягкое свечение внутри фаски
    c += 0.06 * edge * edge;

    float a = shape * qt_Opacity;
    fragColor = vec4(clamp(c, 0.0, 1.0) * a, a);
}
