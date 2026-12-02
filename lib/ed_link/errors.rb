# frozen_string_literal: true

module EdLink
  # There can be multiple errors in the response, so we only add
  # the first error message to the Exception. You can get at all
  # the error messages by looking at the .errors method of the
  # exception:
  #
  # begin
  #   filter = {district_id: [{operator: 'equals', value: '...'}]}
  #   EdLink::School.all(filter: filter)
  # rescue EdLink::BadRequestError => error
  #   puts error.errors
  #   puts error.headers
  #  end
  #
  # Errors are grouped so you can rescue a whole class of failures:
  #
  #   EdLinkError
  #   ├── ClientError              any other 4xx
  #   │   ├── BadRequestError          400
  #   │   ├── UnauthorizedError        401
  #   │   ├── PermissionError          403
  #   │   ├── NotFoundError            404
  #   │   └── RateLimitReachedError    429
  #   └── ServerError              any other 5xx
  #       ├── InternalServerError      500
  #       ├── BadGatewayError          502
  #       ├── ServiceUnavailableError  503
  #       └── GatewayTimeoutError      504
  #
  class EdLinkError < StandardError
    attr_reader :errors, :headers

    def initialize(errors, headers)
      @errors = errors
      @headers = headers
      super(build_message)
    end

    private

    def build_message
      case @errors
      when Array
        return '(0 errors)' if @errors.empty?

        "#{message_for(@errors.first)} (1/#{@errors.length} errors)"
      else
        "#{message_for(@errors)} (1/1 errors)"
      end
    end

    def message_for(error)
      error.is_a?(Hash) ? (error[:message] || error[:code] || error) : error
    end
  end

  # 4xx: the request needs to change before it can succeed.
  class ClientError < EdLinkError; end

  class BadRequestError < ClientError; end

  class UnauthorizedError < ClientError; end

  class PermissionError < ClientError; end

  class NotFoundError < ClientError; end

  class RateLimitReachedError < ClientError; end

  # 5xx: a problem at Edlink or upstream of it. Usually worth retrying.
  class ServerError < EdLinkError; end

  class InternalServerError < ServerError; end

  class BadGatewayError < ServerError; end

  class ServiceUnavailableError < ServerError; end

  class GatewayTimeoutError < ServerError; end

  # Raised before any request is made, when the gem is missing configuration.
  class ConfigurationError < StandardError; end

  HTTP_STATUS_ERRORS = {
    400 => BadRequestError,
    401 => UnauthorizedError,
    403 => PermissionError,
    404 => NotFoundError,
    429 => RateLimitReachedError,
    500 => InternalServerError,
    502 => BadGatewayError,
    503 => ServiceUnavailableError,
    504 => GatewayTimeoutError
  }.freeze

  # Returns the exception class for an HTTP status code.
  def self.error_class_for(status)
    HTTP_STATUS_ERRORS.fetch(status) do
      case status
      when 400..499 then ClientError
      when 500..599 then ServerError
      else EdLinkError
      end
    end
  end
end
