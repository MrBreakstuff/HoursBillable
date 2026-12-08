package main

import clay "libs:clay"

control_base_color :: proc(
	theme: ^Theme,
	interaction: Interaction_State,
	disabled: bool = false,
	selected: bool = false,
) -> clay.Color {
	colors := &theme.colors
	
	if disabled do return colors.control_base_disabled
	if selected {
		if interaction.active && interaction.hovered do return colors.primary_active
		if interaction.hovered do return colors.primary_hovered
		
		return colors.primary
	}
	
	if interaction.active && interaction.hovered do return colors.control_base_active
	if interaction.hovered do return colors.control_base_hovered
	
	return colors.control_base
}

control_accent_color :: proc(
	theme: ^Theme,
	interaction: Interaction_State,
	disabled: bool = false,
	selected: bool = true,
) -> clay.Color {
	colors := &theme.colors
	
	if disabled do return colors.control_accent_disabled
	if !selected do return colors.control_accent_unselected
	if interaction.active && interaction.hovered do return colors.control_accent_active
	if interaction.hovered do return colors.control_accent_hovered
	
	return colors.control_accent
}

button :: proc(
	id: clay.ElementId,
	label: string,
	ui_context: ^UI_Context,
	disabled: bool = false
) -> bool {
	theme := ui_context.theme
	interaction := interact(ui_context, id, disabled, enter_activates = true)
	
	background := control_base_color(theme, interaction, disabled)
	foreground := control_text_color(theme, disabled)
  focus_width := theme.dimensions.focus_width if interaction.focused else 0
	
	if clay.UI(id)({
		layout = {
			sizing = {
				width = clay.SizingFit({min = theme.dimensions.button_width}),
				height = clay.SizingFit({min = theme.dimensions.control_height}),
			},
			childAlignment = { x = .Center, y = .Center },
			padding = clay.PaddingAll(theme.spacing.sm),
		},
		backgroundColor = background,
		cornerRadius = clay.CornerRadiusAll(theme.dimensions.corner_radius),
    border = {
      color = theme.colors.focus,
      width = clay.BorderAll(focus_width),
    },
	}) {
		ui_text(label, theme.typography.button, foreground)
	}
	
	return interaction.activated
}

selection_indicator :: proc(
	theme: ^Theme,
	interaction: Interaction_State,
	selected: bool,
	disabled: bool,
	circular: bool,
) {
	size := theme.dimensions.radio_size if circular else theme.dimensions.checkbox_size
	inner_size := size * 0.6
	outer_radius := size / 2 if circular else theme.dimensions.small_corner_radius
	inner_radius := inner_size / 2 if circular else theme.dimensions.small_corner_radius / 2
	background := control_base_color(theme, interaction, disabled)
	foreground := control_accent_color(theme, interaction, disabled, selected)
  focus_width := theme.dimensions.focus_width if interaction.focused else 0
	
	if clay.UI()({
		layout = {
			sizing = {
				width = clay.SizingFixed(size),
				height = clay.SizingFixed(size),
			},
			childAlignment = { x = .Center, y = .Center },
		},
		backgroundColor = background,
		cornerRadius = clay.CornerRadiusAll(outer_radius),
    border = {
      color = theme.colors.focus,
      width = clay.BorderAll(focus_width),
    },
	}) {
		if selected {
			if clay.UI() ({
				layout = {
					sizing = {
						width = clay.SizingFixed(inner_size),
						height = clay.SizingFixed(inner_size),
					},
				},
				backgroundColor = foreground,
				cornerRadius = clay.CornerRadiusAll(inner_radius),
			}) {}
		}
	}
}

selection_row :: proc(
	id: clay.ElementId,
	label: string,
	theme: ^Theme,
	interaction: Interaction_State,
	selected: bool,
	disabled: bool,
	circular: bool,
) {
	if clay.UI(id) ({
		layout = {
			sizing = { height = clay.SizingFixed(theme.dimensions.control_height) },
			layoutDirection = .LeftToRight,
			childAlignment = { y = .Center },
			childGap = theme.spacing.sm,
		},
	}) {
		selection_indicator(theme, interaction, selected, disabled, circular)
		ui_text(label, theme.typography.body, control_text_color(theme, disabled))
	}
}

control_text_color :: proc(theme: ^Theme, disabled: bool) -> clay.Color {
	return theme.colors.text_disabled if disabled else theme.colors.text
}

checkbox :: proc(
	id: clay.ElementId,
	label: string,
	is_checked: ^bool,
	ui_context: ^UI_Context,
	disabled: bool = false,
) -> bool {
	interaction := interact(ui_context, id, disabled)
	if interaction.activated do is_checked^ = !is_checked^
	
	selection_row(id, label, ui_context.theme, interaction, is_checked^, disabled, false)
	
	return interaction.activated
}

toggle_switch :: proc(
	id: clay.ElementId,
	label: string,
	is_toggled: ^bool,
	ui_context: ^UI_Context,
	disabled: bool = false,
) -> bool {
	theme := ui_context.theme
	dimensions := &theme.dimensions
	interaction := interact(ui_context, id, disabled)
	changed := interaction.activated
	if changed do is_toggled^ = !is_toggled^
	
	background := control_base_color(theme, interaction, disabled)
	foreground := control_text_color(theme, disabled)
	thumb_color := control_accent_color(theme, interaction, disabled, is_toggled^)
	thumb_size := dimensions.toggle_height - 2 * f32(dimensions.toggle_padding)
  focus_width := dimensions.focus_width if interaction.focused else 0
	
	if clay.UI(id)({
		layout = {
			sizing = { height = clay.SizingFixed(dimensions.control_height) },
			layoutDirection = .LeftToRight,
			childAlignment = { y = .Center },
			childGap = theme.spacing.sm,
		},
	}) {
		if clay.UI() ({
			layout = {
				sizing = {
					width = clay.SizingFixed(dimensions.toggle_width),
					height = clay.SizingFixed(dimensions.toggle_height),
				},
				padding = clay.PaddingAll(dimensions.toggle_padding),
				childAlignment = {
					x = .Right if is_toggled^ else .Left,
					y = .Center,
				},
			},
			backgroundColor = background,
			cornerRadius = clay.CornerRadiusAll(dimensions.toggle_height / 2),
      border = {
        color = theme.colors.focus,
        width = clay.BorderAll(focus_width),
      },
		}) {
			if clay.UI() ({
				layout = {
					sizing = {
						width = clay.SizingFixed(thumb_size),
						height = clay.SizingFixed(thumb_size),
					},
				},
				backgroundColor = thumb_color,
				cornerRadius = clay.CornerRadiusAll(thumb_size / 2),
			}) {}
		}
		
		ui_text(label, theme.typography.body, foreground)
	}
	
	return changed
}

radio_button :: proc(
	id: clay.ElementId,
	label: string,
	current_value: ^$T,
	option_value: T,
	ui_context: ^UI_Context,
	disabled: bool = false,
) -> bool {
	interaction := interact(ui_context, id, disabled)
	changed := interaction.activated && current_value^ != option_value
	if changed do current_value^ = option_value
	selected := current_value^ == option_value
	
	selection_row(id, label, ui_context.theme, interaction, selected, disabled, true)
	return changed
}


Radio_Option :: struct($T: typeid) {
	id: clay.ElementId,
	label: string,
	value: T,
	disabled: bool,
}
			
radio_group :: proc(
	id: clay.ElementId,
	options: []Radio_Option($T),
	current_value: ^T,
	ui_context: ^UI_Context,
	disabled: bool = false,
	horizontal: bool = false,
) -> bool {
	theme := ui_context.theme
	changed := false
	
	if clay.UI(id)({
		layout = {
			layoutDirection = .LeftToRight if horizontal else .TopToBottom,
			childGap = theme.spacing.md if horizontal else theme.spacing.xs,
		},
	}) {
		for option in options {
			option_changed := radio_button(
				option.id,
				option.label,
				current_value,
				option.value,
				ui_context,
				disabled || option.disabled,
			)
			
			if option_changed do changed = true
		}
	}
	
	return changed
}

Checkbox_Option :: struct {
	id: clay.ElementId,
	label: string,
	is_checked: ^bool,
	disabled: bool,
}

checkbox_group :: proc(
	id: clay.ElementId,
	options: []Checkbox_Option,
	ui_context: ^UI_Context,
	disabled: bool = false,
	horizontal: bool = false,
) -> bool {
	theme := ui_context.theme
	changed := false
	
	if clay.UI(id) ({
		layout = {
			layoutDirection = .LeftToRight if horizontal else .TopToBottom,
			childGap = theme.spacing.md if horizontal else theme.spacing.xs,
		},
	}) {
		for option in options {
			if checkbox(option.id, option.label, option.is_checked, ui_context, disabled || option.disabled) {
				changed = true
			}
		}
	}
	
	return changed
}

text_input :: proc(
  id: clay.ElementId,
  buffer: ^Text_Buffer($N),
  placeholder: string,
  ui_context: ^UI_Context,
  disabled: bool = false,
) {
  theme := ui_context.theme
  interaction := interact(ui_context, id, disabled, text_buffer = buffer.data[:],
                                                    text_length = &buffer.length)

  value := text_input_value(buffer)
  editor := &ui_context.state.editor

  editing := interaction.focused && editor.length == &buffer.length

  background := theme.colors.control_base_disabled if disabled else theme.colors.surface
  foreground := control_text_color(theme, disabled)
  
  border_color := theme.colors.border
  border_width := theme.dimensions.border_width

  if interaction.focused {
    border_color = theme.colors.focus
    border_width = theme.dimensions.focus_width
  } 

  if clay.UI(id)({
    layout = {
      sizing = {
        width = clay.SizingFit({min = 320}),
        height = clay.SizingFit({min = theme.dimensions.control_height}),
      },
      layoutDirection = .LeftToRight,
      childAlignment = {y = .Center},
      padding = clay.PaddingAll(theme.spacing.sm),
    },
    backgroundColor = background,
    cornerRadius = clay.CornerRadiusAll(theme.dimensions.corner_radius),
    border = {
      color = border_color,
      width = clay.BorderAll(border_width),
    },
  }) {
    if editing {
      if editor.cursor > 0 {
        ui_text_dynamic(value[:editor.cursor], theme.typography.body)
      }

      if clay.UI()({
        layout = {
          sizing = {
            width = clay.SizingFixed(1),
            height = clay.SizingFixed(f32(FONT_SPECS[theme.typography.body].size)),
          },
        },
        backgroundColor = theme.colors.text,
      }) {}

      if editor.cursor < buffer.length {
        ui_text_dynamic(value[editor.cursor:], theme.typography.body, foreground)
      }     
    }else if buffer.length == 0 {
      ui_text_dynamic(placeholder, theme.typography.body, theme.colors.text_muted)
    } else {
      ui_text_dynamic(value, theme.typography.body, foreground)
    }
  }
}
