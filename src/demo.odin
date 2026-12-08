package main

import "core:fmt"
import clay "libs:clay"

Test_Selection :: enum {
    First,
    Second,
    Third,
    Fourth,
}

Demo_State :: struct {
    show_second_text: bool,
    test_selection: Test_Selection,
    integer_test_value: int,
    test_checkbox_values: [4]bool,
    project_name: Text_Buffer(128),
    client_name: Text_Buffer(256),
}

Demo_Result :: struct {
    command: Command_ID,
    has_command: bool,
}

init_demo :: proc(demo: ^Demo_State) {
    demo^ = Demo_State {
        test_selection = .Second,
        test_checkbox_values = {true, false, true, true},
    }
}

demo_layout :: proc(demo: ^Demo_State, ui_context: ^UI_Context) -> Demo_Result {
  result: Demo_Result
  theme := ui_context.theme

  // Descriptors are temporary; checkbox pointers borrow demo-owned values.
	test_options := [4]Radio_Option(Test_Selection) {
		{
			id = clay.ID("TestRadioFirst"),
			label = "First Option",
			value = .First,
		},
		{
			id = clay.ID("TestRadioSecond"),
			label = "Second Option",
			value = .Second,
			disabled = true,
		},
		{
			id = clay.ID("TestRadioThird"),
			label = "Third Option",
			value = .Third,
		},
		{
			id = clay.ID("TestRadioDisabled"),
			label = "Disabled Option",
			value = .Fourth,
			disabled = true,
		},
	}
	
	integer_test_options := [3]Radio_Option(int) {
		{
			id = clay.ID("TestRadioOne"),
			label = "Option One",
			value = 1,
		},
		{
			id = clay.ID("TestRadioTwo"),
			label = "Option Two",
			value = 2,
		},
		{	
			id = clay.ID("TestRadioThree"),
			label = "Option Three",
			value = 3,
		},	
	}

	
	test_checkbox_options := [4]Checkbox_Option {
	{
		id = clay.ID("TestCheckFirst"),
		label = "First checkbox",
		is_checked = &demo.test_checkbox_values[0],
	},
    {
        id = clay.ID("TestCheckSecond"),
        label = "Second checkbox",
        is_checked = &demo.test_checkbox_values[1],
    },
    {
        id = clay.ID("TestCheckThird"),
        label = "Third checkbox",
        is_checked = &demo.test_checkbox_values[2],
    },
    {
        id = clay.ID("TestCheckFourth"),
        label = "Disabled checkbox",
        is_checked = &demo.test_checkbox_values[3],
        disabled = true,
    },
}	
	
	if clay.UI(clay.ID("Root"))({
		layout = {
			sizing = {width = clay.SizingGrow({}), height = clay.SizingGrow({})},
			layoutDirection = .TopToBottom,
			padding = clay.PaddingAll(theme.spacing.md),
			childGap = theme.spacing.md,
		},
		backgroundColor = theme.colors.background,
	}) {
		label := "Hide text box" if demo.show_second_text else "Show text box"

    if button(clay.ID("ExitApplication"), "Exit application", ui_context) {
      result.command = .Request_Quit
      result.has_command = true
    }

    ui_text("Project Name", theme.typography.body, theme.colors.text)
		text_input(clay.ID("ProjectName"), &demo.project_name, "Enter project name", ui_context)
    ui_text("Client Name", theme.typography.body, theme.colors.text)
		text_input(clay.ID("ClientName"), &demo.client_name, "Enter client name", ui_context)

		if button(clay.ID("ToggleText"), label, ui_context) {
      result.command = .Toggle_Text
      result.has_command = true
		}
		
		if checkbox(clay.ID("ShowSecondText"), "Show second text box", &demo.show_second_text, ui_context) {
			fmt.println("Show second text:", demo.show_second_text)
		}
		
		if toggle_switch(clay.ID("ToggleSwitch"), "Show second text box", &demo.show_second_text, ui_context) {
			fmt.println("Show second text:", demo.show_second_text)
		}
		
		if radio_group(clay.ID("TestRadioGroup"), test_options[:], &demo.test_selection, ui_context) {
			fmt.println("Selection changed:", demo.test_selection)
		}
		
		if radio_group(clay.ID("TestIntRadioGroup"), integer_test_options[:], &demo.integer_test_value, ui_context) {
			fmt.println("Integer Selection changed:", demo.integer_test_value)
		}
		
		if checkbox_group(clay.ID("TestCheckboxGroup"), test_checkbox_options[:], ui_context, horizontal = true) {
			fmt.println("Checkbox values changed:", demo.test_checkbox_values)
		}
		
		if clay.UI(clay.ID("TextRow"))({
			layout = {
				layoutDirection = .LeftToRight,
				childGap = 16,
			},
		}) {
			if clay.UI(clay.ID("Box"))({
				layout = {
					sizing = {
						width	= clay.SizingFixed(200),
						height   = clay.SizingFixed(100),
					},
					layoutDirection = .TopToBottom,
					childAlignment = { x = .Center, y = .Center },
				},
				backgroundColor = {137, 180, 250, 255},
				cornerRadius = clay.CornerRadiusAll(8),
			}) {
				ui_text("Hours Billable", .Heading)
				ui_text("Track your time and manage projects", .Body, {180, 190, 205, 255})
			}
			
			if demo.show_second_text {
				if clay.UI(clay.ID("SecondBox"))({
					layout = {
						sizing = {
							width = clay.SizingFixed(200),
							height = clay.SizingFixed(100),
						},
						childAlignment = { x = .Center, y = .Center },
					},
					backgroundColor = {166, 227, 161, 255},
					cornerRadius = clay.CornerRadiusAll(8),
				}) {
					ui_text("Second text box", .Heading)
				}
			}
		}
	}

  return result
}
