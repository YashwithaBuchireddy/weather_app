require 'rails_helper'

RSpec.describe WeatherService do
  let(:api_key) { 'test_api_key' }
  let(:service) { WeatherService.new(api_key) }
  let(:address) { 'New York, NY' }
  let(:coordinates) { { lat: 40.7128, lng: -74.0060 } }

  before do
    allow(Geocoder).to receive(:search).with(address).and_return([
      double('result', latitude: coordinates[:lat], longitude: coordinates[:lng])
    ])
    allow(Geocoder).to receive(:search).with([coordinates[:lat], coordinates[:lng]]).and_return([
      double('result', postal_code: '10001')
    ])
  end

  describe '#initialize' do
    it 'sets the API key' do
      expect(service.instance_variable_get(:@api_key)).to eq(api_key)
    end

    it 'raises error when API key is blank' do
      expect { WeatherService.new('') }.to raise_error(ArgumentError, 'API key is required')
    end
  end

  describe '#get_weather_for_address' do
    let(:weather_response) do
      {
        'main' => { 'temp' => 72.5, 'feels_like' => 75.0, 'humidity' => 65, 'pressure' => 1013 },
        'weather' => [{ 'description' => 'clear sky', 'icon' => '01d' }],
        'wind' => { 'speed' => 5.2, 'deg' => 180 },
        'name' => 'New York',
        'sys' => { 'country' => 'US' },
        'coord' => { 'lat' => coordinates[:lat], 'lon' => coordinates[:lng] }
      }
    end

    before do
      # Mock HTTParty response
      allow(service.class).to receive(:get).and_return(
        double('response', success?: true, parsed_response: weather_response)
      )
    end

    context 'with valid address' do
      it 'returns weather data' do
        result = service.get_weather_for_address(address)
        
        expect(result[:error]).to be_falsy
        expect(result[:current][:temperature]).to eq(72.5)
        expect(result[:location][:name]).to eq('New York')
        expect(result[:cached]).to be_falsy
      end

      it 'caches the result' do
        expect(Rails.cache).to receive(:write).with(
          /weather_\d+/, 
          hash_including(cached: false), 
          expires_in: 30.minutes
        )
        
        service.get_weather_for_address(address)
      end
    end

    context 'with cached data' do
      let(:cached_data) do
        {
          current: { temperature: 70.0 },
          location: { name: 'New York' },
          cached: false
        }
      end

      before do
        Rails.cache.write('weather_10001', cached_data)
        allow(service).to receive(:extract_zip_code).and_return('10001')
      end

      it 'returns cached data' do
        result = service.get_weather_for_address(address)
        
        expect(result[:cached]).to be_truthy
        expect(result[:current][:temperature]).to eq(70.0)
      end
    end

    context 'with blank address' do
      it 'returns error response' do
        result = service.get_weather_for_address('')
        
        expect(result[:error]).to be_truthy
        expect(result[:message]).to eq('Address cannot be blank')
      end
    end

    context 'when geocoding fails' do
      before do
        allow(Geocoder).to receive(:search).and_return([])
      end

      it 'returns error response' do
        result = service.get_weather_for_address(address)
        
        expect(result[:error]).to be_truthy
        expect(result[:message]).to eq('Unable to geocode address')
      end
    end
  end

  describe '#geocode_address' do
    it 'returns coordinates for valid address' do
      result = service.send(:geocode_address, address)
      
      expect(result[:lat]).to eq(coordinates[:lat])
      expect(result[:lng]).to eq(coordinates[:lng])
    end

    it 'returns nil for invalid address' do
      allow(Geocoder).to receive(:search).and_return([])
      
      result = service.send(:geocode_address, 'invalid address')
      
      expect(result).to be_nil
    end
  end

  describe '#extract_zip_code' do
    it 'extracts zip code from address' do
      address_with_zip = '123 Main St, New York, NY 10001'
      result = service.send(:extract_zip_code, address_with_zip, coordinates)
      
      expect(result).to eq('10001')
    end

    it 'returns unknown when no zip found' do
      result = service.send(:extract_zip_code, 'New York', coordinates)
      
      expect(result).to eq('unknown')
    end
  end
end
