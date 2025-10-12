require 'rails_helper'

RSpec.describe WeatherController do
  let(:weather_data) do
    {
      current: { temperature: 72.5, description: 'Clear sky' },
      location: { name: 'New York', country: 'US' },
      cached: false,
      timestamp: Time.current
    }
  end

  describe 'GET #index' do
    it 'renders the index template' do
      get :index
      expect(response).to render_template(:index)
    end

    it 'assigns nil weather_data initially' do
      get :index
      expect(assigns(:weather_data)).to be_nil
    end
  end

  describe 'POST #search' do
    let(:weather_service) { instance_double(WeatherService) }

    before do
      allow(WeatherService).to receive(:new).and_return(weather_service)
    end

    context 'with valid address' do
      before do
        allow(weather_service).to receive(:get_weather_for_address).and_return(weather_data)
      end

      it 'calls WeatherService with the address' do
        expect(weather_service).to receive(:get_weather_for_address).with('New York, NY')
        
        post :search, params: { address: 'New York, NY' }
      end

      it 'assigns weather data' do
        post :search, params: { address: 'New York, NY' }
        
        expect(assigns(:weather_data)).to eq(weather_data)
      end

      it 'renders the index template' do
        post :search, params: { address: 'New York, NY' }
        
        expect(response).to render_template(:index)
      end
    end

    context 'with blank address' do
      it 'sets error message' do
        post :search, params: { address: '' }
        
        expect(assigns(:error_message)).to eq('Please enter an address to search for weather information.')
      end

      it 'renders the index template' do
        post :search, params: { address: '' }
        
        expect(response).to render_template(:index)
      end
    end

    context 'when service returns error' do
      let(:error_data) { { error: true, message: 'Service error' } }

      before do
        allow(weather_service).to receive(:get_weather_for_address).and_return(error_data)
      end

      it 'sets error message' do
        post :search, params: { address: 'New York, NY' }
        
        expect(assigns(:error_message)).to eq('Service error')
      end
    end

    context 'when service raises exception' do
      before do
        allow(weather_service).to receive(:get_weather_for_address).and_raise(StandardError, 'API error')
      end

      it 'sets generic error message' do
        post :search, params: { address: 'New York, NY' }
        
        expect(assigns(:error_message)).to eq('Sorry, we encountered an error while fetching weather data. Please try again.')
      end
    end
  end

  describe 'GET #api' do
    let(:weather_service) { instance_double(WeatherService) }

    before do
      allow(WeatherService).to receive(:new).and_return(weather_service)
    end

    context 'with valid address' do
      before do
        allow(weather_service).to receive(:get_weather_for_address).and_return(weather_data)
      end

      it 'returns JSON response' do
        get :api, params: { address: 'New York, NY' }
        
        expect(response.content_type).to include('application/json')
        expect(JSON.parse(response.body)).to include('current', 'location')
      end

      it 'returns 200 status' do
        get :api, params: { address: 'New York, NY' }
        
        expect(response.status).to eq(200)
      end
    end

    context 'with blank address' do
      it 'returns 400 status' do
        get :api, params: { address: '' }
        
        expect(response.status).to eq(400)
      end

      it 'returns error JSON' do
        get :api, params: { address: '' }
        
        json_response = JSON.parse(response.body)
        expect(json_response['error']).to eq('Address parameter is required')
      end
    end

    context 'when service returns error' do
      let(:error_data) { { error: true, message: 'Service error' } }

      before do
        allow(weather_service).to receive(:get_weather_for_address).and_return(error_data)
      end

      it 'returns 422 status' do
        get :api, params: { address: 'New York, NY' }
        
        expect(response.status).to eq(422)
      end
    end
  end
end
