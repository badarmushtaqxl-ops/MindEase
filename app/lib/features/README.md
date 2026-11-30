# Features (Rehan: checkin, diary, result_explain)

Each folder here is one module's screens: `data/` (API calls + models),
`state/` (Riverpod providers), `ui/` (widgets and screens), and a
`<feature>_routes.dart` file with its GoRoutes and path constants.

**Rule:** a feature imports only `package:flutter`, packages from pubspec, its
own files and `lib/core/`. Never `lib/host/`, and never another feature's
inner files — only its public entry file `lib/features/<x>/<x>.dart` (e.g.
`result_explain/result_explain.dart` exports `WhyThisResultCard`).
Screens pass data between features by IDs (`assessment_id`, date) through the
route, not by sharing widgets. `test/feature_boundary_test.dart` enforces this.

So moving into Umayya's app = copy the feature folder, then add its route list
(e.g. `checkinRoutes`) to her router. `lib/host/` is only a temporary shell
(login + home) and is deleted when her app is merged.
