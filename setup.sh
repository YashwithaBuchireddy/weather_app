#!/bin/bash

echo "Setting up Weather App..."

# Check if API key is set
if [ -z "$OPENWEATHER_API_KEY" ]; then
    echo "Please set your OpenWeatherMap API key:"
    echo "export OPENWEATHER_API_KEY=your_key_here"
    echo ""
    echo "Get a free API key at: https://openweathermap.org/api"
    exit 1
fi

# Install gems
echo "Installing gems..."
bundle install

# Run tests
echo "Running tests..."
bundle exec rspec

echo "Setup complete! Run 'rails server' to start the app."
