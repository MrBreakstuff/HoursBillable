package main

import "core:fmt"
import "base:runtime"
import sdl "vendor:sdl3"
import ttf "vendor:sdl3/ttf"
import clay "libs:clay"

DEFAULT_FPS :: 30
NS_PER_SECOND :: 1_000_000_000

limit_framerate :: proc(frame_start: u64, target_fps: u32 = DEFAULT_FPS) {
	if target_fps == 0 {
		return
	}
	
	target_frame_time := NS_PER_SECOND / u64(target_fps)
	elapsed_frame_time := sdl.GetTicksNS() - frame_start
	
	if elapsed_frame_time < target_frame_time {
		remaining_time := target_frame_time - elapsed_frame_time
		sdl.DelayNS(remaining_time)
	}
}

Frame_State :: struct {
	target_fps: u32,
	delta_time: f32,
	start: u64,
	previous: u64,
}

Platform_State :: struct {
	text_initialized: bool,
	sdl_initialized: bool,
	window_width: i32,
	window_height: i32,
	window: ^sdl.Window,
	renderer: ^sdl.Renderer,
	clay_memory: []u8,
}

App :: struct {
	frame: Frame_State,
	input: Input_State,
	ui: UI_State,
	running: bool,
	platform: Platform_State,
	text: Text_System,
	theme: Theme,
	application: Application_State,
  application_ui: Application_UI,
}

App_Result :: struct {
  command: Command_ID,
  has_command: bool,
}

error_handler :: proc "c" (errorData: clay.ErrorData) {
	context = runtime.default_context()
	fmt.eprintln(errorData)
}

measure_text :: proc "c" (
	text: clay.StringSlice,
	config: ^clay.TextElementConfig,
	user_data: rawptr,
) -> clay.Dimensions {
	system := cast(^Text_System)user_data
	
	font := get_font(system, config.fontId, config.fontSize)
	if font == nil { return {} }
	
	if text.length <= 0 {
		return {
			width = 0,
			height = f32(ttf.GetFontHeight(font)),
		}
	}
	
	width, height: i32
	
	if !ttf.GetStringSize(
		font, cast(cstring)text.chars,
		uint(text.length),
		&width, &height,
	) { return {} }
	
	return {
		width = f32(width),
		height = f32(height),
	}
}

app_init :: proc(app: ^App) -> bool {
	platform := &app.platform
	if !sdl.Init({.VIDEO}) {
		fmt.eprintln("SDL Init failed:", sdl.GetError())
		return false
	}
	platform.sdl_initialized = true
	
	platform.window_width = 1080
	platform.window_height = 720
	platform.window = sdl.CreateWindow("HoursBillable", platform.window_width, platform.window_height, {.RESIZABLE})
	if platform.window == nil {
		fmt.eprintln("window creation failed:", sdl.GetError())
		return false
	}
	
	platform.renderer = sdl.CreateRenderer(platform.window, nil)
	if platform.renderer == nil {
		fmt.eprintln("Renderer creation failed:", sdl.GetError())
		return false
	}
	sdl.SetRenderVSync(platform.renderer, 0)
	
	platform.clay_memory = make([]u8, int(clay.MinMemorySize()))
	arena := clay.CreateArenaWithCapacityAndMemory(uint(len(platform.clay_memory)), raw_data(platform.clay_memory))
	clay_context := clay.Initialize(arena, { f32(platform.window_width), f32(platform.window_height) }, {handler = error_handler})
	if clay_context == nil {
		fmt.eprintln("Clay initialization failed")
		return false
	}
	
	if !init_text_system(&app.text, platform.renderer) {
		fmt.eprintln("Text system initialization failed")
		return false
	}
	platform.text_initialized = true
	clay.SetMeasureTextFunction(measure_text, &app.text)
	
	app.frame.previous = sdl.GetTicksNS()
	app.frame.target_fps = DEFAULT_FPS
	init_input(&app.input, platform.window)
	app.theme = dark_theme()

	app.running = true
	
	return true
}

app_destroy :: proc(app: ^App) {
	platform := & app.platform
	if platform.text_initialized do destroy_text_system(&app.text)
	when ODIN_DEBUG { if platform.clay_memory != nil do delete(platform.clay_memory) }
	if platform.renderer != nil do sdl.DestroyRenderer(platform.renderer)

  if platform.window != nil {
    if sdl.TextInputActive(platform.window) {
      _ = sdl.StopTextInput(platform.window)
    }

    sdl.DestroyWindow(platform.window)
  }

	if platform.sdl_initialized do sdl.Quit()
}

app_begin_frame :: proc(app: ^App) {
	frame := &app.frame
	frame.start = sdl.GetTicksNS()
	frame.delta_time = f32(f64(frame.start - frame.previous) / NS_PER_SECOND)
	frame.previous = frame.start
	begin_input_frame(&app.input)
}

app_process_events :: proc(app: ^App) {
  platform := &app.platform
  event: sdl.Event

  for app.running && sdl.PollEvent(&event) {
    translated, supported := translate_input_event(&event)

    if supported {
        app_dispatch_event(app, translated)
    } else {
      #partial switch event.type {
      case .QUIT:
        execute_command(app, .Request_Quit)

      case .WINDOW_RESIZED:
        w, h: i32

        if sdl.GetWindowSize(platform.window, &w, &h) {
          platform.window_width = w
          platform.window_height = h
          clay.SetLayoutDimensions({f32(w), f32(h)})
        }

      case .MOUSE_WHEEL:
        direction: f32 = 1
        if event.wheel.direction == .FLIPPED { direction = -1 }

        app.input.scroll_x += event.wheel.x * direction
        app.input.scroll_y += event.wheel.y * direction
      }
    }
    
    app_sync_text_input(app)
  }
}

app_dispatch_event :: proc(app: ^App, event: Input_Event) {
  if !app.running do return
  input := &app.input
  ui := &app.ui

  defer sync_text_editor(ui)

  switch data in event {
  case Focus_Event:
    input.window_focused = data.focused
    if !data.focused do input.mouse_down = false
    dispatch_ui_event(ui, event)

  case Key_Event:
    if !input.window_focused do return

    if ui.editor.length != nil {
      if text_input_key(&ui.editor, data) do return
    }

    bindings := SHORTCUT_BINDINGS

    command, found := resolve_shortcut(data, bindings[:])

    if found {
      execute_command(app, command)
    } else {
      dispatch_ui_event(ui, event)
    }

  case Pointer_Motion_Event:
    input.mouse_x = data.x
    input.mouse_y = data.y

  case Pointer_Button_Event:
    input.mouse_x = data.x
    input.mouse_y = data.y

    if !input.window_focused do return
    if input.mouse_down == data.pressed do return

    input.mouse_down = data.pressed
    clay.SetPointerState({data.x, data.y}, input.mouse_down)

    target_id: u32
    has_target := false

    for i in 0..<ui.focus_count {
      element := &ui.focusable[i]

      if clay.PointerOver(element.id) {
        target_id = element.id.id
        has_target = true
        break
      }
    }

    dispatch_pointer_button(ui, data.pressed, target_id, has_target)

  case Text_Input_Event:
    if !input.window_focused do return
    if ui.editor.length == nil do return

    _ = text_input_insert(&ui.editor, string(data))
  }
}

app_update :: proc(app: ^App) {
	input := &app.input
	clay.SetPointerState({input.mouse_x, input.mouse_y}, input.mouse_down)
	clay.UpdateScrollContainers(true, {input.scroll_x, input.scroll_y}, app.frame.delta_time)
}

app_layout :: proc(app: ^App) -> clay.ClayArray(clay.RenderCommand) {
	ui_context := UI_Context {
		state = &app.ui,
		input = &app.input,
		theme = &app.theme,
	}

	begin_ui_frame(&ui_context)
	clay.BeginLayout()

	result := main_layout(&app.application, &app.application_ui, &ui_context)

	commands := clay.EndLayout(app.frame.delta_time)
	end_ui_frame(&ui_context)

  if result.has_command do execute_command(app, result.command)
  app_sync_text_input(app)
	
	return commands
}

app_render :: proc(app: ^App, commands: ^clay.ClayArray(clay.RenderCommand)) {
	renderer := app.platform.renderer
	sdl.SetRenderDrawColor(renderer, 0, 0, 0, 255)
	sdl.RenderClear(renderer)
	render_clay_commands(renderer, commands, &app.text)
	sdl.RenderPresent(renderer)
}

app_end_frame :: proc(app: ^App) {
	limit_framerate(app.frame.start, app.frame.target_fps)
}

print_app_layout :: proc() {
	fmt.println("App size:", size_of(App), "alignment:", align_of(App))
	fmt.println("running:", offset_of(App, running), size_of(bool))
	fmt.println("frame:", offset_of(App, frame), size_of(Frame_State))
	fmt.println("input:", offset_of(App, input), size_of(Input_State))
	fmt.println("ui:", offset_of(App, ui), size_of(UI_State))
	fmt.println("platform:", offset_of(App, platform), size_of(Platform_State))
	fmt.println("text:", offset_of(App, text), size_of(Text_System))
	fmt.println("theme:", offset_of(App, theme), size_of(Theme))
  fmt.println("application_state:", offset_of(App, application), size_of(Application_State))
  fmt.println("application_ui:", offset_of(App, application_ui), size_of(Application_UI))
}

app_sync_text_input :: proc(app: ^App) {
  window := app.platform.window

  if window == nil do return

  wants_text_input := app.running &&
                      app.input.window_focused &&
                      app.ui.editor.length != nil

  if wants_text_input == sdl.TextInputActive(window) do return

  if wants_text_input {
    if !sdl.StartTextInput(window) {
      fmt.eprintln("Unable to start text input:", sdl.GetError())
    }
  } else {
    if !sdl.StopTextInput(window) {
      fmt.eprintln("Unable to stop text input:", sdl.GetError())
    }
  }
}

main_layout :: proc(
  app: ^Application_State,
  navigation: ^Application_UI,
  ui_context: ^UI_Context,
) -> App_Result {
  result: App_Result
  theme := ui_context.theme

  if clay.UI(clay.ID("ApplicationRoot"))({
    layout = {
      sizing = {
        width = clay.SizingGrow(),
        height = clay.SizingGrow(),
      },
      layoutDirection = .LeftToRight,
      padding = clay.PaddingAll(theme.spacing.md),
      childGap = theme.spacing.md,
    },
    backgroundColor = theme.colors.surface,
  }) {
    // Sidebar
    if clay.UI(clay.ID("Navigation")) ({
      layout = {
        sizing = {
          width = clay.SizingFixed(200),
          height = clay.SizingGrow({}),
        },
        layoutDirection = .TopToBottom,
        padding = clay.PaddingAll(theme.spacing.sm),
        childGap = theme.spacing.sm,
      },
      backgroundColor = theme.colors.surface,
      cornerRadius = clay.CornerRadiusAll(theme.dimensions.corner_radius),
    }) {
      ui_text("Hours Billable", .Heading, theme.colors.text)

      if button(clay.ID("NavDashboard"), "Dashboard", ui_context) {
        result = {.Open_Dashboard, true}
      }

      if button(clay.ID("NavClients"), "Clients", ui_context) {
        result = {.Open_Clients, true}
      }

      if button(clay.ID("NavContracts"), "Contracts", ui_context) {
        result = {.Open_Contracts, true}
      }

      if button(clay.ID("NavInvoices"), "Invoices", ui_context) {
        result = {.Open_Invoices, true}
      }

      if button(clay.ID("NavSettings"), "Invoices", ui_context){
        result = {.Open_Settings, true}
      }

      if button(clay.ID("NavExit"), "Exit", ui_context) {
        result = {.Request_Quit, true}
      }
    }

    if clay.UI(clay.ID("ApplicationContent")) ({
      layout = {
        sizing = {
          width = clay.SizingGrow({}),
          height = clay.SizingGrow({}),
        },
        layoutDirection = .TopToBottom,
        padding = clay.PaddingAll(theme.spacing.md),
        childGap = theme.spacing.md,
      },
      backgroundColor = theme.colors.surface,
      cornerRadius = clay.CornerRadiusAll(theme.dimensions.corner_radius),
    }) {
      switch navigation.screen {
      case .Setup:
        ui_text("Business Setup", .Heading)
      
      case .Dashboard:
        ui_text("Dashboard", .Heading)

      case .Clients:
        ui_text("Clients", .Heading)

      case .Contracts:
        ui_text("Contracts", .Heading)

      case .Invoices:
        ui_text("Invoices", .Heading)

      case .Settings:
        ui_text("Settings", .Heading)
      }
    }
  }

  return result
}
