# Lori - Safety Navigator App

Lori is a crowd-sourced street-safety navigator application built with Flutter. The app allows users to report suspicious activities and emergencies, view safety information on a map, and manage their account settings.

## Features

- **Authentication**: Sign in with Google, Facebook, or anonymously
- **Home Map View**: Interactive map showing safety incidents in the area
- **Suspicious Activity Reporting**: Report suspicious activities with categorization
- **Emergency Reporting**: Report emergencies with type selection and agency routing
- **Account Management**: Profile settings, ID verification, and notification preferences

## Project Structure

```
lib/
├── app/
│   ├── data/
│   │   ├── repositories/      # Repository implementations
│   │   └── services/          # API and local storage services
│   ├── domain/
│   │   ├── models/            # Data models
│   │   └── repositories/      # Repository interfaces
│   └── presentation/
│       ├── core/
│       │   └── theme/         # App theme and colors
│       ├── features/
│       │   ├── account/       # Account screens
│       │   ├── auth/          # Authentication screens
│       │   ├── home/          # Home and map screens
│       │   └── report/        # Report screens
│       ├── routes/            # App navigation
│       └── widgets/           # Reusable widgets
└── main.dart                  # App entry point
```

## Getting Started

### Prerequisites

- Flutter SDK (latest stable version)
- Android Studio / VS Code with Flutter plugins
- Android SDK for Android development
- Xcode for iOS development (Mac only)

### Installation

1. Clone the repository
2. Run `flutter pub get` to install dependencies
3. Run `flutter run` to start the app

## Development

This project follows the clean architecture pattern with a modular approach to feature development. The UI is implemented based on a Figma design, with placeholders for backend integration.

### Key Components

- **Theme**: Custom dark theme based on the Figma design
- **Navigation**: Named routes with MaterialPageRoute
- **State Management**: Local widget state with StatefulWidget
- **Data Handling**: Repository pattern with offline-first approach
- **UI Components**: Custom widgets matching the Figma design

## Future Enhancements

- Implement real map integration with Google Maps
- Add backend API integration
- Implement comprehensive state management solution
- Add unit and widget tests
- Implement offline synchronization