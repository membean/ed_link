# frozen_string_literal: true

module EdLink
  class Base
    include HTTParty
    base_uri 'https://ed.link/api/v2/graph'
    headers({
      'Accept': 'application/json',
      'Content-Type': 'application/json',
      'User-Agent': "EdLink-Ruby/#{EdLink::VERSION}"
    })

    class << self
      def handle_errors(response:)
        error_class = EdLink.error_class_for(response.code.to_i)
        json = parse_body(response: response)
        # Some error responses, such as 401 Unauthorized, have an $error
        # key (singular) instead of an $errors key (plural). Responses that
        # are not JSON (e.g. an HTML 502 page from a proxy) have neither, so
        # fall back to the HTTP status code.
        errors = json[:$errors] || json[:$error] || "HTTP #{response.code}"
        headers = response.headers
        raise error_class.new(errors, headers)
      end

      def next(url:, method: :get, params: {})
        raise_argument_error(label: 'method', param: method, type: Symbol) if method.class != Symbol
        raise_argument_error(label: 'url', param: url, type: String) if url && url.class != String

        # Validate the url and form the request
        unless url.start_with?(EdLink::Base.base_uri)
          raise ArgumentError.new("Expected \"url\" to start with #{EdLink::Base.base_uri}.")
        end
        uri = URI(url.delete_prefix(EdLink::Base.base_uri))
        query = uri.query.nil? ? {} : URI.decode_www_form(uri.query).to_h
        cursor = query['$cursor']
        if cursor.nil? || cursor.empty?
          raise ArgumentError.new('Expected "url" to have a "$cursor" query param.')
        end

        # Pass the raw params through; #request compiles them exactly once.
        request(method: method, path: uri.path, params: params.merge(cursor: cursor))
      end

      def request(method:, path:, params: {})
        token = EdLink::Current.access_token || EdLink.configuration.access_token
        options = parse_params(params: params)
        # Send the token with this request only. Setting it via the class-level
        # `headers` method would mutate HTTParty's shared default headers, so
        # concurrent threads could send each other's tokens.
        options = options.merge(headers: { 'Authorization' => "Bearer #{token}" })
        response = self.send(method.to_s, path, options)
        return parse_body(response: response) if (200..299).cover?(response.code.to_i)

        handle_errors(response: response)
      end

      private

      # Escapes an ID for use as a single URL path segment, so characters
      # like "/", "?" or "#" can't change which endpoint is requested. A
      # blank ID would turn e.g. /schools/:id into /schools (the list
      # endpoint), so it raises instead.
      def segment(id)
        value = id.to_s
        raise ArgumentError.new('Expected an ID, got a blank value.') if value.strip.empty?

        ERB::Util.url_encode(value)
      end

      def parse_body(response:)
        body = response.body
        return {} if body.nil? || body.strip.empty?

        parsed = JSON.parse(body)
        parsed.is_a?(Hash) ? parsed.deep_symbolize_keys : parsed
      rescue JSON::ParserError
        {}
      end

      def parse_params(params:)
        return params if params == {}

        # Gets the value or assigns nil
        after = params[:after]
        before = params[:before]
        cursor = params[:cursor]
        expand = params[:expand]
        fields = params[:fields]
        filter = params[:filter]
        first = params[:first]

        # Ensure params are in the correct format.
        raise_argument_error(label: 'after', param: after, type: String) if after && after.class != String
        raise_argument_error(label: 'before', param: before, type: String) if before && before.class != String
        raise_argument_error(label: 'cursor', param: cursor, type: String) if cursor && cursor.class != String
        raise_argument_error(label: 'expand', param: expand, type: String) if expand && expand.class != String
        raise_argument_error(label: 'fields', param: fields, type: String) if fields && fields.class != String
        raise_argument_error(label: 'filter', param: filter, type: Hash)if filter && filter.class != Hash
        raise_argument_error(label: 'first', param: first, type: Integer)if first && first.class != Integer
          
        compiled = {}
        # Add the after param if present.
        compiled.merge!({ '$after' => params[:after] }) if after.present?
         # Add the before param if present.
         compiled.merge!({ '$before' => params[:before] }) if before.present?
        # Add the cursor param if present.
        compiled.merge!({ '$cursor' => params[:cursor] }) if cursor.present?
        # Add the expand param if present.
        compiled.merge!({ '$expand' => params[:expand].gsub(/[[:space:]]/, '') }) if expand.present?
        # Add the field params if present.
        compiled.merge!({ '$fields' => params[:fields].gsub(/[[:space:]]/, '') }) if fields.present?
        # Add the filter params if present.
        compiled.merge!({ '$filter' => params[:filter].to_json }) if filter.present?
        # Add the first params if present.
        compiled.merge!({ '$first' => params[:first].to_i }) if first.present?
        # Return the query hash for HTTParty.
        { query: compiled }
      end

      def raise_argument_error(label:, param:, type:)
        raise ArgumentError.new("Expected \"#{label}\" param to be a #{type}, got #{param.class}.")
      end
    end
  end
end
