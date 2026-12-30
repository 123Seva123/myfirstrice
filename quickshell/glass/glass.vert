#version 440

layout(location = 0) in vec4 qt_Vertex;
layout(location = 1) in vec2 qt_MultiTexCoord0;
layout(location = 0) out vec2 coord;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float refraction;   // сдвиг картинки у кромки, пиксели
    float blur;         // радиус размытия, пиксели
    vec2 size;          // размер стекла
    vec2 origin;        // где оно на экране
    vec2 screenSize;
    vec2 wallpaperSize; // не imageSize: это встроенное имя GLSL
    vec4 radii;         // углы: tl, tr, br, bl
    vec4 flush;         // 1, если сторона прижата к кромке экрана: left, top, right, bottom
    vec4 tint;          // подложка: цвет и её плотность в alpha
};

void main() {
    coord = qt_MultiTexCoord0 * size;
    gl_Position = qt_Matrix * qt_Vertex;
}
