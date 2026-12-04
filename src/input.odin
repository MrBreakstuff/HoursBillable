package main

import sdl "vendor:sdl3"

Input_State :: struct {
	mouse_down: bool,
	mouse_pressed: bool,
	mouse_released: bool,
	mouse_cancelled: bool,
	window_focused: bool,
	// will currently have 3 bytes worth of padding between window_focused and mouse_x
	// this does not matter now, since we have only one input state and
	//	we're not doing anything with app state yet so we never have to worry about cache lines
	// We should consider having a pointer to this in the App state structure so that we
	//	get recurring state (hopefully) on a single cache line
	mouse_x: f32,
	mouse_y: f32,
	scroll_x: f32,
	scroll_y: f32,
}

init_input :: proc(input: ^Input_State, window: ^sdl.Window) {
	input^ = {}
	flags := sdl.GetWindowFlags(window)
	input.window_focused = .INPUT_FOCUS in flags
	
	_ = sdl.GetMouseState(&input.mouse_x, &input.mouse_y)
}

begin_input_frame :: proc(input: ^Input_State) {
	input.mouse_pressed = false
	input.mouse_released = false
	input.mouse_cancelled = false
	
	input.scroll_x = 0
	input.scroll_y = 0
}

process_input_event :: proc(input: ^Input_State, event: ^sdl.Event) {
	#partial switch event.type {
		case .MOUSE_MOTION:
			input.mouse_x = event.motion.x
			input.mouse_y = event.motion.y
		
		case .MOUSE_BUTTON_DOWN:
			input.mouse_x = event.button.x
			input.mouse_y = event.button.y
			
			if event.button.button == sdl.BUTTON_LEFT &&
			   input.window_focused &&
			   !input.mouse_down {
					input.mouse_down = true
					input.mouse_pressed = true
			}
			
		case .MOUSE_BUTTON_UP:
			input.mouse_x = event.button.x
			input.mouse_y = event.button.y
			
			if event.button.button == sdl.BUTTON_LEFT  && input.mouse_down {
				input.mouse_down = false
				input.mouse_released = true
			}
		
		case .MOUSE_WHEEL:
			direction: f32 = 1
			
			if event.wheel.direction == .FLIPPED do direction = -1
			
			input.scroll_x += event.wheel.x * direction
			input.scroll_y += event.wheel.y * direction
			
		case .WINDOW_FOCUS_LOST:
			input.window_focused = false
			
			if input.mouse_down || input.mouse_pressed do input.mouse_cancelled = true
			
			input.mouse_down = false
			input.mouse_pressed = false
			input.mouse_released = false
			
			
		case .WINDOW_FOCUS_GAINED:
			input.window_focused = true
	}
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
    }

    return {}, false
}
