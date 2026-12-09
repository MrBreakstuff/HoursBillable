package main

import "core:time/datetime"
Date :: datetime.Date

Client_ID :: distinct u64
Contract_ID :: distinct u64
Invoice_ID :: distinct u64
Money :: distinct i64
Quantity :: distinct i64
QUANTITY_SCALE :: 1000

Address :: struct {
  postal: Text_Buffer(32),
  city: Text_Buffer(64),
  state: Text_Buffer(64),
  country: Text_Buffer(64),
  address_1: Text_Buffer(256),
  address_2: Text_Buffer(256),
}

Contact :: struct {
  phone: Text_Buffer(32),
  company_name: Text_Buffer(128),
  contact_name: Text_Buffer(128),
  email: Text_Buffer(256),
  address: Address,
}

User_Business :: struct {
  tax_id: Text_Buffer(16),
  website: Text_Buffer(64),
  contact: Contact,
}

Contract :: struct {
  id: Contract_ID,
  client_id: Client_ID,
  name: Text_Buffer(128),
  description: Text_Buffer(512),
  purchase_order: Text_Buffer(64),
  start_date: Date,
  end_date: Date,
  settings: Invoice_Settings,
}

Contract_Form :: struct {
  start_date: Text_Buffer(10),
  end_date: Text_Buffer(10),
}

Client :: struct {
  id: Client_ID,
  contact: Contact,
}

Invoice_Row :: struct {
  date: Date,
  description: Text_Buffer(1024),
  units: Quantity,
  unit_cost: Money,
  total: f32,
}

Invoice_Period :: enum {
  Manual,
  Weekly,
  Biweekly,
  Monthly,
}

Invoice_Settings :: struct {
  skip_weekends: bool,
  default_quantity: Quantity,
  default_unit_cost: Money,
  period: Invoice_Period,
  payment_due_days: u16,
}

Invoice_Status :: enum {
  Draft,
  Issued,
  Paid,
  Void,
}

Invoice :: struct {
  id: Invoice_ID,
  client_id: Client_ID,
  contract_id: Contract_ID,
  invoice_number: Text_Buffer(32),
  invoice_name: Text_Buffer(128),
  description: Text_Buffer(512),
  settings: Invoice_Settings,

  period_start: Date,
  period_end: Date,
  invoice_date: Date,
  invoice_due: Date,
  payment_recieved: Date,

  status: Invoice_Status,
  invoice_items: [dynamic]Invoice_Row,
}

Application_State :: struct {
  user_business: User_Business,
  clients: [dynamic]Client,
  contracts: [dynamic]Contract,
  invoices: [dynamic]Invoice,
}

Screen :: enum {
  Setup,
  Dashboard,
  Clients,
  Contracts,
  Invoices,
  Settings,
}

Application_UI :: struct {
  screen: Screen,
  selected_client: Client_ID,
  selected_contract: Contract_ID,
  selected_invoice: Invoice_ID,
}

row_calculate_total :: proc(row: ^Invoice_Row) -> Money {
  amount := i64(row.units) * i64(row.unit_cost)

  if amount >= 0 {
    amount += QUANTITY_SCALE / 2
  } else {
    amount -= QUANTITY_SCALE / 2
  }

  return Money(amount / QUANTITY_SCALE)
}

invoice_calculate_total :: proc(invoice: ^Invoice) -> Money {
  total: Money
  for &row in invoice.invoice_items {
    total += row_calculate_total(&row)
  }
  
  return total
}

date_parse :: proc(value: string) -> (Date, bool) {
  if len(value) != 10 do return {}, false

  if value[4] != '-' || value[7] != '-' do return {}, false

  year, month, day: i64

  for i in 0..<len(value) {
    if i == 4 || i == 7 do continue

    character := value[i]
    if character < '0' || character > '9' do return {}, false

    digit := i64(character - '0')

    if i < 4 {
      year = year * 10 + digit
    } else if i < 7 {
      month = month * 10 + digit
    } else {
      day = day * 10 + digit
    }
  }

  if year == 0 do return {}, false

  date, err := datetime.components_to_date(year, month, day)

  return date, err == nil
}

date_format :: proc(date: Date, buffer: ^Text_Buffer($N)) -> bool {
  if N < 10 do return false
  if datetime.validate_date(date) != nil do return false
  if date.year < 1 || date.year > 9999 do return false

  year := date.year
  month := i64(date.month)
  day := i64(date.day)

  buffer.data[0] = u8(year / 1000) + '0'
  buffer.data[1] = u8(year / 100 % 10) + '0'
  buffer.data[2] = u8(year / 10 % 10) + '0'
  buffer.data[3] = u8(year % 10) + '0'
  buffer.data[4] = '-'
  buffer.data[5] = u8(month / 10) + '0'
  buffer.data[6] = u8(month % 10) + '0'
  buffer.data[7] = '-'
  buffer.data[8] = u8(day / 10) + '0'
  buffer.data[9] = u8(day % 10) + '0'

  buffer.length = 10

  return true
}

new_client :: proc() -> Client {
  client: Client

  return client
}

new_address :: proc() -> Address {
  address: Address

  return address
}
