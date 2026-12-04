package main

import "core:testing"

@(test)
test_ring_buffer_empty :: proc(t: ^testing.T) {
	buffer: Ring_Buffer(int, 4)
	
	testing.expect(t, ring_is_empty(&buffer))
	_, ok := ring_pop(&buffer)
	testing.expect(t, !ok)
	
	_, ok = ring_peek(&buffer)
	testing.expect(t, !ok)
}

@(test)
test_ring_buffer_fifo :: proc(t: ^testing.T) {
	buffer: Ring_Buffer(int, 4)
	
	testing.expect(t, ring_push(&buffer, 10))
	testing.expect(t, ring_push(&buffer, 20))
	testing.expect(t, ring_push(&buffer, 30))
	
	for expected in ([]int{10, 20, 30}) {
		value, ok := ring_pop(&buffer)
	
		testing.expect(t, ok)
		testing.expect(t, value == expected)
	}
	testing.expect(t, ring_is_empty(&buffer))
}

@(test)
test_ring_buffer_overflow :: proc(t: ^testing.T) {
	buffer: Ring_Buffer(int, 2)
	
	testing.expect(t, ring_push(&buffer, 10))
	testing.expect(t, ring_push(&buffer, 20))
	
	testing.expect(t, ring_is_full(&buffer))
	testing.expect(t, !ring_push(&buffer, 30))
	
	value, ok := ring_pop(&buffer)
	testing.expect(t, ok)
	testing.expect(t, value == 10)
}

@(test)
test_ring_buffer_wrap :: proc(t: ^testing.T) {
	buffer: Ring_Buffer(int,  3)
	
	testing.expect(t, ring_push(&buffer, 1))
	testing.expect(t, ring_push(&buffer, 2))
	testing.expect(t, ring_push(&buffer, 3))
	
	value, ok := ring_pop(&buffer)
	testing.expect(t, ok && value == 1)
	
	value, ok = ring_pop(&buffer)
	testing.expect(t, ok && value ==2)
	
	testing.expect(t, ring_push(&buffer, 4))
	testing.expect(t, ring_push(&buffer, 5))
	
	for expected in ([]int{3, 4, 5}) {
		value, ok = ring_pop(&buffer)
		
		testing.expect(t, ok)
		testing.expect(t, value == expected)
	}
	
	testing.expect(t, ring_is_empty(&buffer))
}

@(test)
test_ring_buffer_peek_and_clear :: proc(t: ^testing.T) {
	buffer: Ring_Buffer(int, 4)
	
	testing.expect(t, ring_push(&buffer, 42))
	value, ok := ring_peek(&buffer)
	
	testing.expect(t, ok && value == 42)
	testing.expect(t, buffer.count == 1)
	
	ring_clear(&buffer)
	
	testing.expect(t, ring_is_empty(&buffer))
	testing.expect(t, buffer.read_index == 0)
	testing.expect(t, buffer.write_index == 0)
	testing.expect(t, buffer.count ==  0)
	
	testing.expect(t, ring_push(&buffer, 100))
	
	value, ok = ring_pop(&buffer)
	testing.expect(t, ok && value == 100)
}