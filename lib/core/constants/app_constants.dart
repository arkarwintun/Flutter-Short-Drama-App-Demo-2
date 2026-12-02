abstract final class AppConstants {
  static const appName = 'Short Drama App';
  static const catalogAssetPath = 'assets/catalog/series.json';

  // Set to a HTTPS catalog JSON URL to override the bundled asset.
  static const remoteCatalogUrl = '';

  static const maxAutoRetries = 3;
  static const stallGracePeriod = Duration(milliseconds: 1200);
  static const retryBackoff = Duration(milliseconds: 900);
  static const positionResumeTolerance = Duration(seconds: 12);

  static const entitlementPrefsKey = 'short_drama.entitlements.v1';
  static const purchaseModel = 'per_episode';
}
