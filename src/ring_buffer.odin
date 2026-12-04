package main

Ring_Buffer :: struct($T: typeid, $N: int) {
	read_index:   int,
	write_index:  int,
	count:		int,
	
	items: [N]T,
}

ring_push :: proc(buffer: ^Ring_Buffer($T, $N), value: T) -> bool {
	#assert(N > 0)
	if buffer.count == N do return false
	
	buffer.items[buffer.write_index] = value
	buffer.write_index += 1
	
	if buffer.write_index == N do buffer.write_index = 0
	buffer.count += 1
	
	return true
}

ring_pop :: proc(buffer: ^Ring_Buffer($T, $N)) -> (T, bool) {
	if buffer.count == 0 do return {}, false
	
	value := buffer.items[buffer.read_index]
	buffer.read_index += 1
	
	if buffer.read_index == N do buffer.read_index = 0
	buffer.count -= 1
	
	return value, true
}

ring_peek :: proc(buffer: ^Ring_Buffer($T, $N)) -> (T, bool) {
	if buffer.count == 0 do return {}, false
	
	return buffer.items[buffer.read_index], true
}

ring_clear :: proc(buffer: ^Ring_Buffer($T, $N)) {
	buffer.read_index = 0
	buffer.write_index = 0
	buffer.count = 0
}

ring_is_empty :: proc(buffer: ^Ring_Buffer($T, $N)) -> bool {
	return buffer.count == 0
}

ring_is_full :: proc(buffer: ^Ring_Buffer($T, $N)) -> bool {
	return buffer.count == N
}