package main

Shortcut_Binding :: struct {
	key: Key,
	modifiers: Modifiers,
	command: Command_ID,
	allow_repeat: bool,
}

SHORTCUT_BINDINGS :: [6]Shortcut_Binding {
  {
		key = KEY_Q,
		modifiers = {.Ctrl},
		command = .Request_Quit,
	},
  {
    key = KEY_1,
    modifiers = {.Ctrl},
    command = .Open_Dashboard,
  },
  {
    key = KEY_2,
    modifiers = {.Ctrl},
    command = .Open_Clients,
  },
  {
    key = KEY_3,
    modifiers = {.Ctrl},
    command = .Open_Contracts,
  },
  {
    key = KEY_4,
    modifiers = {.Ctrl},
    command = .Open_Invoices,
  },
  {
    key = KEY_5,
    modifiers = {.Ctrl},
    command = .Open_Settings,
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
