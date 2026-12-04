package main

Key :: distinct u32

KEY_Q      :: Key(0x71)
KEY_T      :: Key(0x74)
KEY_TAB    :: Key(0x09)
KEY_RETURN :: Key(0x0D)
KEY_SPACE  :: Key(0x20)

Modifier :: enum u8 {
	Ctrl,
	Shift,
	Alt,
	Super,
	Alt_Graph,
}

Modifiers :: bit_set[Modifier; u8]

Key_Event :: struct {
	key: Key,
	modifiers: Modifiers,
	pressed: bool,
	repeated: bool,
}

Focus_Event :: struct {
	focused : bool,
}

Input_Event :: union {
    Key_Event,
    Focus_Event,
}

Input_Dispatch_State :: struct {
	window_focused: bool,
}

Event_Queue :: Ring_Buffer(Input_Event, 256)

Event_System :: struct {
	state: Input_Dispatch_State,
	queue: Event_Queue,
}

dispatch_input_event :: proc(
	state: ^Input_Dispatch_State,
	event: Input_Event,
	bindings: []Shortcut_Binding,
) -> (Command_ID, bool) {
  switch data in event {
  case Focus_Event:
    state.window_focused = data.focused
  
  case Key_Event:
    if state.window_focused do return resolve_shortcut(data, bindings)
  }
	
	return {}, false
}
