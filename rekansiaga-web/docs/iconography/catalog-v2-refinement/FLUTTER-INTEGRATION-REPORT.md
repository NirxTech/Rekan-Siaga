# Flutter Android iconography integration

Status: local implementation complete; Flutter static analysis and runtime
acceptance could not be completed in this environment.

The canonical Flutter source is `rekansiaga-mobile-shared`. A shared
`DisasterCategoryIcon` widget now renders the approved catalog SVGs for hazard
categories used by the map filters, map category preview, public information
chips, and preparedness guidance. Category matching prioritizes tsunami,
galodo/banjir bandang, and landslide before generic flood, uses fixed asset paths,
and falls back to a neutral alert symbol. The same widget is the rendering
primitive for map category symbols; the current map does not provide verified
disaster-event data or event markers, so none were invented.

The public home risk card no longer shows “Aman”, “Risiko rendah”, “68%”, a
progress bar, or “zona aman”. It states that verified location risk analysis
is unavailable and that the display does not indicate safety. The existing
information dialog remains; without a warning record it already says verified
active warning information is unavailable. No service, API, database, auth,
RBAC, RLS, route, package manifest, or logo file was changed.

Ten SVGs were copied from the approved React catalog into the already-declared
Flutter `assets/icons/` directory. Their byte hashes match the React source
assets. Licenses and the custom-SVG license proposal are included under
`assets/icons/licenses/`.

Validation performed: source scan finds none of the removed static safe-risk
claims; changed files are confined to public presentation, the new shared icon
widget, and icon assets/notices. Formatting was applied. `flutter analyze` could
not run because this checkout has no `.dart_tool/package_config.json`, so
`flutter_lints` cannot be resolved. The Dart CLI also reports an access-denied
error when updating telemetry state under the user profile. No dependency
installation was attempted to avoid changing the package environment. Device,
screen-reader, accessibility, and usability acceptance remain pending.

No commit or deployment was made.
