# frozen_string_literal: true

require_relative "lib/barcodes_gg"

Gem::Specification.new do |s|
  s.name = "barcodes-gg"
  s.version = BarcodesGg::VERSION
  s.authors = ["Barcodes.gg"]
  s.email = ["mail@barcodes.gg"]
  s.summary = "Barcode lookup, sneaker resale prices and eBay sold prices"
  s.description = "Client for the Barcodes.gg API. It finds the sneaker or streetwear item, the style code and the " \
                  "size for a UPC, EAN or GTIN, the resale prices per size on StockX, Alias (GOAT) and other " \
                  "marketplaces, and the sold prices of any product on 16 eBay sites. The check digit and GTIN " \
                  "functions work offline and need no account."
  s.homepage = "https://barcodes.gg/barcode-lookup-api"
  s.license = "MIT"
  s.required_ruby_version = ">= 2.7"
  s.files = ["lib/barcodes_gg.rb", "lib/barcodes-gg.rb", "README.md", "LICENSE"]
  s.metadata = {
    "source_code_uri" => "https://github.com/disable-0001/barcodes-gg-ruby",
    "documentation_uri" => "https://barcodes.gg/guide/docs/introduction/",
    "bug_tracker_uri" => "https://github.com/disable-0001/barcodes-gg-ruby/issues",
    "rubygems_mfa_required" => "true"
  }
end
