package main

import clay "libs:clay"

UI_FOCUS_CAPACITY :: 256

Interactive_Element :: struct {
  id: clay.ElementId,
  enter_activates: bool,

  text_buffer: []u8,
  text_length: ^int,
}

UI_State :: struct {
	has_active: bool,
	has_focus: bool,
	active_id: u32,
	focused_id: u32,
  focus_count: int,
  activation_count: int,
  editor: Text_Editor,
  focusable: [UI_FOCUS_CAPACITY]Interactive_Element,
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
	active: bool,
	activated: bool,
}

begin_ui_frame :: proc(ui_ctx: ^UI_Context) {
	ui_ctx.state.focus_count = 0
}

end_ui_frame :: proc(ui_ctx: ^UI_Context) {
	state := ui_ctx.state
  focus_exists := false
  active_exists := false

  for i in 0..<state.focus_count {
    id := state.focusable[i].id.id
    if state.has_focus && id == state.focused_id do focus_exists = true
    if state.has_active && id == state.active_id do active_exists = true
  }

  if !focus_exists {
    state.has_focus = false
    state.focused_id = 0
  }

  if !active_exists {
    state.has_active = false
    state.active_id = 0
  }

  state.activation_count = 0
  sync_text_editor(state)
}
			
interact :: proc (
	ui_ctx: ^UI_Context,
	id: clay.ElementId,
	disabled: bool = false,
  enter_activates: bool = false,
  text_buffer: []u8 = nil,
  text_length: ^int = nil,
) -> Interaction_State {
	state := ui_ctx.state
	result: Interaction_State
	
	if disabled do return result
  assert(state.focus_count < len(state.focusable))

  state.focusable[state.focus_count] = {
    id = id,
    enter_activates = enter_activates,
    text_buffer = text_buffer,
    text_length = text_length,
  }

  state.focus_count += 1

  if !ui_ctx.input.window_focused do return result
	
	result.hovered = clay.PointerOver(id)
  result.active = state.has_active && state.active_id == id.id
  result.focused = state.has_focus && state.focused_id == id.id

  for i in 0..<state.activation_count {
    if state.activations[i] == id.id {
      result.activated = true
      break
    }
  }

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
      if state.focusable[i].id.id == state.focused_id {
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

  state.focused_id = state.focusable[next_index].id.id
  state.has_focus = true
}

activate_element :: proc(state: ^UI_State, id: u32) {
  for i in 0..<state.activation_count {
    if state.activations[i] == id do return
  }

  assert(state.activation_count < len(state.activations))

  state.activations[state.activation_count] = id
  state.activation_count += 1
}

dispatch_ui_event :: proc(state: ^UI_State, event: Input_Event) {
  #partial switch data in event {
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

      if element.id.id != state.focused_id do continue
      if data.key == KEY_RETURN && !element.enter_activates do return

      activate_element(state, element.id.id)

      return
    }
  }
}

dispatch_pointer_button :: proc (
  state: ^UI_State,
  pressed: bool,
  target_id: u32,
  has_target: bool,
) {
  if pressed {
    state.has_focus = has_target
    state.focused_id = target_id if has_target else 0

    state.has_active = has_target
    state.active_id = target_id if has_target else 0

    return
  }

  if state.has_active && has_target && state.active_id == target_id {
    activate_element(state, target_id)
  }

  state.has_active = false
  state.active_id = 0
}

sync_text_editor :: proc(state: ^UI_State) {
  if !state.has_focus {
    state.editor = {}
    return
  }

  for i in 0..<state.focus_count {
    element := &state.focusable[i]
    if element.id.id != state.focused_id do continue

    if element.text_length == nil {
      state.editor = {}
      return
    }

    if state.editor.length == element.text_length do return
      
    state.editor = {
      buffer = element.text_buffer,
      length = element.text_length,
      cursor = element.text_length^,
    }

    return
  }

  state.editor = {}
}
