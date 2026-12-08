package main

import "core:fmt"
import "core:math"
import "core:unicode/utf8"
import sdl "vendor:sdl3"
import ttf "vendor:sdl3/ttf"
import clay "libs:clay"

Font_ID :: enum u16 {
	Display,
	Heading,
	Subheading,
	Body,
	Body_Emphasis,
	Button,
	Caption,
}

Font_Face :: enum {
	Regular,
	Medium,
	Semi_Bold,
}

Font_Spec :: struct {
	face: Font_Face,
	size: u16,
}

FONT_PATHS :: [Font_Face]cstring{
	.Regular	= "assets/fonts/Inter_18pt-Regular.ttf",
	.Medium	 = "assets/fonts/Inter_18pt-Medium.ttf",
	.Semi_Bold  = "assets/fonts/Inter_24pt-SemiBold.ttf",
}

@(rodata)
FONT_SPECS := [Font_ID]Font_Spec{
	.Display		= {.Semi_Bold, 32},
	.Heading		= {.Semi_Bold, 24},
	.Subheading	 = {.Medium, 20},
	.Body		   = {.Regular, 16},
	.Body_Emphasis  = {.Semi_Bold, 16},
	.Button		 = {.Medium, 14},
	.Caption		= {.Regular, 12},
}

Text_System :: struct {
	engine: ^ttf.TextEngine,
	fonts: [Font_ID]^ttf.Font,
}

load_fonts :: proc(system:  ^Text_System,) -> bool {
	faces: [Font_Face]^ttf.Font
	defer {
		for face in faces {
			if face != nil {
				ttf.CloseFont(face)
			}
		}
	}
	
	for path, face in FONT_PATHS {
		faces[face] = ttf.OpenFont(path, 16)
		
		if faces[face] == nil {
			fmt.eprintln(
				"Failed to open font:",
				path,
				sdl.GetError(),
			)
			return false
		}
	}
	
	for spec, id in FONT_SPECS {
		font := ttf.CopyFont(faces[spec.face])
		
		if font == nil {
			fmt.eprintln("Failed to copy font:", id)
			return false
		}
		
		if !ttf.SetFontSize(font, f32(spec.size)) {
			fmt.eprintln("Failed to set font size:", id)
			ttf.CloseFont(font)
			return false
		}
		system.fonts[id] = font
	}
	
	return true
}

get_font :: proc "contextless" (
	system: ^Text_System,
	id: u16,
	size: u16,
) -> ^ttf.Font {
	if system == nil || int(id) >= len(system.fonts) do return nil
	
	font_id := Font_ID(id)
	if FONT_SPECS[font_id].size != size do return nil
	
	return system.fonts[font_id]
}

init_text_system :: proc(
	system: ^Text_System,
	renderer: ^sdl.Renderer,
) -> bool {
	if !ttf.Init() {
		fmt.eprintln("SDL_ttf init failed:", sdl.GetError())
		return false
	}
	
	system.engine = ttf.CreateRendererTextEngine(renderer)
	
	if system.engine == nil {
		fmt.eprintln("Text engine failed:", sdl.GetError())
		ttf.Quit()
		return false
	}
	
	if !load_fonts(system) {
		destroy_text_system(system)
		return false
	}
	
	return true
}

destroy_text_system :: proc(system: ^Text_System) {
	if system.engine != nil {
		ttf.DestroyRendererTextEngine(system.engine)
	}
	
	for font in system.fonts {
		if font != nil {
			ttf.CloseFont(font)
		}
	}
	
	system^ = {}
	
	ttf.Quit()
}

render_text :: proc(
	system: ^Text_System,
	box: clay.BoundingBox,
	textData: clay.TextRenderData,
) {
	if textData.stringContents.length <= 0 { return }
	
	font := get_font(system, textData.fontId, textData.fontSize)
	if font == nil { return }
	
	text := ttf.CreateText(system.engine, font,
							cast(cstring)textData.stringContents.chars,
							uint(textData.stringContents.length))
							
	if text == nil { return }
	defer ttf.DestroyText(text)
	
	color := textData.textColor
	
	if !ttf.SetTextColor(
		text,
		u8(clamp(color.r, 0, 255)),
		u8(clamp(color.g, 0, 255)),
		u8(clamp(color.b, 0, 255)),
		u8(clamp(color.a, 0, 255)),
	) { return }
	
	ttf.DrawRendererText(text, math.round(box.x), math.round(box.y))
}

ui_text_static :: proc(
	$text: string,
	font: Font_ID = .Body,
	color: clay.Color = { 255, 255, 255, 255 }
) {
	clay.TextStatic(
		text,
		clay.TextElementConfig({
			fontId = u16(font),
			fontSize = FONT_SPECS[font].size,
			textColor = color,
		}),
	)
}

ui_text_dynamic :: proc(
	text: string,
	font: Font_ID = .Body,
	color: clay.Color = { 255, 255, 255, 255 }
) {
	clay.TextDynamic(
		text,
		clay.TextElementConfig({
			fontId = u16(font),
			fontSize = FONT_SPECS[font].size,
			textColor = color,
		}),
	)
}

ui_text :: proc {
	ui_text_static,
	ui_text_dynamic,
}

Text_Buffer :: struct($N: int) {
  length: int,
  data: [N]u8,
}

Text_Editor :: struct {
  buffer: []u8,
  length: ^int,
  cursor: int,
}

text_input_value :: proc(buffer: ^Text_Buffer($N)) -> string {
  return string(buffer.data[:buffer.length])
}

text_input_insert :: proc(editor: ^Text_Editor, value: string) -> bool {
  if editor.length == nil do return false
  if len(value) == 0 do return false
  if !utf8.valid_string(value) do return false

  length := editor.length^
  if len(value) > len(editor.buffer) - length do return false

  for character in value {
    if character < 32 || character == 127 ||
      character == 0x85 || character == 0x2028 ||
      character == 0x2029 {
        return false
    }
  }

  for i := length; i > editor.cursor; i -= 1 {
    editor.buffer[i - 1 + len(value)] = editor.buffer[i - 1]
  }

  copy(editor.buffer[editor.cursor:editor.cursor + len(value)], transmute([]u8)value)

  editor.cursor += len(value)
  editor.length^ += len(value)

  return true
}

text_input_key :: proc(editor: ^Text_Editor, event: Key_Event) -> bool {
  if editor.length == nil do return false
  if !event.pressed do return false
  if event.modifiers != {} do return false

  length := editor.length^
  value := string(editor.buffer[:length])

  switch event.key {
  case KEY_HOME:
    editor.cursor = 0

  case KEY_END:
    editor.cursor = length

  case KEY_LEFT:
    if editor.cursor > 0 {
      _, width := utf8.decode_last_rune_in_string(value[:editor.cursor])
      editor.cursor -= width
    }

  case KEY_RIGHT:
    if editor.cursor < length {
      _, width := utf8.decode_rune_in_string(value[editor.cursor:])
      editor.cursor += width
    }

  case KEY_BACKSPACE:
    if editor.cursor > 0 {
      _, width := utf8.decode_last_rune_in_string(value[:editor.cursor])

      for i in editor.cursor..<length {
        editor.buffer[i - width] = editor.buffer[i]
      }

      editor.length^ -= width
      editor.cursor -= width
    }

  case KEY_DELETE:
    if editor.cursor < length {
      _, width := utf8.decode_rune_in_string(value[editor.cursor:])
      
      for i in editor.cursor + width..<length {
        editor.buffer[i - width] = editor.buffer[i]
      }

      editor.length^ -= width
    }

  case KEY_SPACE, KEY_RETURN:

  case:
    return false
  }

  return true
}
