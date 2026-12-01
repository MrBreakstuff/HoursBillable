package main

import clay "libs:clay"

control_background :: proc(
	theme: ^Theme,
	interaction: Interaction_State,
	disabled: bool = false,
	selected: bool = false,
) -> clay.Color {
	colors := &theme.colors
	
	if disabled do return colors.control_disabled
	if selected {
		if interaction.active && interaction.hovered do return colors.primary_active
		if interaction.hovered do return colors.primary_hovered
		
		return colors.primary
	}
	
	if interaction.active && interaction.hovered do return colors.control_active
	if interaction.hovered do return colors.control_hovered
	
	return colors.control
}

button :: proc(
	id: clay.ElementId,
	label: string,
	ui_context: ^UI_Context,
	disabled: bool = false
) -> bool {
	theme := ui_context.theme
	interaction := interact(ui_context, id, disabled)
	
	background := control_background(theme, interaction, disabled)
	foreground := theme.colors.text_disabled if disabled else theme.colors.text
	
	if clay.UI(id)({
		layout = {
			sizing = {
				width = clay.SizingFixed(theme.dimensions.button_width),
				height = clay.SizingFixed(theme.dimensions.control_height),
			},
			childAlignment = { x = .Center, y = .Center },
			padding = clay.PaddingAll(theme.spacing.sm),
		},
		backgroundColor = background,
		cornerRadius = clay.CornerRadiusAll(theme.dimensions.corner_radius),
	}) {
		ui_text(label, theme.typography.button, foreground)
	}
	
	return interaction.clicked
}

checkbox :: proc(
	id: clay.ElementId,
	label: string,
	is_checked: ^bool,
	ui_context: ^UI_Context,
	disabled: bool = false,
) -> bool {
	theme := ui_context.theme
	interaction := interact(ui_context, id, disabled)
	changed := interaction.clicked
	
	if changed do is_checked^ = !is_checked^
	
	background := control_background(theme, interaction, disabled, is_checked^)
	foreground := theme.colors.text_disabled if disabled else theme.colors.text
	indicator_color := theme.colors.text_disabled if disabled else theme.colors.text_on_primary
	indicator_size := theme.dimensions.checkbox_size
		
	if clay.UI(id)({
		layout = {
			sizing = { height = clay.SizingFixed(theme.dimensions.control_height) },
			layoutDirection = .LeftToRight,
			childAlignment = { y = .Center },
			childGap = theme.spacing.sm,
		},
	}) {
		if clay.UI()({
			layout = {
				sizing = {
					width = clay.SizingFixed(indicator_size),
					height = clay.SizingFixed(indicator_size),
				},
				childAlignment = { x = .Center, y = .Center },
			},
			backgroundColor = background,
			cornerRadius = clay.CornerRadiusAll(theme.dimensions.small_corner_radius),
		}) {
			if is_checked^ {
				if clay.UI() ({
					layout = {
						sizing = {
							width = clay.SizingFixed(indicator_size * 0.5),
							height = clay.SizingFixed(indicator_size * 0.5),
						},
					},
					backgroundColor = indicator_color,
					cornerRadius = clay.CornerRadiusAll(2),
				}) {}
			}
		}
		
		ui_text(label, theme.typography.body, foreground)
	}
	
	return changed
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
	changed := interaction.clicked
	if changed do is_toggled^ = !is_toggled^
	
	background := control_background(theme, interaction, disabled, is_toggled^)
	foreground := theme.colors.text
	thumb_color := theme.colors.text
	
	if disabled {
		foreground = theme.colors.text_disabled
		thumb_color = theme.colors.text_disabled
	} else if is_toggled^ {
		thumb_color = theme.colors.text_on_primary
	}
	
	thumb_size := dimensions.toggle_height - 2 * f32(dimensions.toggle_padding)
	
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
			cornerRadius = clay.CornerRadiusAll(dimensions.toggle_height /2),
		}) {
			if clay.UI() ({
				layout = { sizing = { width = clay.SizingFixed(thumb_size), height = clay.SizingFixed(thumb_size) } },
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
	previous_value: T,
	ui_context: ^UI_Context,
	disabled: bool = false,
) -> bool {
	theme := ui_context.theme
	interaction := interact(ui_context, id, disabled)
	changed := false
	
	if interaction.clicked && current_value^ != previous_value {
		current_value^ = previous_value
		changed = true
	}
	
	is_selected := current_value^ == previous_value
	
	background := control_background(theme, interaction, disabled, is_selected)
	foreground := theme.colors.text_disabled if disabled else theme.colors.text
	indicator_color := theme.colors.text_disabled if disabled else theme.colors.text_on_primary
	
	indicator_size := theme.dimensions.radio_size
	inner_size := indicator_size * 0.5
	
	if clay.UI(id) ({
		layout = {
			sizing = { height = clay.SizingFixed(theme.dimensions.control_height) },
			layoutDirection = .LeftToRight,
			childAlignment = { y = .Center },
			childGap = theme.spacing.sm,
		},
	}) {
		if clay.UI() ({
			layout = {
				sizing = {
					width = clay.SizingFixed(indicator_size),
					height = clay.SizingFixed(indicator_size),
				},
				childAlignment = { x = .Center, y = .Center },
			},
			backgroundColor = background,
			cornerRadius = clay.CornerRadiusAll(indicator_size / 2),
		}) {
			if is_selected {
				if clay.UI() ({
					layout = {
						sizing = {
							width = clay.SizingFixed(indicator_size),
							height = clay.SizingFixed(indicator_size),
						},
					},
					backgroundColor = indicator_color,
					cornerRadius = clay.CornerRadiusAll(inner_size / 2),
				}) {}
			}
		}
		
		ui_text(label, theme.typography.body, foreground)
	}
	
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