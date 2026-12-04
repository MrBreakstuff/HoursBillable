package main

import "core:fmt"

Command_ID :: enum u8 {
	Toggle_Text,
	Request_Quit,
}

Command_Handler :: proc(app: ^App)

command_toggle_text :: proc(app: ^App) {
	app.demo.show_second_text = !app.demo.show_second_text
}

command_request_quit :: proc(app: ^App) {
	app.running = false
}

Command_Descriptor :: struct {
	name: string,
	handler: Command_Handler,
}

COMMANDS := [Command_ID]Command_Descriptor {
	.Toggle_Text = {
		name = "Toggle text box",
		handler = command_toggle_text,
	},
	
	.Request_Quit = {
		name = "Request quit",
		handler = command_request_quit,
	},
}

execute_command :: proc(app: ^App, command: Command_ID) {
	descriptor := COMMANDS[command]
	
	if descriptor.handler == nil do return
	fmt.println("Command:", descriptor.name)
	
	descriptor.handler(app)
}