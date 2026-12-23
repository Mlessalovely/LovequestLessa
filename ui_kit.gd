class_name UIKit
extends RefCounted
## Pequenas funções para criar interface com o mesmo visual em todo o jogo.

static func label(text: String, size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.6))
	l.add_theme_constant_override("outline_size", 6)
	return l


static func box(color: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.set_corner_radius_all(10)
	s.border_color = Color(1.0, 0.9, 0.7, 0.85)
	s.set_border_width_all(2)
	s.content_margin_left = 16
	s.content_margin_right = 16
	s.content_margin_top = 8
	s.content_margin_bottom = 8
	return s


static func button(text: String) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, 54)
	b.add_theme_font_size_override("font_size", 24)
	b.add_theme_stylebox_override("normal", box(Color(0.62, 0.10, 0.14)))
	b.add_theme_stylebox_override("hover", box(Color(0.82, 0.16, 0.20)))
	b.add_theme_stylebox_override("pressed", box(Color(0.45, 0.06, 0.10)))
	b.add_theme_stylebox_override("disabled", box(Color(0.22, 0.16, 0.20, 0.75)))
	b.add_theme_color_override("font_disabled_color", Color(0.6, 0.6, 0.65))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	return b
