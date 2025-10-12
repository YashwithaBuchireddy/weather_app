require 'rails_helper'

RSpec.describe 'Weather API' do
  describe 'GET /weather' do
    it 'returns the weather search page' do
      get '/weather'
      
      expect(response).to have_http_status(:success)
      expect(response.body).to include('Weather Forecast')
    end
  end

  describe 'POST /weather/search' do
    let(:weather_service) { instance_double(WeatherService) }
    let(:weather_data) do
      {
        current: { temperature: 72.5, description: 'Clear sky' },
        location: { name: 'New York', country: 'US' },
        cached: false
      }
    end

    before do
      allow(WeatherService).to receive(:new).and_return(weather_service)
      allow(weather_service).to receive(:get_weather_for_address).and_return(weather_data)
    end

    it 'processes weather search request' do
      post '/weather/search', params: { address: 'New York, NY' }
      
      expect(response).to have_http_status(:success)
      expect(response.body).to include('New York')
    end
  end

  describe 'GET /weather/api' do
    let(:weather_service) { instance_double(WeatherService) }
    let(:weather_data) do
      {
        current: { temperature: 72.5, description: 'Clear sky' },
        location: { name: 'New York', country: 'US' },
        cached: false
      }
    end

    before do
      allow(WeatherService).to receive(:new).and_return(weather_service)
      allow(weather_service).to receive(:get_weather_for_address).and_return(weather_data)
    end

    it 'returns JSON weather data' do
      get '/weather/api', params: { address: 'New York, NY' }
      
      expect(response).to have_http_status(:success)
      expect(response.content_type).to include('application/json')
      
      json_response = JSON.parse(response.body)
      expect(json_response['current']['temperature']).to eq(72.5)
      expect(json_response['location']['name']).to eq('New York')
    end

    it 'returns error for missing address' do
      get '/weather/api'
      
      expect(response).to have_http_status(:bad_request)
      
      json_response = JSON.parse(response.body)
      expect(json_response['error']).to eq('Address parameter is required')
    end
  end
end
