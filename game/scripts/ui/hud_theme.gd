class_name HUDTheme
extends RefCounted
## Единый источник констант HUD: цвета, размеры, шрифты, пути к ресурсам.
## Ничего не создаёт — только данные.

# ------------------------------------------------------------
#  ШРИФТ
# ------------------------------------------------------------
const FONT_PATH: String = "res://AminahsSchoolbookSansSerif-Bold.ttf"

# ------------------------------------------------------------
#  ИКОНКИ (первый найденный путь используется)
# ------------------------------------------------------------
const COINS_ICON_PATHS: Array[String] = ["res://art/shop/coin.svg"]
const UNIT_ICON_PATHS: Array[String] = [
	"res://art/stats/Larva.png",
	"res://art/pickup/unit/unit_ui.png",
	"res://ui/icons/unit.png",
]
const ICON_SIZE: float = 38.0

# ------------------------------------------------------------
#  ЦВЕТА
# ------------------------------------------------------------
const COL_BG:       Color = Color(0.10, 0.10, 0.16, 0.96)
const COL_GOLD:     Color = Color("ffdc95")
const COL_GOLD_HOT: Color = Color(1.00, 0.92, 0.58, 1.0)
const COL_VALUE:    Color = BroodUI.PAPER
const COL_MUTED:    Color = Color(0.60, 0.63, 0.78, 1.0)
const COL_OUTLINE:  Color = Color(0.06, 0.06, 0.10, 1.0)
const COL_SHADOW:   Color = Color(0.02, 0.02, 0.05, 0.55)
const COL_SEP:      Color = Color(1.00, 0.82, 0.32, 0.22)
const COL_BORDER:   Color = Color("a58058")

const COL_HP_A:     Color = Color(1.00, 0.42, 0.44, 1.0)
const COL_HP_B:     Color = Color(0.80, 0.14, 0.20, 1.0)
const COL_HP_LOW_A: Color = Color(1.00, 0.64, 0.30, 1.0)
const COL_HP_LOW_B: Color = Color(0.85, 0.20, 0.14, 1.0)
const COL_HP_TRACK: Color = Color(0.05, 0.05, 0.09, 0.94)

const COL_EXP_A:     Color = Color("9dfad1")
const COL_EXP_B:     Color = Color("228783")
const COL_EXP_TRACK: Color = Color(0.05, 0.05, 0.09, 0.94)

const COL_COINS: Color = Color("ffdb73")
const COL_POP:     Color = Color(0.72, 0.86, 1.00, 1.0)
const COL_POP_FULL:Color = Color(1.00, 0.55, 0.45, 1.0)   # лимит достигнут
const COL_DANGER:  Color = Color(1.00, 0.20, 0.20, 1.0)   # таймер < 10 сек

# ------------------------------------------------------------
#  РАЗМЕРЫ ШРИФТОВ
# ------------------------------------------------------------
const FS_WAVE:    int = 27
const FS_TIMER:   int = 39
const FS_HP:      int = 22
const FS_EXP:     int = 17
const FS_NAME:    int = 17
const FS_COINS: int = 30
const FS_POP:     int = 30
const FS_CAP:     int = 15   # подпись COINS / UNITS

# ------------------------------------------------------------
#  ГРУППЫ ПОПУЛЯЦИИ (должны совпадать со SpawnBrood!)
#  Популяция = allies + eggs. Королева в них не входит.
# ------------------------------------------------------------
const ALLIES_GROUP: StringName = &"allies"
const EGGS_GROUP:   StringName = &"eggs"

# ------------------------------------------------------------
#  LAYOUT
# ------------------------------------------------------------
const LEFT_MARGIN:  float = 40.0
const LEFT_TOP:     float = 40.0
const LEFT_PANEL_W: float = 350.0

const BAR_W:     float = 350.0
const HP_BAR_H:  float = 48.0
const EXP_BAR_H: float = 34.0
const BAR_BORDER:int = 4

const TOP_PANEL_TOP: float = 8.0

# ------------------------------------------------------------
#  ШЕЙДЕР ЗАЛИВКИ (SDF-скругление, вписывается в круглый трек)
# ------------------------------------------------------------
const FILL_SHADER := """
shader_type canvas_item;
uniform vec4 col_a : source_color = vec4(1.0,0.42,0.44,1.0);
uniform vec4 col_b : source_color = vec4(0.80,0.14,0.20,1.0);
uniform float fill : hint_range(0.0,1.0) = 1.0;
uniform float shine_pos = -0.4;
uniform float flash = 0.0;
uniform float aspect = 8.0;

void fragment() {
	float y = UV.y;
	float x = UV.x * aspect;
	float d = length(vec2(x-clamp(x,.5,aspect-.5),y-.5));
	float cover = 1.-smoothstep(.46,.5,d);
	float edge = (UV.x-fill)*aspect + .065*sin(y*5.+TIME*3.)*sin(fill*3.14159);
	float wet = (1.-smoothstep(-.026,.026,edge))*step(.0001,fill);
	vec3 gel = mix(col_a.rgb,col_b.rgb,smoothstep(.15,.82,y));
	gel += .18*(1.-smoothstep(.016,.075,abs(y-.22)));
	gel *= 1.-.31*smoothstep(.74,1.,y);
	gel += .12*(1.-smoothstep(.025,.10,abs(edge)));
	gel += .22*(1.-smoothstep(.0,.25,abs(x-shine_pos*aspect+y*.25)));
	float bubble = length(vec2(fract(1.6*x+.16*TIME)-.5,y-.64-.085*sin(x*4.+TIME*3.)));
	gel += .15*(1.-smoothstep(.04,.075,bubble));
	float seam = abs(fract(UV.x*5.+.5)-.5)*aspect*.2;
	vec3 pigment = mix(vec3(.16,.09,.16),gel+flash,wet);
	pigment *= 1.-.20*(1.-smoothstep(.012,.035,seam));
	COLOR = vec4(pigment,cover);
}
"""
