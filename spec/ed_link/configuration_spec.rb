# frozen_string_literal: true

RSpec.describe EdLink::Configuration do
  after { EdLink.reset }

  describe 'EdLink.configure' do
    it 'sets the access token' do
      EdLink.configure { |config| config.access_token = 'TOKEN' }
      expect(EdLink.configuration.access_token).to eq('TOKEN')
    end

    it 'yields the same configuration object each time' do
      expect { |block| EdLink.configure(&block) }.to yield_with_args(EdLink.configuration)
    end
  end

  describe 'EdLink.reset' do
    it 'replaces the configuration with a fresh one' do
      EdLink.configure { |config| config.access_token = 'TOKEN' }
      old = EdLink.configuration

      EdLink.reset

      expect(EdLink.configuration).not_to equal(old)
      expect { EdLink.configuration.access_token }.to raise_error(EdLink::ConfigurationError)
    end
  end

  describe '#access_token' do
    it 'raises a ConfigurationError when no token is set' do
      expect { described_class.new.access_token }
        .to raise_error(EdLink::ConfigurationError, 'EdLink API secret is missing!')
    end
  end
end
