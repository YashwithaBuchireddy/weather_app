class WeatherService
  include HTTParty
  
  BASE_URL = 'https://api.openweathermap.org/data/2.5'
  CACHE_DURATION = 30.minutes
  
  def initialize(api_key = nil)
    @api_key = api_key || ENV['OPENWEATHER_API_KEY']
    raise ArgumentError, 'API key is required' if @api_key.blank?
  end
  
  def get_weather_for_address(address)
    return error_response('Address cannot be blank') if address.blank?
    
    coordinates = geocode_address(address)
    return error_response('Unable to geocode address') if coordinates.nil?
    
    zip_code = extract_zip_code(address, coordinates)
    cache_key = "weather_#{zip_code}"
    
    cached_data = Rails.cache.read(cache_key)
    if cached_data
      return cached_data.merge(cached: true)
    end
    
    weather_data = fetch_weather_data(coordinates)
    return error_response('Unable to fetch weather data') if weather_data.nil?
    
    cache_data = weather_data.merge(cached: false, zip_code: zip_code)
    Rails.cache.write(cache_key, cache_data, expires_in: CACHE_DURATION)
    
    cache_data
  rescue StandardError => e
    Rails.logger.error "WeatherService error: #{e.message}"
    error_response("Service temporarily unavailable: #{e.message}")
  end
  
  private
  
  def geocode_address(address)
    results = Geocoder.search(address)
    return nil if results.empty?
    
    result = results.first
    {
      lat: result.latitude,
      lng: result.longitude
    }
  rescue StandardError => e
    Rails.logger.error "Geocoding error: #{e.message}"
    nil
  end
  
  def extract_zip_code(address, coordinates)
    zip_match = address.match(/\b\d{5}(-\d{4})?\b/)
    return zip_match[0] if zip_match
    
    reverse_results = Geocoder.search([coordinates[:lat], coordinates[:lng]])
    return reverse_results.first&.postal_code || 'unknown'
  rescue StandardError => e
    Rails.logger.error "Zip extraction error: #{e.message}"
    'unknown'
  end
  
  def fetch_weather_data(coordinates)
    current_response = fetch_current_weather(coordinates)
    return nil unless current_response
    
    forecast_response = fetch_forecast(coordinates)
    format_weather_response(current_response, forecast_response)
  rescue StandardError => e
    Rails.logger.error "Weather API error: #{e.message}"
    nil
  end
  
  def fetch_current_weather(coordinates)
    url = "#{BASE_URL}/weather"
    response = self.class.get(url, {
      query: {
        lat: coordinates[:lat],
        lon: coordinates[:lng],
        appid: @api_key,
        units: 'imperial'
      },
      timeout: 10
    })
    
    return nil unless response.success?
    response.parsed_response
  end
  
  def fetch_forecast(coordinates)
    url = "#{BASE_URL}/forecast"
    response = self.class.get(url, {
      query: {
        lat: coordinates[:lat],
        lon: coordinates[:lng],
        appid: @api_key,
        units: 'imperial'
      },
      timeout: 10
    })
    
    return nil unless response.success?
    response.parsed_response
  end
  
  def format_weather_response(current_data, forecast_data = nil)
    {
      current: {
        temperature: current_data.dig('main', 'temp')&.round(1),
        feels_like: current_data.dig('main', 'feels_like')&.round(1),
        humidity: current_data.dig('main', 'humidity'),
        pressure: current_data.dig('main', 'pressure'),
        description: current_data.dig('weather', 0, 'description')&.titleize,
        icon: current_data.dig('weather', 0, 'icon'),
        wind_speed: current_data.dig('wind', 'speed'),
        wind_direction: current_data.dig('wind', 'deg')
      },
      location: {
        name: current_data['name'],
        country: current_data.dig('sys', 'country'),
        coordinates: {
          lat: current_data.dig('coord', 'lat'),
          lng: current_data.dig('coord', 'lon')
        }
      },
      forecast: format_forecast_data(forecast_data),
      timestamp: Time.current
    }
  end
  
  def format_forecast_data(forecast_data)
    return [] unless forecast_data&.dig('list')
    
    daily_forecasts = {}
    
    forecast_data['list'].each do |item|
      date = Date.parse(item['dt_txt']).to_s
      
      unless daily_forecasts[date]
        daily_forecasts[date] = {
          date: date,
          high: item.dig('main', 'temp'),
          low: item.dig('main', 'temp'),
          description: item.dig('weather', 0, 'description')&.titleize,
          icon: item.dig('weather', 0, 'icon')
        }
      else
        temp = item.dig('main', 'temp')
        daily_forecasts[date][:high] = [daily_forecasts[date][:high], temp].max
        daily_forecasts[date][:low] = [daily_forecasts[date][:low], temp].min
      end
    end
    
    daily_forecasts.values
      .reject { |forecast| Date.parse(forecast[:date]) <= Date.current }
      .first(5)
      .map { |forecast| forecast.merge(high: forecast[:high].round(1), low: forecast[:low].round(1)) }
  end
  
  def error_response(message)
    {
      error: true,
      message: message,
      cached: false,
      timestamp: Time.current
    }
  end
end
