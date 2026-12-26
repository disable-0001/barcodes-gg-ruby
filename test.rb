# frozen_string_literal: true

# ruby test.rb                        offline checks
# BARCODES_TOKEN=... ruby test.rb     also requests to the API (4 calls)
require_relative "lib/barcodes_gg"

G = BarcodesGg::Gtin

def check(what, ok)
  abort "FAILED: #{what}" unless ok
end

check "check_digit", G.check_digit("400638133393") == 1 && G.check_digit("12x").nil? && G.check_digit("").nil?
check "valid?", G.valid?("194182854817") && !G.valid?("194182854818") && !G.valid?("194182854817\n") && !G.valid?("12345")
check "to_gtin14", G.to_gtin14("194182854817") == "00194182854817" && G.to_gtin14("0194182854817") == "00194182854817" && G.to_gtin14("1").nil?

if (token = ENV["BARCODES_TOKEN"])
  client = BarcodesGg::Client.new(token)
  item = client.barcode("030888324103")
  check "barcode", item["product"]["product_style_code"] == "DD1391-100" && item["barcode"]["product_size"]["us"] == "7"
  check "unknown barcode", client.barcode("000000000000").nil?
  check "style_code", client.style_code("DD1391-100").any?
  check "prices_by_barcode", client.prices_by_barcode("030888324103", fresh: "cache")["sites"].any?
  check "sold", client.sold(q: "lego 75192", condition: "new", count: 10)["summary"]["median"].positive?
  begin
    BarcodesGg::Client.new("wrong").barcode("030888324103")
    check "a wrong token must raise", false
  rescue BarcodesGg::Error => e
    check "status 401", e.status == 401
  end
  puts "api ok"
end
puts "ok"
