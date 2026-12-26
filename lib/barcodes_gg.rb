# frozen_string_literal: true

require "json"
require "net/http"
require "uri"

# Client for the Barcodes.gg API, and offline functions for UPC, EAN and GTIN codes.
module BarcodesGg
  VERSION = "0.1.0"

  # The API answered with an error, or no answer came (status 0).
  class Error < StandardError
    # @return [Integer] HTTP status, or 0 when no answer came
    attr_reader :status
    # @return [Integer, nil] seconds to wait after a 429 or 503
    attr_reader :retry_after

    def initialize(message, status, retry_after = nil)
      super(message)
      @status = status
      @retry_after = retry_after
    end
  end

  # Offline functions. They need no account and send no request.
  module Gtin
    module_function

    # @param digits [String] a code without its last digit
    # @return [Integer, nil] the check digit, or nil when the text is not a row of digits
    def check_digit(digits)
      return unless digits.match?(/\A[0-9]+\z/)

      sum = digits.reverse.each_char.with_index.sum { |digit, i| digit.to_i * (i.even? ? 3 : 1) }
      -sum % 10
    end

    # True for 8, 12, 13 or 14 digits with a correct check digit. It does not prove that a product exists.
    def valid?(code)
      code.match?(/\A(?:[0-9]{8}|[0-9]{12,14})\z/) && check_digit(code[0..-2]) == code[-1].to_i
    end

    # A valid code with zeros in front until it has 14 digits, or nil. A UPC with 12 digits and the
    # same code as an EAN with 13 digits give one result, so it is a good database key.
    def to_gtin14(code)
      code.rjust(14, "0") if valid?(code)
    end
  end

  # Each method returns the decoded JSON as a hash or an array, with string keys.
  class Client
    # @param token [String] API token from https://barcodes.gg
    def initialize(token, base_url: "https://barcodes.gg/api", timeout: 60)
      @token = token
      @base_url = base_url
      @timeout = timeout
    end

    # The product and the size of a UPC, EAN or GTIN: the keys "product" and "barcode".
    # Nil when the API has no product for it. Such an answer costs no call.
    def barcode(code)
      get("/v2/barcode/lookup/#{escape(code)}", fields: "*")
    end

    # The products of a style code (SKU) such as DD1391-100.
    def style_code(style_code)
      get("/v2/product/lookup/sku/#{escape(style_code)}")&.fetch("results", nil) || []
    end

    # Resale prices of all sizes of a style code, or nil when there are none.
    # @example client.prices("DD1391-100", sites: "stockx,alias", currency: "EUR")
    def prices(style_code, **query)
      get("/v2/prices/#{escape(style_code)}", **query)&.fetch("results", nil)
    end

    # Resale prices of the one size that a barcode names, or nil when there are none.
    def prices_by_barcode(code, **query)
      get("/v2/prices/barcode/#{escape(code)}", **query)&.fetch("results", nil)
    end

    # Sold listings of eBay: the keys "summary" and "results". Send q, barcode or style_code.
    # @example client.sold(q: "lego 75192", site: "de", condition: "new", days: 30)
    def sold(**query)
      get("/v2/prices/sold", **query)
    end

    # Any GET endpoint of https://barcodes.gg/openapi.json. Nil when the API has no result.
    # @raise [Error]
    def get(path, **query)
      uri = URI(@base_url + path)
      uri.query = URI.encode_www_form(query) unless query.empty?
      request = Net::HTTP::Get.new(uri, "Authorization" => "Bearer #{@token}", "Accept" => "application/json",
                                        "User-Agent" => "barcodes-gg-ruby/#{VERSION}")
      parse(send_request(uri, request))
    end

    private

    def escape(text)
      URI.encode_www_form_component(text).gsub("+", "%20")
    end

    def send_request(uri, request)
      Net::HTTP.start(uri.host, uri.port, use_ssl: uri.scheme == "https", open_timeout: @timeout,
                                          read_timeout: @timeout) { |http| http.request(request) }
    rescue SystemCallError, SocketError, Timeout::Error, IOError, OpenSSL::SSL::SSLError => e
      raise Error.new(e.message, 0)
    end

    def parse(response)
      data = begin
        JSON.parse(response.body.to_s)
      rescue JSON::ParserError
        nil
      end
      status = response.code.to_i
      unless status == 200 && data.is_a?(Hash)
        message = data["message"] if data.is_a?(Hash)
        raise Error.new(message || "HTTP #{status}", status, response["retry-after"]&.to_i)
      end

      data unless data["error"]
    end
  end
end
