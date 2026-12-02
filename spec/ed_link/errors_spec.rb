# frozen_string_literal: true

RSpec.describe EdLink::EdLinkError do
  let(:headers) { { 'content-type' => ['application/json'] } }

  describe 'class hierarchy' do
    %w[BadRequestError UnauthorizedError PermissionError NotFoundError RateLimitReachedError].each do |name|
      it "makes EdLink::#{name} a ClientError" do
        expect(EdLink.const_get(name)).to be < EdLink::ClientError
      end
    end

    %w[InternalServerError BadGatewayError ServiceUnavailableError GatewayTimeoutError].each do |name|
      it "makes EdLink::#{name} a ServerError" do
        expect(EdLink.const_get(name)).to be < EdLink::ServerError
      end
    end

    it 'makes ClientError and ServerError EdLinkErrors' do
      expect(EdLink::ClientError).to be < EdLink::EdLinkError
      expect(EdLink::ServerError).to be < EdLink::EdLinkError
    end

    it 'keeps ConfigurationError separate from API errors' do
      expect(EdLink::ConfigurationError).not_to be <= EdLink::EdLinkError
    end
  end

  describe '.error_class_for' do
    it 'falls back to EdLinkError for statuses outside 4xx and 5xx' do
      expect(EdLink.error_class_for(302)).to eq(EdLink::EdLinkError)
    end
  end

  describe '#message' do
    it 'uses the first error message and the error count' do
      errors = [{ code: 'A', message: 'First' }, { code: 'B', message: 'Second' }]
      expect(described_class.new(errors, headers).message).to eq('First (1/2 errors)')
    end

    it 'handles an empty errors array' do
      expect(described_class.new([], headers).message).to eq('(0 errors)')
    end

    it 'uses the message from a single error hash' do
      error = { code: 'INVALID_TOKEN', message: 'Bad token' }
      expect(described_class.new(error, headers).message).to eq('Bad token (1/1 errors)')
    end

    it 'uses a plain string error as-is' do
      expect(described_class.new('HTTP 502', headers).message).to eq('HTTP 502 (1/1 errors)')
    end
  end
end
