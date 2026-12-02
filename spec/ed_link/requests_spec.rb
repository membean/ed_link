# frozen_string_literal: true

# These specs make real HTTP requests through WebMock (no stubbing of
# EdLink::Base.request), so they check the URL, query string and headers
# that actually go out.
RSpec.describe 'EdLink requests' do
  let(:base_url) { 'https://ed.link/api/v2/graph' }
  let(:global_token) { 'GLOBAL-TOKEN' }
  let(:ok) { { status: 200, body: { '$data': [] }.to_json } }

  before { EdLink.configuration.access_token = global_token }

  after do
    EdLink.reset
    EdLink::Current.reset
  end

  def last_request_uri
    WebMock::RequestRegistry.instance.requested_signatures.hash.keys.last.uri
  end

  describe 'resource IDs in the path' do
    before { stub_request(:get, /ed\.link/).to_return(ok) }

    it 'requests the resource by ID' do
      uuid = 'e8b207c7-7b80-477c-ae7b-6020de91d46f'
      EdLink::School.find(id: uuid)
      expect(last_request_uri.path).to eq("/api/v2/graph/schools/#{uuid}")
    end

    it 'keeps a "?" in the ID from adding query params' do
      EdLink::School.find(id: 'abc?$first=1')
      expect(last_request_uri.query).to be_nil
      expect(last_request_uri.path.split('/').length).to eq(6) # "", api, v2, graph, schools, <id>
    end

    it 'keeps "/" and ".." in the ID from reaching another endpoint' do
      EdLink::School.find(id: 'abc/../../people')
      expect(last_request_uri.path).to start_with('/api/v2/graph/schools/')
      expect(last_request_uri.path.split('/').length).to eq(6)
    end

    it 'escapes both IDs in a nested path' do
      EdLink::Class.meeting(class_id: 'a/b', meeting_id: 'c?d')
      expect(last_request_uri.query).to be_nil
      expect(last_request_uri.path.split('/').length).to eq(8) # .../classes/<id>/meetings/<id>
    end

    [nil, '', '   '].each do |blank|
      it "raises an ArgumentError for #{blank.inspect} instead of requesting the list endpoint" do
        expect { EdLink::School.find(id: blank) }
          .to raise_error(ArgumentError, 'Expected an ID, got a blank value.')
        expect(WebMock).not_to have_requested(:get, "#{base_url}/schools")
      end
    end
  end

  describe 'EdLink::Base.segment' do
    it 'percent-encodes reserved characters' do
      expect(EdLink::Base.send(:segment, 'a/b?c#d e')).to eq('a%2Fb%3Fc%23d%20e')
    end

    it 'leaves UUIDs and integers unchanged' do
      uuid = 'e8b207c7-7b80-477c-ae7b-6020de91d46f'
      integer = 123456
      expect(EdLink::Base.send(:segment, uuid)).to eq(uuid)
      expect(EdLink::Base.send(:segment, integer)).to eq("#{integer}")
    end
  end

  describe 'access token' do
    before do
      stub_request(:get, "#{base_url}/schools").to_return do |request|
        { status: 200, body: { '$data': request.headers['Authorization'] }.to_json }
      end
    end

    it 'uses the configured token when EdLink::Current is not set' do
      expect(EdLink::School.all[:$data]).to eq("Bearer #{global_token}")
    end

    it 'prefers EdLink::Current over the configured token' do
      EdLink::Current.access_token = 'CURRENT-TOKEN'
      expect(EdLink::School.all[:$data]).to eq('Bearer CURRENT-TOKEN')
    end

    it 'falls back to the configured token after EdLink::Current is reset' do
      EdLink::Current.access_token = 'CURRENT-TOKEN'
      EdLink::Current.reset
      expect(EdLink::School.all[:$data]).to eq("Bearer #{global_token}")
    end

    it 'uses EdLink::Current when no token is configured' do
      EdLink.reset
      EdLink::Current.access_token = 'CURRENT-TOKEN'
      expect(EdLink::School.all[:$data]).to eq('Bearer CURRENT-TOKEN')
    end
  end

  describe 'error responses' do
    it 'reads a singular $error string' do
      stub_request(:get, "#{base_url}/schools")
        .to_return(status: 401, body: { '$error': 'Invalid token.' }.to_json)

      expect { EdLink::School.all }.to raise_error(EdLink::UnauthorizedError, 'Invalid token. (1/1 errors)')
    end

    it 'reads a singular $error object' do
      stub_request(:get, "#{base_url}/schools")
        .to_return(status: 401, body: { '$error': { code: 'INVALID_TOKEN', message: 'Invalid token.' } }.to_json)

      expect { EdLink::School.all }.to raise_error(EdLink::UnauthorizedError) { |error|
        expect(error.message).to eq('Invalid token. (1/1 errors)')
        expect(error.errors).to eq({ code: 'INVALID_TOKEN', message: 'Invalid token.' })
      }
    end

    it 'exposes all errors when the API returns several' do
      errors = [{ code: 'A', message: 'First' }, { code: 'B', message: 'Second' }]
      stub_request(:get, "#{base_url}/schools").to_return(status: 400, body: { '$errors': errors }.to_json)

      expect { EdLink::School.all }.to raise_error(EdLink::BadRequestError, 'First (1/2 errors)') { |error|
        expect(error.errors).to eq(errors)
      }
    end

    it 'exposes the response headers, e.g. Retry-After on a 429' do
      stub_request(:get, "#{base_url}/schools").to_return(
        status: 429,
        body: { '$errors': [{ code: 'TOO_MANY_REQUESTS', message: 'Slow down.' }] }.to_json,
        headers: { 'Retry-After' => '30' }
      )

      expect { EdLink::School.all }.to raise_error(EdLink::RateLimitReachedError) { |error|
        expect(error.headers['retry-after']).to eq('30')
      }
    end
  end

  describe 'query params' do
    before { stub_request(:get, /ed\.link/).to_return(ok) }

    it 'sends after, before and cursor as $after, $before and $cursor' do
      EdLink::School.all(params: { after: 'a1', before: 'b2', cursor: 'c3' })
      expect(WebMock).to have_requested(:get, "#{base_url}/schools")
        .with(query: { '$after' => 'a1', '$before' => 'b2', '$cursor' => 'c3' })
    end

    %i[after before cursor].each do |param|
      it "raises an ArgumentError when #{param} is not a String" do
        expect { EdLink::School.all(params: { param => 123 }) }
          .to raise_error(ArgumentError, "Expected \"#{param}\" param to be a String, got Integer.")
      end
    end

    it 'ignores params it does not recognise' do
      EdLink::School.all(params: { first: 5, mock: true, limit: 10 })
      expect(WebMock).to have_requested(:get, "#{base_url}/schools").with(query: { '$first' => '5' })
    end

    it 'sends no query string when only unrecognised params are given' do
      EdLink::School.all(params: { mock: true })
      expect(last_request_uri.query).to be_nil
    end
  end

  describe 'next with an encoded cursor' do
    before { stub_request(:get, /ed\.link/).to_return(ok) }

    it 'sends the cursor value unchanged' do
      EdLink::School.next(url: "#{base_url}/schools?$cursor=abc%2Bdef%2F%3D%3D")
      expect(WebMock).to have_requested(:get, "#{base_url}/schools")
        .with(query: { '$cursor' => 'abc+def/==' })
    end
  end
end
