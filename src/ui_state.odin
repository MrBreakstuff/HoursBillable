package main

import clay "libs:clay"

UI_State :: struct {
	has_active: bool,
	has_focus: bool,
	active_id: u32,
	focused_id: u32,
	press_consumed: bool,
	release_consumed: bool,
}

UI_Context :: struct {
	state: ^UI_State,
	input: ^Input_State,
	theme: ^Theme,
}

Interaction_State :: struct {
	hovered: bool,
	focused: bool,
	pressed: bool,
	active: bool,
	released: bool,
	clicked: bool,
}

begin_ui_frame :: proc(ui_ctx: ^UI_Context) {
	state := ui_ctx.state
	input := ui_ctx.input
	
	state.press_consumed = false
	state.release_consumed = false
	
	if input.mouse_cancelled || !input.window_focused {
		state.focused_id = 0
		state.has_focus = false
		state.active_id = 0
		state.has_active = false
	}
}

end_ui_frame :: proc(ui_ctx: ^UI_Context) {
	state := ui_ctx.state
	if !ui_ctx.input.mouse_down {
		state.active_id = 0
		state.has_active = false
	}
}
			
interact :: proc (
	ui_ctx: ^UI_Context,
	id: clay.ElementId,
	disabled: bool = false,
) -> Interaction_State {
	state := ui_ctx.state
	input := ui_ctx.input
	result: Interaction_State
	
	if disabled || !input.window_focused || input.mouse_cancelled {
		if state.has_active && state.active_id == id.id {
			state.has_active = false
			state.active_id = 0
		}
		
		return result
	}
	
	result.hovered = clay.PointerOver(id)
	
	result.focused = state.has_focus && state.focused_id == id.id
	
	if result.hovered && input.mouse_pressed &&
	   !state.press_consumed && !state.has_active {
			state.active_id = id.id
			state.has_active = true
			state.press_consumed = true
			
			result.pressed = true
	}
	
	result.active = state.has_active && state.active_id == id.id
	
	if result.active && input.mouse_released && !state.release_consumed {
		state.release_consumed = true
		
		result.released = true
		result.clicked = result.hovered
		
		state.has_active = false
		state.active_id = 0
		
		result.active = false
	}
	
	return result
}