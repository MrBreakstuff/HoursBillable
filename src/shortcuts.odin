package main

Shortcut_Binding :: struct {
	key: Key,
	modifiers: Modifiers,
	command: Command_ID,
	allow_repeat: bool,
}

SHORTCUT_BINDINGS :: [2]Shortcut_Binding {
	{
		key = KEY_T,
		modifiers = {.Ctrl},
		command = .Toggle_Text,
	},
	{
		key = KEY_Q,
		modifiers = {.Ctrl},
		command = .Request_Quit,
	},
}

resolve_shortcut :: proc(event: Key_Event, bindings: []Shortcut_Binding) -> (Command_ID, bool) {
	if !event.pressed do return {}, false
	
	for binding in bindings {
		if event.key != binding.key do continue
		if event.modifiers != binding.modifiers do continue
		if event.repeated && !binding.allow_repeat do continue
		
		return binding.command, true
	}
	
	return {}, false
}