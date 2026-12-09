package main

import "core:testing"

@(test)
test_shortcut_matching :: proc(t: ^testing.T) {
  bindings := SHORTCUT_BINDINGS

  event := Key_Event {
    key = KEY_1,
    modifiers = {.Ctrl},
    pressed = true,
  }

  command, found := resolve_shortcut(event, bindings[:])

  testing.expect(t, found)
  testing.expect(t, command == .Open_Dashboard)

  event.modifiers = {.Ctrl, .Shift}

  _, found = resolve_shortcut(event, bindings[:])

  testing.expect(t, !found)
}

@(test)
test_shortcut_repeat :: proc(t: ^testing.T) {
    bindings := SHORTCUT_BINDINGS
    event := Key_Event {
      key = KEY_1,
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
test_navigation_command :: proc(t: ^testing.T) {
  app: App
  app.running = true

  testing.expect(t, app.application_ui.screen == .Setup)

  execute_command(&app, .Open_Clients)

  testing.expect(t, app.application_ui.screen == .Clients)
  testing.expect(t, app.running)
}

@(test)
test_navigation_clears_editor :: proc(t: ^testing.T) {
  app: App
  app.running = true
  buffer: Text_Buffer(32)

  app.ui.focusable[0] = {
      id = {id = 10},
      text_buffer = buffer.data[:],
      text_length = &buffer.length,
  }

  app.ui.focus_count = 1
  app.ui.has_focus = true
  app.ui.focused_id = 10

  sync_text_editor(&app.ui)

  testing.expect(t, text_input_insert(&app.ui.editor, "Example"))

  execute_command(&app, .Open_Clients)

  testing.expect(t, !app.ui.has_focus)
  testing.expect(t, !app.ui.has_active)
  testing.expect(t, app.ui.focus_count == 0)
  testing.expect(t, app.ui.editor.length == nil)

  testing.expect(t, text_input_value(&buffer) == "Example")
}

@(test)
test_focus_event_ordering :: proc(t: ^testing.T) {
  app: App
  app.running = true
  app.input.window_focused = true
  
  events := [5]Input_Event {
    Key_Event {
      key = KEY_1,
      modifiers = {.Ctrl},
      pressed = true,
    },
    Focus_Event {
      focused = false,
    },
    Key_Event {
      key = KEY_2,
      modifiers = {.Ctrl},
      pressed = true,
    },
    Focus_Event {
      focused = true,
    },
    Key_Event {
      key = KEY_3,
      modifiers = {.Ctrl},
      pressed = true,
    },
  }

  for event in events {
    app_dispatch_event(&app, event)
  }

  testing.expect(t, app.application_ui.screen == .Contracts)
  testing.expect(t, app.input.window_focused)
}

@(test)
test_shortcut_focus_gating :: proc(t: ^testing.T) {
  app: App
  app.running = true
  app.input.window_focused = true

  event := Key_Event {
    key = KEY_2,
    modifiers = {.Ctrl},
    pressed = true,
  }

  app_dispatch_event(&app, event)

  testing.expect(t, app.application_ui.screen == .Clients)

  app_dispatch_event(&app, Focus_Event {focused = false})

  app_dispatch_event(&app, Key_Event {
    key = KEY_3,
    modifiers = {.Ctrl},
    pressed = true,
  })

  testing.expect(t, app.application_ui.screen == .Clients)
  testing.expect(t, !app.input.window_focused)
}

@(test)
test_focus_navigation :: proc(t: ^testing.T) {
  state: UI_State

  state.focusable[0] = {id = {id = 10}}
  state.focusable[1] = {id = {id = 20}}
  state.focusable[2] = {id = {id = 30}}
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

  state.focusable[0] = {id = {id = 10}}
  state.focusable[1] = {id = {id = 20}}
  state.focusable[2] = {id = {id = 30}}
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
    id = {id = 10},
    enter_activates = true,
  }

  state.focusable[1] = {
    id = {id = 20},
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
    id = {id = 10},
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
    id = {id = 10},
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

@(test)
test_pointer_capture :: proc(t: ^testing.T) {
  state: UI_State

  dispatch_pointer_button(&state, true, 10, true)

  testing.expect(t, state.has_active)
  testing.expect(t, state.active_id == 10)
  testing.expect(t, state.focused_id == 10)

  dispatch_pointer_button(&state, false, 10, true)

  testing.expect(t, !state.has_active)
  testing.expect(t, state.activation_count == 1)
  testing.expect(t, state.activations[0] == 10)
}

@(test)
test_pointer_release_other :: proc(t: ^testing.T) {
  state: UI_State

  dispatch_pointer_button(&state, true, 10, true)
  dispatch_pointer_button(&state, false, 20, true)

  testing.expect(t, !state.has_active)
  testing.expect(t, state.activation_count == 0)
  testing.expect(t, state.focused_id == 10)
}

@(test)
test_pointer_press_outside :: proc(t: ^testing.T) {
  state: UI_State

  dispatch_pointer_button(&state, true, 0, false)
  dispatch_pointer_button(&state, false, 10, true)

  testing.expect(t, !state.has_active)
  testing.expect(t, !state.has_focus)
  testing.expect(t, state.activation_count == 0)
}

@(test)
test_mixed_input_ordering :: proc(t: ^testing.T) {
  state: UI_State

  state.focusable[0] = {id = {id = 10}}
  state.focusable[1] = {id = {id = 20}}
  state.focus_count = 2

  dispatch_pointer_button(&state, true, 10, true)
  dispatch_pointer_button(&state, false, 10, true)
  
  dispatch_ui_event(&state, Key_Event {
    key = KEY_TAB,
    pressed = true,
  })

  dispatch_ui_event(&state, Key_Event {
    key = KEY_SPACE,
    pressed = true,
  })

  testing.expect(t, state.focused_id == 20)
  testing.expect(t, state.activation_count == 2)
  testing.expect(t, state.activations[0] == 10)
  testing.expect(t, state.activations[1] == 20)
}

@(test)
test_pointer_focus_loss :: proc(t: ^testing.T) {
  state: UI_State

  dispatch_pointer_button(&state, true, 10, true)

  testing.expect(t, state.has_active)
  testing.expect(t, state.has_focus)

  dispatch_ui_event(&state, Focus_Event {
    focused = false,
  })

  dispatch_pointer_button(&state, false, 10, true)

  testing.expect(t, !state.has_active)
  testing.expect(t, !state.has_focus)
  testing.expect(t, state.activation_count == 0)
}

@(test)
test_text_input_insert :: proc(t: ^testing.T) {
  buffer: Text_Buffer(256)

  editor := Text_Editor {
    buffer = buffer.data[:],
    length = &buffer.length,
  }

  testing.expect(t, text_input_insert(&editor, "Hello"))
  testing.expect(t, text_input_value(&buffer) == "Hello")
  testing.expect(t, editor.cursor == 5)
  testing.expect(t, buffer.length == 5)

  editor.cursor = 0

  testing.expect(t, text_input_insert(&editor, "Say "))
  testing.expect(t, text_input_value(&buffer) == "Say Hello")
  testing.expect(t, editor.cursor == 4)
}

@(test)
test_text_input_edit_middle :: proc(t: ^testing.T) {
  buffer: Text_Buffer(256)

  editor := Text_Editor {
    buffer = buffer.data[:],
    length = &buffer.length,
  }

  testing.expect(t, text_input_insert(&editor, "ABC"))

  _ = text_input_key(&editor, {
    key = KEY_LEFT,
    pressed = true,
  })

  testing.expect(t, editor.cursor == 2)
  testing.expect(t, text_input_insert(&editor, "X"))
  testing.expect(t, text_input_value(&buffer) == "ABXC")

  _ = text_input_key(&editor, {
    key = KEY_BACKSPACE,
    pressed = true,
  })

  testing.expect(t, text_input_value(&buffer) == "ABC")
  testing.expect(t, editor.cursor == 2)

  _ = text_input_key(&editor,  {
    key = KEY_DELETE,
    pressed = true,
  })

  testing.expect(t, text_input_value(&buffer) == "AB")
  testing.expect(t, editor.cursor == 2)
}

@(test)
test_text_input_utf8 :: proc(t: ^testing.T) {
  buffer: Text_Buffer(256)

  editor := Text_Editor {
    buffer = buffer.data[:],
    length = &buffer.length,
  }

  testing.expect(t, text_input_insert(&editor, "AéB"))
  testing.expect(t, buffer.length == 4)
  testing.expect(t, editor.cursor == 4)

  _ = text_input_key(&editor, {
    key = KEY_LEFT,
    pressed = true,
  })

  testing.expect(t, editor.cursor == 3)

  _ = text_input_key(&editor, {
    key = KEY_LEFT,
    pressed = true,
  })

  testing.expect(t, editor.cursor == 1)

  _ = text_input_key(&editor, {
    key = KEY_RIGHT,
    pressed = true,
  })

  testing.expect(t, editor.cursor == 3)

  _ = text_input_key(&editor, {
    key = KEY_BACKSPACE,
    pressed = true,
  })

  testing.expect(t, text_input_value(&buffer) == "AB")
  testing.expect(t, editor.cursor == 1)
  testing.expect(t, buffer.length == 2)
}

@(test)
test_text_input_capacity :: proc(t: ^testing.T) {
  buffer: Text_Buffer(4)

  editor := Text_Editor {
    buffer = buffer.data[:],
    length = &buffer.length,
  }

  testing.expect(t, text_input_insert(&editor, "ABCD"))
  testing.expect(t, buffer.length == 4)

  testing.expect(t, !text_input_insert(&editor, "E"))
  testing.expect(t, !text_input_insert(&editor, "é"))

  testing.expect(t, text_input_value(&buffer) == "ABCD")

  _ = text_input_key(&editor, {
    key = KEY_BACKSPACE,
    pressed = true,
  })

  testing.expect(t, text_input_insert(&editor, "E"))
  testing.expect(t, text_input_value(&buffer) == "ABCE")
  testing.expect(t, buffer.length == 4)
}

@(test)
test_text_input_boundaries :: proc(t: ^testing.T) {
  buffer: Text_Buffer(256)

  editor := Text_Editor {
    buffer = buffer.data[:],
    length = &buffer.length,
  }

  _ = text_input_key(&editor, {
      key = KEY_BACKSPACE,
      pressed = true,
  })

  _ = text_input_key(&editor, {
      key = KEY_DELETE,
      pressed = true,
  })

  testing.expect(t, buffer.length == 0)
  testing.expect(t, editor.cursor == 0)

  testing.expect(t, text_input_insert(&editor, "ABC"))

  _ = text_input_key(&editor, {
      key = KEY_HOME,
      pressed = true,
  })

  testing.expect(t, editor.cursor == 0)

  _ = text_input_key(&editor, {
      key = KEY_LEFT,
      pressed = true,
  })

  testing.expect(t, editor.cursor == 0)

  _ = text_input_key(&editor, {
      key = KEY_END,
      pressed = true,
  })

  testing.expect(t, editor.cursor == 3)

  _ = text_input_key(&editor, {
      key = KEY_RIGHT,
      pressed = true,
  })

  testing.expect(t, editor.cursor == 3)

  _ = text_input_key(&editor, {
      key = KEY_BACKSPACE,
      pressed = true,
      repeated = true,
  })

  testing.expect(t, text_input_value(&buffer) == "AB")
  testing.expect(t, editor.cursor == 2)
  testing.expect(t, buffer.length == 2)
}

@(test)
test_ordered_text_input :: proc(t: ^testing.T) {
  app: App
  app.running = true
  app.input.window_focused = true

  first: Text_Buffer(32)
  second: Text_Buffer(64)

  app.ui.focusable[0] = {
    id = {id = 10},
    text_buffer = first.data[:],
    text_length = &first.length,
  }

  app.ui.focusable[1] = {
    id = {id = 20},
    text_buffer = second.data[:],
    text_length = &second.length,
  }

  app.ui.focus_count = 2

  dispatch_pointer_button(&app.ui, true, 10, true)
  dispatch_pointer_button(&app.ui, false, 10, true)

  sync_text_editor(&app.ui)

  events := [3]Input_Event {
    Text_Input_Event("A"),
    Key_Event {
      key = KEY_TAB,
      pressed = true,
    },
    Text_Input_Event("B"),
  }

  for event in events {
    app_dispatch_event(&app, event)
  }

  testing.expect(t, text_input_value(&first) == "A")
  testing.expect(t, text_input_value(&second) == "B")
  testing.expect(t, app.ui.focused_id == 20)

  testing.expect(t, app.ui.editor.length == &second.length)
}

@(test)
test_text_input_unfocused :: proc(t: ^testing.T) {
  app: App
  app.running = true
  app.input.window_focused = true

  buffer: Text_Buffer(32)

  app.ui.focusable[0] = {
    id = {id = 10},
    text_buffer = buffer.data[:],
    text_length = &buffer.length,
  }

  app.ui.focus_count = 1

  app_dispatch_event(
    &app,
    Text_Input_Event("A"),
  )

  testing.expect(t, buffer.length == 0)
  testing.expect(t, app.ui.editor.length == nil)
}

@(test)
test_editor_blur_preserves_text :: proc(t: ^testing.T) {
  app: App
  app.running = true
  app.input.window_focused = true

  buffer: Text_Buffer(32)

  app.ui.focusable[0] = {
    id = {id = 10},
    text_buffer = buffer.data[:],
    text_length = &buffer.length,
  }

  app.ui.focus_count = 1
  app.ui.has_focus = true
  app.ui.focused_id = 10

  sync_text_editor(&app.ui)

  app_dispatch_event(&app, Text_Input_Event("Project A"))

  app_dispatch_event(&app, Focus_Event {focused = false})

  testing.expect(t, app.ui.editor.length == nil)

  testing.expect(t, text_input_value(&buffer) == "Project A")
}

@(test)
test_editor_cursor_preserved :: proc(t: ^testing.T) {
  state: UI_State
  buffer: Text_Buffer(32)

  state.focusable[0] = {
    id = {id = 10},
    text_buffer = buffer.data[:],
    text_length = &buffer.length,
  }

  state.focus_count = 1
  state.has_focus = true
  state.focused_id = 10

  sync_text_editor(&state)

  testing.expect(
    t,
    text_input_insert(&state.editor, "ABC"),
  )

  state.editor.cursor = 1

  sync_text_editor(&state)

  testing.expect(t, state.editor.cursor == 1)
  testing.expect(t, buffer.length == 3)
}

@(test)
test_editor_focus_noneditable :: proc(t: ^testing.T) {
  app: App
  app.running = true
  app.input.window_focused = true

  buffer: Text_Buffer(32)

  app.ui.focusable[0] = {
    id = {id = 10},
    text_buffer = buffer.data[:],
    text_length = &buffer.length,
  }

  app.ui.focusable[1] = {
    id = {id = 20},
    enter_activates = true,
  }

  app.ui.focus_count = 2
  app.ui.has_focus = true
  app.ui.focused_id = 10

  sync_text_editor(&app.ui)

  app_dispatch_event(&app, Text_Input_Event("ABC"))

  app_dispatch_event(&app, Key_Event {
      key = KEY_TAB,
      pressed = true,
  })

  testing.expect(t, app.ui.focused_id == 20)
  testing.expect(t, app.ui.editor.length == nil)

  app_dispatch_event(&app, Text_Input_Event("DEF"))

  testing.expect(t, text_input_value(&buffer) == "ABC")
}
