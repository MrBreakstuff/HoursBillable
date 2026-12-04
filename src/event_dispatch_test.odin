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
