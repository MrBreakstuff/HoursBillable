package main

Key :: distinct u32

KEY_1         :: Key(0x31)
KEY_2         :: Key(0x32)
KEY_3         :: Key(0x33)
KEY_4         :: Key(0x34)
KEY_5         :: Key(0x35)
KEY_Q         :: Key(0x71)
KEY_T         :: Key(0x74)
KEY_TAB       :: Key(0x09)
KEY_RETURN    :: Key(0x0D)
KEY_SPACE     :: Key(0x20)
KEY_BACKSPACE :: Key(0x08)
KEY_DELETE    :: Key(0x7F)
KEY_HOME      :: Key(0x4000004A)
KEY_END       :: Key(0x4000004D)
KEY_RIGHT     :: Key(0x4000004F)
KEY_LEFT      :: Key(0x40000050)

Modifier :: enum u8 {
	Ctrl,
	Shift,
	Alt,
	Super,
	Alt_Graph,
}

Modifiers :: bit_set[Modifier; u8]

Key_Event :: struct {
	key: Key,
	modifiers: Modifiers,
	pressed: bool,
	repeated: bool,
}

Focus_Event :: struct {
	focused : bool,
}

Pointer_Motion_Event :: struct {
    x, y: f32,
}

Pointer_Button_Event :: struct {
    x, y: f32,
    pressed: bool,
}

Text_Input_Event :: distinct string

Input_Event :: union {
    Key_Event,
    Focus_Event,
    Pointer_Motion_Event,
    Pointer_Button_Event,
    Text_Input_Event,
}
