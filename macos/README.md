# Archagon for macOS

This is a native SwiftUI app; it does not use Tauri, a browser, or WebView. The existing Linux app remains in the repository.

## Requirements

- macOS 13 or later and Xcode 15 or later
- Homebrew, Apache, and MariaDB (`brew install httpd mariadb`)

Open `Archagon.xcodeproj` in Xcode and run the Archagon scheme. Or build from this directory:

```sh
xcodebuild -project Archagon.xcodeproj -scheme Archagon -configuration Release -derivedDataPath build build
```

The app manages user-level Homebrew services. Its project directory is Homebrew's `var/www` (`/opt/homebrew/var/www` on Apple Silicon, `/usr/local/var/www` on Intel). Apache configuration, PHP, and phpMyAdmin links are available when those packages are installed.

Auto Virtual Hosts from the Linux version is not included: macOS Apache and hosts-file setup need a separate, explicit privileged configuration flow.
