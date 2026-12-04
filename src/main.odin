package main

main :: proc() {
	app: App
	if !app_init(&app) do return
	for app.running {
		app_begin_frame(&app)
		app_process_events(&app)
		if !app.running do break
		
		app_update(&app)
		commands := app_layout(&app)
		if !app.running do break
		app_render(&app, &commands)
		app_end_frame(&app)
	}
}
