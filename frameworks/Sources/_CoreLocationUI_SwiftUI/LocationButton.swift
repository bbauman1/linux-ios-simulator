@_exported import CoreLocationUI
@_exported import SwiftUI

public struct LocationButton: View {
  public struct Title: Hashable, Sendable { let label: CLLocationButtonLabel
    public static let currentLocation = Self(label: .currentLocation), sendCurrentLocation = Self(label: .sendCurrentLocation), sendMyCurrentLocation = Self(label: .sendMyCurrentLocation), shareCurrentLocation = Self(label: .shareCurrentLocation), shareMyCurrentLocation = Self(label: .shareMyCurrentLocation) }
  private let title: Title?, action: () -> Void
  public init(_ title: Title? = nil, action: @escaping () -> Void) { self.title = title; self.action = action }
  public var body: some View {
    Button {
      let manager = CLLocationManager(); if manager.authorizationStatus == .notDetermined { manager.requestWhenInUseAuthorization() }
      action()
    } label: { Label(LocalizedStringKey((title ?? .currentLocation).label._words!), systemImage: "location.fill") }
    .buttonStyle(.borderedProminent)
  }
}
