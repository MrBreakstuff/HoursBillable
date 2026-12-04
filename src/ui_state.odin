package main

import clay "libs:clay"

UI_FOCUS_CAPACITY :: 256

UI_State :: struct {
	has_active: bool,
	has_focus: bool,
	press_consumed: bool,
	release_consumed: bool,
	active_id: u32,
	focused_id: u32,
  focus_count: int,
  activation_count: int,
  focusable: [UI_FOCUS_CAPACITY]Focusable_Element,
  activations: [UI_FOCUS_CAPACITY]u32,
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
	activated: bool,
}

Focusable_Element :: struct {
  id: u32,
  enter_activates: bool,
}

begin_ui_frame :: proc(ui_ctx: ^UI_Context) {
	state := ui_ctx.state
	input := ui_ctx.input
	
	state.press_consumed = false
	state.release_consumed = false
	
  state.focus_count = 0

	if input.mouse_cancelled || !input.window_focused {
		state.active_id = 0
		state.has_active = false
	}

  if !input.window_focused {
    state.focused_id = 0
    state.has_focus = false
    state.activation_count = 0
  }
}

end_ui_frame :: proc(ui_ctx: ^UI_Context) {
	state := ui_ctx.state
  input := ui_ctx.input

	if !ui_ctx.input.mouse_down {
		state.active_id = 0
		state.has_active = false
	}

  if input.mouse_pressed && !state.press_consumed {
    state.focused_id = 0
    state.has_focus = false
  }

  if state.has_focus {
    found := false

    for i in 0..<state.focus_count {
      if state.focusable[i].id == state.focused_id {
        found = true
        break
      }
    }

    if !found {
      state.focused_id = 0
      state.has_focus = false
    }
  }

  state.activation_count = 0
}
			
interact :: proc (
	ui_ctx: ^UI_Context,
	id: clay.ElementId,
	disabled: bool = false,
  enter_activates: bool = false,
) -> Interaction_State {
	state := ui_ctx.state
	input := ui_ctx.input
	result: Interaction_State
	
	if disabled {
		if state.has_active && state.active_id == id.id {
			state.has_active = false
			state.active_id = 0
		}

    if state.has_focus && state.focused_id == id.id {
      state.has_focus = false
      state.focused_id = 0
    }
		
		return result
	}

  assert(state.focus_count < len(state.focusable))

  state.focusable[state.focus_count] = {
    id = id.id,
    enter_activates = enter_activates,
  }

  state.focus_count += 1

  if !input.window_focused do return result
	
	result.hovered = clay.PointerOver(id)
	
  if !input.mouse_cancelled {
    if result.hovered &&
       input.mouse_pressed &&
       !state.press_consumed &&
       !state.has_active {

        state.active_id = id.id
        state.has_active = true
        state.press_consumed = true

        state.focused_id = id.id
        state.has_focus = true
        
        result.pressed = true
    }  

    result.active = state.has_active && state.active_id == id.id

    if result.active &&
       input.mouse_released &&
       !state.release_consumed {

         state.release_consumed = true
         result.released = true
         result.activated = result.hovered
         
         state.has_active = false
         state.active_id = 0
         
         result.active = false
    }
  }

  for i in 0..<state.activation_count {
      if state.activations[i] == id.id {
        result.activated = true
        break
      }
  }

	result.focused = state.has_focus && state.focused_id == id.id

	return result
}

move_focus :: proc(state: ^UI_State, backwards: bool = false) {
  if state.focus_count == 0 {
    state.has_focus = false
    state.focused_id = 0
    return
  }

  current_index := -1

  if state.has_focus {
    for i in 0..<state.focus_count {
      if state.focusable[i].id == state.focused_id {
        current_index = i
        break
      }
    }
  }

  next_index: int
  
  if current_index == -1 {
    next_index = state.focus_count -1 if backwards else 0
  } else if backwards {
    next_index = current_index - 1

    if next_index < 0 do next_index = state.focus_count -1
  } else {
    next_index = current_index + 1
    if next_index == state.focus_count do next_index = 0
  }

  state.focused_id = state.focusable[next_index].id
  state.has_focus = true
}

dispatch_ui_event :: proc(state: ^UI_State, event: Input_Event) {
  switch data in event {
  case Focus_Event:
    if !data.focused {
      state.has_focus = false
      state.focused_id = 0
      state.has_active = false
      state.active_id = 0
      state.activation_count = 0
    }

  case Key_Event:
    if !data.pressed || data.repeated do return

    if data.key == KEY_TAB {
      if data.modifiers == {} {
        move_focus(state)
      } else if data.modifiers == {.Shift} {
        move_focus(state, true)
      }

      return
    }

    if !state.has_focus || data.modifiers != {} do return
    if data.key != KEY_SPACE && data.key != KEY_RETURN do return

    for i in 0..<state.focus_count {
      element := &state.focusable[i]

      if element.id != state.focused_id do continue
      if data.key == KEY_RETURN && !element.enter_activates do return

        for j in 0..<state.activation_count {
          if state.activations[j] == element.id do return
        }

      assert(state.activation_count < len(state.activations))

      state.activations[state.activation_count] = element.id
      state.activation_count += 1

      return
    }
  }
}
