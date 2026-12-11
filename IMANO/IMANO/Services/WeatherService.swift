//
//  WeatherService.swift
//  IMANO
//
//  Created by 川岸遥奈 on 2026/11/06.
//

import Foundation
import WeatherKit
import CoreLocation
import MapKit

final class WeatherService {

    // MARK: - Properties
    private let service = WeatherKit.WeatherService.shared

    // MARK: - Fetch Weather
    func fetchWeather(for location: CLLocation) async throws -> WeatherInfo {
        async let city = cityName(for: location)
        let weather = try await service.weather(for: location)
        let current = weather.currentWeather
        let today = weather.dailyForecast.forecast.first
        let hourly = weather.hourlyForecast.forecast.first {
            $0.date >= Date()
        }

        return WeatherInfo(
            temperature: current.temperature.converted(to: .celsius).value,
            condition: current.condition.description,
            symbolName: current.symbolName,
            highTemperature: today?.highTemperature.value,
            lowTemperature: today?.lowTemperature.value,
            precipitationChance: hourly?.precipitationChance,
            updatedAt: current.metadata.date,
            city: await city
        )
    }

    private func cityName(for location: CLLocation) async -> String? {
        guard let request = MKReverseGeocodingRequest(location: location) else { return nil }
        request.preferredLocale = Locale(identifier: "ja_JP")
        guard let place = try? await request.mapItems.first else { return nil }
        return place.addressRepresentations?.cityWithContext(.short)
    }
}
