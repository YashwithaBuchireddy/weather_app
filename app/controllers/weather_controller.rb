class WeatherController < ApplicationController
  
  def index
    @weather_data = nil
    @error_message = nil
  end
  
  def search
    address = params[:address]&.strip
    
    if address.blank?
      @error_message = 'Please enter an address to search for weather information.'
      render :index
      return
    end
    
    begin
      weather_service = WeatherService.new
      @weather_data = weather_service.get_weather_for_address(address)
      
      if @weather_data[:error]
        @error_message = @weather_data[:message]
        render :index
        return
      end
      
      render :index
      
    rescue StandardError => e
      Rails.logger.error "WeatherController error: #{e.message}"
      @error_message = 'Sorry, we encountered an error while fetching weather data. Please try again.'
      render :index
    end
  end
  
  def api
    address = params[:address]&.strip
    
    if address.blank?
      render json: { error: 'Address parameter is required' }, status: :bad_request
      return
    end
    
    begin
      weather_service = WeatherService.new
      weather_data = weather_service.get_weather_for_address(address)
      
      if weather_data[:error]
        render json: weather_data, status: :unprocessable_entity
      else
        render json: weather_data, status: :ok
      end
      
    rescue StandardError => e
      Rails.logger.error "Weather API error: #{e.message}"
      render json: { 
        error: true, 
        message: 'Service temporarily unavailable' 
      }, status: :internal_server_error
    end
  end
end
