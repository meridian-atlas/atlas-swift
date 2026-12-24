# MeridianAtlas for iOS

Turn-by-turn navigation in Swift: routes with lane-level guidance, spoken
announcements the SDK times for you (and an opt-in voice to say them),
rerouting, dead reckoning through tunnels, free drive with road names and speed
limits, and the Atlas 3D map (`AtlasMapView`) following the car.

Atlas routes and searches places in the UK and the whole island of Ireland
today: England, Scotland, Wales, Northern Ireland and the Republic of Ireland.
Europe is next.

## Requirements

- iOS 15 or later (iOS only: iPhone and iPad apps, not macOS)
- Xcode 16 or later
- A Meridian Atlas API key (an app key made in Atlas Studio for your bundle
  ID) and service URL

## Install

In Xcode: **File > Add Package Dependencies…**, enter
`https://github.com/meridian-atlas/atlas-swift`, choose **Up to Next Major
Version** from `1.3.0`, and add the `MeridianAtlas` library to your app's
target. In a `Package.swift`:

```swift
dependencies: [
    .package(url: "https://github.com/meridian-atlas/atlas-swift", from: "1.3.0"),
],
targets: [
    .target(name: "YourApp", dependencies: [.product(name: "MeridianAtlas", package: "atlas-swift")]),
]
```

Then `import MeridianAtlas`.

## App setup

Your app owns location permission and Core Location. In its `Info.plist`,
`NSLocationWhenInUseUsageDescription` says why it needs location. To keep
guiding with the screen locked, add the `location` background mode
(`UIBackgroundModes`; Background Modes > Location updates in Xcode), and
`NSLocationAlwaysAndWhenInUseUsageDescription` if you will ask for Always.
Set the location manager up for driving: `desiredAccuracy =
kCLLocationAccuracyBestForNavigation`, `activityType = .automotiveNavigation`,
`pausesLocationUpdatesAutomatically = false` (else iOS pauses fixes in a long
queue), and `allowsBackgroundLocationUpdates = true` with
`showsBackgroundLocationIndicator = true` (only with the background mode: it
traps without it). The iOS quickstart's "App setup" has the code.

## How it fits together

Your app owns location permission and Core Location. It passes each fix to
`AtlasNavigation.ingest(_:)` and calls `tick()` about once a second, so GPS
loss is noticed. Atlas sends back updates with the progress and effects to act
on. Made with a configuration, the session reroutes by itself: when the car
leaves the route it fetches a new one, facing the way the car is going and
asked the way the route was, and keeps the old route until it arrives. The app
shows the new route when `route_replaced` brings it (`effect.route`).

The network calls are the service clients and the map view, which loads the
Atlas viewer. The clients are `AtlasRoutes` (routes with guidance; asked for
with a `departureTime`, a route can say how long it usually takes leaving then,
`typicalDurationSeconds`, typical traffic, not live, and navigation's time left
and arrival time use it),
`AtlasMultiStop` (one route through several stops, in order),
`AtlasRouteMatrix` (distances and times between many origins and
destinations), `AtlasPlaces` (search, details and photos) and `AtlasTraffic`
(the traffic delay on a route). Each feature is turned on per API key.

```swift
final class Trip {
    let routes: AtlasRoutes
    private(set) var navigation: AtlasNavigation!
    private let show: (AtlasRoute) -> Void

    /// `show` puts a route on the map: `{ map.show($0) }`.
    init(configuration: AtlasConfiguration, show: @escaping (AtlasRoute) -> Void) {
        routes = AtlasRoutes(configuration: configuration)
        self.show = show
        // The navigation keeps its onUpdate closure, so capture self weakly: a strong
        // capture would keep the trip and its navigation alive for good.
        navigation = AtlasNavigation(configuration: configuration, onUpdate: { [weak self] update in self?.handle(update) })
    }

    func start(from origin: [Double], to destination: [Double]) async throws {
        let route = try await routes.route(from: origin, to: destination)
        _ = try navigation.begin(route.plan)
        show(route)   // route.guidance: the instructions to show and speak
    }

    private func handle(_ update: AtlasNavigationUpdate) {
        // The session reroutes by itself: show each new route when it takes it.
        for effect in update.effects where effect.type == "route_replaced" {
            if let route = effect.route { show(route) }
        }
    }
}

let atlas = try AtlasConfiguration(apiKey: apiKey)
let map = try AtlasMapView(configuration: atlas)
let trip = Trip(configuration: atlas, show: { map.show($0) })
try await trip.start(from: [-2.2511, 53.4747], to: [-2.246, 53.4837])
```

The configuration's service and map viewer default to `https://api.meridianatlas.dev` and
`https://maps.meridianatlas.dev/v1`. Both are live; to use another deployment, pass its
addresses (the quickstart's "Configure the key").

### Rerouting, and your own routing

Made with the configuration, the session also registers its navigation legs,
so its reroutes are included in them (up to 50 a leg). To use your own routing,
pass `rerouting: .custom { effect in ... }`, or `.manual` to answer each
`request_reroute` with `completeReroute(requestId:route:)` or
`failReroute(requestId:failure:)` (the iOS quickstart has the details).

### Stops and via points

A route can go through up to 23 places on the way: `routes.route(from:to:intermediates:)`, each an
`AtlasRouteIntermediate`. A stop (the default) is arrived at as a multi-stop route's is (`stop_arrived`); a via point
(`via: true`) is passed through without a word, never an arrival. A reroute goes to the next stop (or the end) through
every via point still ahead, in one request, so guidance past each is the new route's: one Routes unit, as the route's
`plan.options` name it (`rerouteOf`; pass them to `reroute(effect, options:)`), asked with the traffic setting and
departure time the route was. Otherwise (no route named, more than 23 ahead, `avoid`, kerb-side arrival, or the
service refusing it) a reroute goes to the first via point alone, also one unit. A request's `destination` is that
first via point ahead: your own routing's route to it alone is joined to the trip there; to go through every via
point, route to its `legDestination` through its `viaPoints`. `trip.rerouted(effect, route:)` is the whole trip after
it, for the map
([Stops and via points on the way](https://meridianatlas.dev/docs/sdk-overview#stops-and-via-points-on-the-way)).

### Arrival side

An arrive step says which side of the road the destination or stop is on: `AtlasGuidanceStep.arrivalSide`, "left"
or "right" (nil when the route service can't tell). The voice says it ("Your destination is on the left"), and the
map's banner and CarPlay show it; without it, each keeps its own rule.

### The voice

Each update can carry an announcement ("In 300 yards, turn left onto
Deansgate"), timed by the session, a rerouted route's included. `AtlasVoice`
says it with the best installed British voice, or with your own speech, and
never touches your audio session (the quickstart's "Speaking the guidance").

Your app can give the driver voice controls, the same on every Atlas SDK: how much the voice says
(`navigation.voiceVerbosity`: `.full`, the default; `.alertsOnly`, for speed camera warnings, the over-limit chime
and arrival only; or `.silent`), the instruction ahead again (`navigation.repeatInstruction()`) and the level of
Atlas's own voice (`voice.speechLevel`, 0 to 1, never the device's volume). CarPlay speaks with the same voice, so
they hold there too.

The map view's panels tell VoiceOver what the voice doesn't say: each `map.update(snapshot)` gives them the
session's verbosity, and an attached voice is left only the manoeuvres it says (at `.full`) and the speed cameras
(at `.full` and `.alertsOnly`).

### Charging and emission zones

Charging and emission zones (the ULEZ, the Congestion Charge, clean air zones, Scotland's low emission zones) come with
each route as `zoneSections`. Asked with a `vehicleType`, the route service marks each zone with whether its rules
charge that vehicle; Atlas knows nothing of a vehicle's emissions, so it never says whether a vehicle pays.
`navigation.zoneWarnings` decides what the driver is told of: emission zones and the Congestion Charge (both on by
default), and the driver's vehicle type, which keeps quiet a zone marked as not charging it. Before setting off,
`zoneWarnings.summary(route)` lists the zones the route enters, each with its rule and where to pay. While guiding,
each snapshot's `zoneAhead` is the banner ("ULEZ ahead", from about a minute before the boundary until the car is
inside), and the update carries a spoken reminder once per entry ("In half a mile, you enter the Ultra Low Emission
Zone"), said with alerts only too and never twice after a reroute. A route that starts inside a zone gets nothing for
it. CarPlay (`carPlay.zoneWarnings`, set as the navigation's) shows the zones under each route in the trip preview,
and the banner as the card's second row, never as a pop-up.

```swift
let route = try await routes.route(from: origin, to: destination, vehicleType: .car)
navigation.zoneWarnings = AtlasZoneWarnings(emissionZones: true, congestionCharge: true, vehicleType: .car)
for zone in navigation.zoneWarnings.summary(route) {
    showStatus(zone.text)   // "Enters the ULEZ: £12.50 a day unless your vehicle meets the standard"
    if let payment = zone.payment { showStatus(payment) }   // "Pay at tfl.gov.uk"
}
_ = try navigation.begin(route.plan)
// Each update: update.snapshot.zoneAhead?.title ("ULEZ ahead") to show, until the car is inside.
```

### The map and its camera

The map is seen in 3D, 3D flat (nothing standing up) or 2D (`map.viewMode`), by day or night (`map.appearance`),
and the camera that follows the car takes a zoom level and a tilt (`map.followCamera =
AtlasMapFollowCamera(zoom: 18.5, tilt: 55)`): each can be set on the presentation and changed while the map
shows, in place. So can the accents' pulse: `map.accentPulse = false` holds the puck's glow and the route's
chevrons at the still look Reduce Motion gives them. So can a map style of your own, made in Atlas Studio:
`map.customStyle = .studio("night-courier")` lays its colours over the standard map, by day and by night.

Your app can move the camera too: `map.fitArea(southWest:northEast:)` shows an area flat and north-up, and
`map.setView(centre:zoom:tilt:bearing:)` a view of its own, each part optional. Both leave following the car as a
pan does, until Recentre or auto-recentre, which `map.autoRecentreAfter` changes while the map shows. `AtlasCarPlay`
has the same two calls for the car screen's map.

### Route choices on the map

A route asked for with `computeAlternativeRoutes: true` can show its choices for the driver to pick from:
`map.showRouteChoices(route)` draws the route and up to two other ways, quieter, each with the car screens' words
("Via A19 · 2 min slower"), and `map.onRouteSelected` hands back the `AtlasRouteChoice` the driver taps. A route
without choices is shown alone, as `map.show(route)` shows it.
Words with no room on one line beside their route take the car screens' two lines, "Via A19" over "2 min slower".

### Your own markers, lines, areas and car

Your app can draw its own markers, lines and areas (`map.setOverlays([.marker(...), .line(...), .area(...)])`,
`removeOverlays(ids:)`, `clearOverlays()`), with taps on them coming to `map.onOverlayTap`, and its own 3D model as
the car (`map.setPuck(model:scale:headingOffset:)`, a GLB of at most 2 MiB; `resetPuck()` for the default). They
stay under the route line and the car, within set limits. A tap goes to the topmost thing drawn: a route choice's
words, then your marker, then a route choice's line, then your line, then your area. `AtlasCarPlay` has the same
calls for the car screens' maps, which draw only the overlays marked `carScreens: true`. The limits, the drawing
order and the puck's rules are in the
[SDK guide](https://meridianatlas.dev/docs/sdk-overview#your-own-markers-lines-areas-and-puck).

### CarPlay and simulated drives

`AtlasCarPlay` puts the map and guidance on CarPlay, the dashboard and the
instrument cluster, and `AtlasRouteSimulator` drives a session along a route
for testing and app review: the [CarPlay and Android Auto guide](https://meridianatlas.dev/docs/car-screens).

### Threads and errors

Location fixes, ticks and reroute answers are synchronous: make them from one
thread. A session that reroutes by itself answers on the main thread, so use it
from the main thread. `AtlasMapView` can be updated from any
thread; it moves the work onto the main thread itself. Errors are `AtlasError`
with a `code`, the same on every Atlas SDK (`missing_api_key`,
`invalid_api_key`, `capability_required`, `rate_limit`, `network_error`,
`outside_coverage`, …), a message that says what to fix, and `isRetryable`;
`AtlasError.location(manager)` says whether the user has allowed precise
location. Every code is in [Errors](https://meridianatlas.dev/docs/errors).

## Avoiding motorways and tolls

`routes.route(from:to:avoid:)` keeps the route off motorways (`.motorways`, with their slip roads), toll roads
(`.tolls`) or both wherever there is another way; where there is none it still uses them, and `route.avoid`
(`AtlasRouteAvoidance`) says where. The plan keeps it, so the session's own reroutes, route choices and
`reroute(effect, options: route.plan.options)` keep off the same roads. A route that uses a toll road lists it in
`route.tollSections` (`AtlasTollSection`), with its name and number and no price. `route.avoidSummary`
(`AtlasAvoidSummary`) gives the words before setting off ("Uses a toll road: M6 Toll", "Uses a motorway for 2 and a
half miles: there's no other way"), which CarPlay's trip preview shows too; nothing is said aloud and nothing pops up.

Where routing can't keep off those roads, a route asked with `avoid` throws `AtlasError` `avoid_unavailable` (not
retryable), as does an answer that doesn't say what it avoided. The SDK never routes without `avoid` on its own: ask
the driver first. The rules are in the [SDK
guide](https://meridianatlas.dev/docs/sdk-overview#avoiding-motorways-and-tolls).

```swift
do {
    let route = try await routes.route(from: origin, to: destination, avoid: [.motorways, .tolls])
    for line in route.avoidSummary { showStatus(line.text) }   // "Uses a toll road: M6 Toll"
    _ = try navigation.begin(route.plan)
} catch let error as AtlasError where error.code == "avoid_unavailable" {
    showStatus("Can't avoid motorways and tolls here yet")      // ask before routing without avoid
}
```

## Licence

Copyright Meridian. All rights reserved. Use is subject to your Meridian Atlas
agreement.
