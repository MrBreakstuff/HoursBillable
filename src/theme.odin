package main

import clay "libs:clay"

Theme_Colors :: struct {
	background: clay.Color,
	surface: clay.Color,
	
	control_base: clay.Color,
	control_base_hovered: clay.Color,
	control_base_active: clay.Color,
	control_base_disabled: clay.Color,
	
	text: clay.Color,
	text_muted: clay.Color,
	text_disabled: clay.Color,
	text_on_primary: clay.Color,
	
	control_accent: clay.Color,
	control_accent_hovered: clay.Color,
	control_accent_active: clay.Color,
	control_accent_disabled: clay.Color,
	control_accent_unselected: clay.Color,
	
	primary: clay.Color,
	primary_hovered: clay.Color,
	primary_active: clay.Color,
	
	success: clay.Color,
	warning: clay.Color,
	danger: clay.Color,
	
	border: clay.Color,
	focus: clay.Color,
}

Theme_Spacing :: struct {
	xs: u16,
	sm: u16,
	md: u16,
	lg: u16,
	xl: u16,
}

Theme_Dimensions :: struct {
	control_height: f32,
	button_width: f32,
	
	checkbox_size: f32,
	radio_size: f32,
	
	toggle_width: f32,
	toggle_height: f32,
	toggle_padding: u16,
  
	
	corner_radius: f32,
	small_corner_radius: f32,
	
	border_width: u16,
  focus_width: u16,
}

Theme_Typography :: struct {
	display: Font_ID,
	heading: Font_ID,
	subheading: Font_ID,
	body: Font_ID,
	body_emphasis: Font_ID,
	button: Font_ID,
	caption: Font_ID,
}

Theme :: struct {
	colors: Theme_Colors,
	spacing: Theme_Spacing,
	dimensions: Theme_Dimensions,
	typography: Theme_Typography,
}

dark_theme :: proc() -> Theme {
    return Theme {
        colors = {
            background       = {30, 30, 46, 255},
            surface          = {49, 50, 68, 255},

            control_base          = {69, 71, 90, 255},
            control_base_hovered  = {88, 91, 112, 255},
            control_base_active   = {49, 50, 68, 255},
            control_base_disabled = {49, 50, 68, 255},

            text             = {205, 214, 244, 255},
            text_muted       = {166, 173, 200, 255},
            text_disabled    = {108, 112, 134, 255},
            text_on_primary  = {30, 30, 46, 255},

			control_accent		= {137, 180, 250, 255},
			control_accent_hovered = {160, 195, 255, 255},
			control_accent_active = {110, 150, 220, 255},
			control_accent_disabled = {108, 112, 134, 255},
			control_accent_unselected = {166, 173, 200, 255},

            primary          = {137, 180, 250, 255},
            primary_hovered  = {160, 195, 255, 255},
            primary_active   = {110, 150, 220, 255},

            success          = {166, 227, 161, 255},
            warning          = {249, 226, 175, 255},
            danger           = {243, 139, 168, 255},

            border           = {88, 91, 112, 255},
            focus            = {137, 180, 250, 255},
        },

        spacing = {
            xs = 4,
            sm = 8,
            md = 16,
            lg = 24,
            xl = 32,
        },

        dimensions = {
            control_height      = 40,
            button_width        = 180,

            checkbox_size       = 20,
            radio_size          = 20,

            toggle_width        = 44,
            toggle_height       = 24,
			toggle_padding	  = 3,

            corner_radius       = 6,
            small_corner_radius = 4,

            border_width        = 1,
            focus_width         = 2,
        },

        typography = {
            display       = .Display,
            heading       = .Heading,
            subheading    = .Subheading,
            body          = .Body,
            body_emphasis = .Body_Emphasis,
            button        = .Button,
            caption       = .Caption,
        },
    }
}
