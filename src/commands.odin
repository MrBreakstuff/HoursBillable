package main

import "core:fmt"

Command_ID :: enum u8 {
	Request_Quit,

  Open_Setup,
  Open_Dashboard,
  Open_Clients,
  Open_Contracts,
  Open_Invoices,
  Open_Settings,
}

navigate_to :: proc(app: ^App, screen: Screen) {
  if app.application_ui.screen == screen do return

  app.ui = {}

  app.application_ui.screen = screen
}

execute_command :: proc(app: ^App, command: Command_ID) {
	fmt.println("Command:", command)
	
  switch command {
  
  case .Request_Quit:
    app.running = false

  case .Open_Setup:
    navigate_to(app, .Setup)

  case .Open_Dashboard:
    navigate_to(app, .Dashboard)

  case .Open_Clients:
    navigate_to(app, .Clients)

  case .Open_Contracts:
    navigate_to(app, .Contracts)

  case .Open_Invoices:
    navigate_to(app, .Invoices)

  case .Open_Settings:
    navigate_to(app, .Settings)
  }
}
