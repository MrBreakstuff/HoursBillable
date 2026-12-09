package main

import "core:testing"

@(test)
test_invoice_row_total :: proc(t: ^testing.T) {
  row := Invoice_Row {
    units = Quantity(7500),
    unit_cost = Money(7600),
  }

  testing.expect(t, row_calculate_total(&row) == Money(57000))
}
