package main

import "core:testing"

@(test)
test_date_parse :: proc(t: ^testing.T) {
  date, ok := date_parse("2026-12-08")

  testing.expect(t, ok)
  testing.expect(t, date.year == 2026)
  testing.expect(t, date.month == 12)
  testing.expect(t, date.day == 8)
}

@(test)
test_date_invalid :: proc(t: ^testing.T) {
  values := [?]string {
    "",
    "2026-02-29",
    "2026-13-01",
    "2026-04-31",
    "2026-01-00",
    "2026/12/08",
    "2026-1-08",
    "abcd-ef-gh",
    "0000-01-01",
  }

  for value in values {
    _, ok := date_parse(value)
    testing.expect(t, !ok)
  }
}

@(test)
test_date_round_trip :: proc(t: ^testing.T) {
  date, ok := date_parse("2028-02-29")
  testing.expect(t, ok)

  buffer: Text_Buffer(10)
  testing.expect(t, date_format(date, &buffer))
  testing.expect(t, text_input_value(&buffer) == "2028-02-29")
  result, parsed := date_parse(text_input_value(&buffer))

  testing.expect(t, parsed)
  testing.expect(t, result == date)
}
