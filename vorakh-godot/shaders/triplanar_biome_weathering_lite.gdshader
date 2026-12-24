shader_type spatial;
render_mode cull_back, diffuse_lambert, specular_schlick_ggx;

#define LITE
#include "res://shaders/triplanar_biome_weathering.gdshaderinc"
