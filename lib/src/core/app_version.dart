/// The version in pubspec.yaml (a test keeps them the same).
const appVersion = '1.0.0';

/// The number of the store's build; null in one made by hand.
const appBuild = bool.hasEnvironment('LUMIFX_BUILD')
    ? String.fromEnvironment('LUMIFX_BUILD')
    : null;

/// The commit a test build was made from; null when not given.
const testBuild = bool.hasEnvironment('LUMIFX_COMMIT')
    ? String.fromEnvironment('LUMIFX_COMMIT')
    : null;
