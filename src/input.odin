package main

import sdl "vendor:sdl3"

Input_State :: struct {
	mouse_down: bool,
	window_focused: bool,
	mouse_x, mouse_y: f32,
	scroll_x, scroll_y: f32,
}

init_input :: proc(input: ^Input_State, window: ^sdl.Window) {
	input^ = {}
	flags := sdl.GetWindowFlags(window)
	input.window_focused = .INPUT_FOCUS in flags
	
	_ = sdl.GetMouseState(&input.mouse_x, &input.mouse_y)
}

begin_input_frame :: proc(input: ^Input_State) {
	input.scroll_x = 0
	input.scroll_y = 0
}

translate_modifiers :: proc(mods: sdl.Keymod) -> Modifiers {
    result: Modifiers

    if .LCTRL in mods || .RCTRL in mods do result += {.Ctrl}
    if .LSHIFT in mods || .RSHIFT in mods do result += {.Shift}
    if .LALT in mods || .RALT in mods do result += {.Alt}
    if .LGUI in mods || .RGUI in mods do result += {.Super}
    if .MODE in mods do result += {.Alt_Graph}

    return result
}

translate_input_event :: proc(event: ^sdl.Event) -> (Input_Event, bool) {
  #partial switch event.type{
  case .KEY_DOWN, .KEY_UP:
    return Key_Event {
      key = Key(event.key.key),
      modifiers = translate_modifiers(event.key.mod),
      pressed = event.type == .KEY_DOWN,
      repeated = event.key.repeat,
    }, true

  case .WINDOW_FOCUS_LOST, .WINDOW_FOCUS_GAINED:
    return  Focus_Event {
      focused = event.type == .WINDOW_FOCUS_GAINED,
    }, true

  case .MOUSE_MOTION:
    return Pointer_Motion_Event {
      x = event.motion.x,
      y = event.motion.y,
    }, true

  case .MOUSE_BUTTON_DOWN, .MOUSE_BUTTON_UP:
    if event.button.button != sdl.BUTTON_LEFT do return {}, false
    return Pointer_Button_Event {
      x = event.button.x,
      y = event.button.y,
      pressed = event.type == .MOUSE_BUTTON_DOWN,
    }, true

  case .TEXT_INPUT:
    if event.text.text == nil do return {}, false

    return Text_Input_Event(string(event.text.text)), true
  }

  return {}, false
}
