# Ruby client for barcode lookup, sneaker prices and eBay sold prices

A small gem for the [Barcodes.gg](https://barcodes.gg) API. It needs Ruby 2.7 or later and no other gem.

- **Barcode lookup:** from a UPC, EAN or GTIN to the sneaker or streetwear item, its style code and its size.
- **Resale prices per size:** StockX, Alias (GOAT), eBay and ten other marketplaces.
- **eBay sold prices:** what any product sold for on 16 eBay sites, with the median, the units sold and the sell-through.
- **Offline functions:** check digit, GTIN validation and GTIN-14 as a database key. They need no account and send no request.

We run the API, and this gem is ours.

```sh
gem install barcodes-gg
```

Or in a Gemfile: `gem "barcodes-gg"`.

## Validate a UPC, EAN or GTIN (offline)

```ruby
require "barcodes_gg"

BarcodesGg::Gtin.valid?("194182854817")        # => true
BarcodesGg::Gtin.check_digit("400638133393")   # => 1
BarcodesGg::Gtin.to_gtin14("194182854817")     # => "00194182854817"
```

Keep a barcode as a string, never as a number. A number loses the zeros at the front of a UPC.

## Look up a barcode

Make an account on [barcodes.gg](https://barcodes.gg/pricing) and create an API token. A new account has 250 test calls for 7 days, without a payment method.

```ruby
client = BarcodesGg::Client.new(ENV.fetch("BARCODES_TOKEN"))

item = client.barcode("030888324103")
if item.nil?
  # The API has no product for this barcode. Such an answer costs no call.
else
  puts "#{item["product"]["product_name"]} #{item["product"]["product_style_code"]} US #{item["barcode"]["product_size"]["us"]}"
  # Nike Dunk Low Retro White Black Panda DD1391-100 US 7
end
```

## Prices per size

```ruby
prices = client.prices("DD1391-100", sites: "stockx,alias", currency: "EUR")

(prices ? prices["sites"] : []).each do |site|
  site["sizes"].each do |size|
    ask = size["price"] || size["ask"]   # Alias uses the key "ask"
    puts "#{site["site"]} US #{size["us"]}: #{ask} #{site["currency"]}"
  end
end
```

`client.prices_by_barcode(code)` returns only the size that the barcode names. This is useful after a scan of a shoe box.

## eBay sold prices

The search works for every product on eBay, not only for sneakers. You need no eBay developer account.

```ruby
sold = client.sold(q: "lego 75192", site: "de", condition: "new", min_price: 400, days: 30)

puts "#{sold["summary"]["median"]} #{sold["summary"]["currency"]}, #{sold["summary"]["units_sold"]} units sold"
sold["results"].each { |sale| puts "#{sale["sold_at"]} #{sale["price"]} #{sale["title"]}" }
```

The parameters are in the [documentation of the sold search](https://barcodes.gg/guide/docs/api-instructions/sold-search/).

## Other endpoints

`get` calls each GET endpoint of the [OpenAPI file](https://barcodes.gg/openapi.json):

```ruby
history = client.get("/v2/prices/history/DD1391-100", days: 90)
```

## Errors

A method returns `nil` or an empty array when the API has no result. For every other problem it raises `BarcodesGg::Error`.
`status` is the HTTP status:

| Status | Meaning |
|---|---|
| 401, 403 | The token is wrong, or it does not have the ability for this endpoint |
| 422 | A parameter is not valid |
| 429 | Too many requests. Wait for `error.retry_after` seconds |
| 503 | The source did not answer. Try again later |
| 0 | No answer came, for example after a timeout |

## Test

```sh
ruby test.rb                        # offline
BARCODES_TOKEN=... ruby test.rb     # also calls the API (4 calls)
```

## Other languages

[Python](https://github.com/disable-0001/barcodes-gg-python), [Go](https://github.com/disable-0001/barcodes-gg-go), [Rust](https://github.com/disable-0001/barcodes-gg-rust), [PHP](https://github.com/disable-0001/barcodes-gg-php), [Dart and Flutter](https://github.com/disable-0001/barcodes-gg-dart), [TypeScript](https://github.com/Murked/barcodes-js-sdk), [MCP server for Claude, ChatGPT and Cursor](https://github.com/disable-0001/barcodes-gg-mcp).

MIT license. The marketplace names belong to their owners. Barcodes.gg is not connected to them.
