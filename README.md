# Weather App

A simple Rails app that fetches weather data for any address using OpenWeatherMap API.

## Setup

1. Get a free API key from [OpenWeatherMap](https://openweathermap.org/api)
2. Set your API key: `export OPENWEATHER_API_KEY=your_key_here`
3. Run `bundle install`
4. Run `rails server`
5. Visit `http://localhost:3000`

## Features

- Enter any address to get current weather
- 5-day forecast (bonus feature)
- 30-minute caching by zip code
- Cache indicator shows if data is fresh or cached
- JSON API endpoint at `/weather/api`

## API Usage

```
GET /weather/api?address=New York, NY
```

## Testing

```bash
bundle exec rspec
```

## Architecture

- **WeatherService**: Handles API calls and caching
- **WeatherController**: Web interface and JSON API
- **Caching**: 30-minute cache by zip code using Rails.cache
- **Geocoding**: Uses Geocoder gem to convert addresses to coordinates
