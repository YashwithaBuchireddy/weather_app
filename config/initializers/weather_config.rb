# Weather app config
Rails.application.config.openweather_api_key = ENV['OPENWEATHER_API_KEY']
Rails.application.config.weather_cache_duration = 30.minutes
