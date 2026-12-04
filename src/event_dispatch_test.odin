package main

import "core:testing"

@(test)
test_shortcut_matching :: proc(t: ^testing.T) {
  bindings := SHORTCUT_BINDINGS

  event := Key_Event {
    key = KEY_T,
    modifiers = {.Ctrl},
    pressed = true,
  }

  command, found := resolve_shortcut(event, bindings[:])

  testing.expect(t, found)
  testing.expect(t, command == .Toggle_Text)

  event.modifiers = {.Ctrl, .Shift}

  _, found = resolve_shortcut(event, bindings[:])

  testing.expect(t, !found)
}

@(test)
test_shortcut_repeat :: proc(t: ^testing.T) {
    bindings := SHORTCUT_BINDINGS
    event := Key_Event {
      key = KEY_T,
      modifiers = {.Ctrl},
      pressed = true,
      repeated = true,
    }

    _, found := resolve_shortcut(event, bindings[:])

    testing.expect(t, !found)
}

@(test)
test_shortcut_release :: proc(t: ^testing.T) {
  bindings := SHORTCUT_BINDINGS

  event := Key_Event {
    key = KEY_Q,
    modifiers = {.Ctrl},
    pressed = false,
  }

  _, found := resolve_shortcut(event, bindings[:])

  testing.expect(t, !found)
}

@(test)
test_focus_event_ordering :: proc(t: ^testing.T) {
  state := Input_Dispatch_State {
    window_focused = true,
  }

  bindings := SHORTCUT_BINDINGS
  queue: Ring_Buffer(Input_Event, 8)

  events := [5]Input_Event {
    Key_Event {
      key = KEY_T,
      modifiers = {.Ctrl},
      pressed = true,
    },
    Focus_Event {
      focused = false,
    },
    Key_Event {
      key = KEY_T,
      modifiers = {.Ctrl},
      pressed = true,
    },
    Focus_Event {
      focused = true,
    },
    Key_Event {
      key = KEY_T,
      modifiers = {.Ctrl},
      pressed = true,
    },
  }

  for event in events {
    testing.expect(t, ring_push(&queue, event))
  }

  command_count := 0

  for !ring_is_empty(&queue) {
    event, ok := ring_pop(&queue)

    testing.expect(t, ok)

    command, found := dispatch_input_event(&state, event, bindings[:])
    if found {
        testing.expect(t, command == .Toggle_Text)
        command_count += 1
    }
  }

  testing.expect(t, command_count == 2)
  testing.expect(t, state.window_focused)
}

@(test)
test_focus_navigation :: proc(t: ^testing.T) {
  state: UI_State

  state.focusable[0] = {id = 10}
  state.focusable[1] = {id = 20}
  state.focusable[2] = {id = 30}
  state.focus_count = 3

  move_focus(&state)
  testing.expect(t, state.has_focus)
  testing.expect(t, state.focused_id == 10)

  move_focus(&state)
  testing.expect(t, state.focused_id == 20)
  
  move_focus(&state)
  testing.expect(t, state.focused_id == 30)

  move_focus(&state)
  testing.expect(t, state.focused_id == 10)
}

@(test)
test_focus_backwards :: proc(t: ^testing.T) {
  state: UI_State

  state.focusable[0] = {id = 10}
  state.focusable[1] = {id = 20}
  state.focusable[2] = {id = 30}
  state.focus_count = 3

  move_focus(&state, backwards = true)
  testing.expect(t, state.has_focus)
  testing.expect(t, state.focused_id == 30)

  move_focus(&state, backwards = true)
  testing.expect(t, state.focused_id == 20)
  
  move_focus(&state, backwards = true)
  testing.expect(t, state.focused_id == 10)

  move_focus(&state, backwards = true)
  testing.expect(t, state.focused_id == 30)
}

@(test)
test_focus_empty :: proc(t: ^testing.T) {
  state: UI_State

  state.has_focus = true
  state.focused_id = 10

  move_focus(&state)

  testing.expect(t, !state.has_focus)
  testing.expect(t, state.focused_id == 0)
}

@(test)
test_ordered_keyboard_activation :: proc(t: ^testing.T) {
  state: UI_State

  state.focusable[0] = {
    id = 10,
    enter_activates = true,
  }

  state.focusable[1] = {
    id = 20,
    enter_activates = true,
  }
  
  state.focus_count = 2

  events := [4]Input_Event {
    Key_Event {
      key = KEY_TAB,
      pressed = true,
    },
    Key_Event {
      key = KEY_RETURN,
      pressed = true,
    },
    Key_Event {
      key = KEY_TAB,
      pressed = true,
    },
    Key_Event {
      key = KEY_SPACE,
      pressed = true,
    },
  }

  for event in events {
    dispatch_ui_event(&state, event)
  }

  testing.expect(t, state.focused_id == 20)
  testing.expect(t, state.activation_count == 2)
  testing.expect(t, state.activations[0] == 10)
  testing.expect(t, state.activations[1] == 20)
}

@(test)
test_keyboard_focus_cancellation :: proc(t: ^testing.T) {
  state: UI_State

  state.focusable[0] = {
    id = 10,
    enter_activates = true,
  }

  state.focus_count = 1

  dispatch_ui_event(&state, Key_Event {
    key = KEY_TAB,
    pressed = true,
  })

  dispatch_ui_event(&state, Key_Event {
    key = KEY_RETURN,
    pressed = true,
  })

  testing.expect(t, state.has_focus)
  testing.expect(t, state.activation_count == 1)

  dispatch_ui_event(&state, Focus_Event { focused = false })

  testing.expect(t, !state.has_focus)
  testing.expect(t, state.activation_count == 0)
}


@(test)
test_keyboard_activation_keys :: proc(t: ^testing.T) {
  state: UI_State

  state.focusable[0] = {
    id = 10,
    enter_activates = false,
  }

  state.focus_count = 1

  move_focus(&state)

  dispatch_ui_event(&state, Key_Event {
    key = KEY_RETURN,
    pressed = true,
  })

  testing.expect(t, state.activation_count == 0)

  dispatch_ui_event(&state, Key_Event {
    key = KEY_SPACE,
    pressed = true,
  })

  testing.expect(t, state.activation_count == 1)
  testing.expect(t, state.activations[0] == 10)
}
