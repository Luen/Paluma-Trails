/// Resolves a packaged web resource from the site's root, including when the
/// launch URL is a nested `/poi/<id>` route.
///
/// The current web deployment and POI contract serve the application at the
/// origin root. Resolving a relative asset against the launch URL instead
/// would request `/poi/assets/...` and receive the SPA HTML fallback.
Uri siteResourceUri(String path, {Uri? launchUri}) =>
    (launchUri ?? Uri.base).resolve('/$path');

/// The public site that hosts the web app and its static pages.
///
/// The same URL is given to the stores as the privacy-policy and support link
/// (docs/signing.md).
final Uri publicSiteUri = Uri.parse('https://paluma.wanderstories.space/');

/// The privacy policy (`app/web/privacy.html`).
///
/// The website links to its own copy, so a self-hosted or preview deployment
/// shows the policy it ships. The native apps have no site of their own and
/// link to the public site.
Uri privacyPolicyUri({required bool isWeb, Uri? launchUri}) => isWeb
    ? siteResourceUri('privacy.html', launchUri: launchUri)
    : publicSiteUri.resolve('privacy.html');
