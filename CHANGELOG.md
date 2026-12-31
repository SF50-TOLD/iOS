# Changelog

Release notes for SF50 TOLD. The version headings are what
`Scripts/release-notes.sh` reads and what the Release workflow writes into App
Store Connect's "What's New" — so a heading is `## <version>`, matching the tag
exactly.

Write the entries to survive both renderings. The changelog is read as Markdown
here and as plain text on the store, where the field shows whatever it is given
verbatim: a line that only makes sense with its formatting will read badly in
one of the two places.

These notes are read by pilots deciding whether to update, so they describe what
changed in the cockpit rather than what changed in the code.

## 4.0.4

- Takeoff, landing and climb figures have been worked out again from the AFM,
  and many differ from the figures 4.0 gave for the same conditions. Work out
  again any you have written down.
- Near and below standard temperature, takeoff and landing distances use the
  standard temperature column the AFM prints beside its fixed temperatures.
  Most of these distances are up to 4% shorter, and a few are slightly longer.
- Corrections for wind, slope and an unpaved runway are added together, where
  they were multiplied. A distance with two or more of them can be up to 12%
  shorter or longer than before.
- On a runway that slopes uphill for takeoff or downhill for landing, the total
  distance now includes what the slope adds to the ground run. A 2% slope
  typically makes it 17% longer for takeoff and 8% longer for landing, and
  maximum weights in reports can be lower. With Regression, a slope the other
  way now makes it shorter. The AFM corrects only the ground run for slope, so a
  note under the figures says that this part is an estimate.
- Where a runway has a displaced threshold and no published landing distance,
  the landing distance available is the runway beyond the threshold. It was the
  full length of the runway.
- Climb profiles read the AFM’s climb charts at pressure altitude, where they
  used true altitude. With a low altimeter setting the climb is shallower than
  before, and with a high one it’s steeper: about 4% at 29.2 or 30.6 inHg.
- The contaminated safety factor now applies to takeoffs as well as landings,
  and is never less than the dry one. Takeoff distances on a wet or
  contaminated runway are longer if you’ve set it higher. The AFM’s takeoff
  distances are for a dry runway, and a warning beside the figures says so.
- Condition code 6 is a dry runway. Its landing distance is the dry one with
  your dry safety factor, where it was always 1.67 times the dry one. If you use
  no safety factor, it’s 40% shorter than before.
- Some figures are gone, because the AFM has no data for them: the landing ground
  run for condition codes 1 to 5, distances on turf that is wet or contaminated,
  and distances with more than 10 knots of tailwind. The ground run on turf is
  gone from Tabular too. Regression estimates it, and a note says so.
- Landing with the flaps up on a contaminated runway now has distances.
- Go-around performance shows N/A with the flaps up or in icing, where the AFM
  publishes none.
- Without weather, the app assumes the standard temperature at the airport’s
  elevation, where it assumed 15 °C everywhere. Distances at high airports are
  shorter than before until weather loads.
- Regression uses new equations that follow the AFM’s tables more closely, and
  gives no figure where they can’t be relied on. The ± beside a figure is one
  standard deviation, not a limit on the error, and is usually smaller than
  before.
- Takeoff and landing reports carry the notes that the performance screens show
  under their figures, and use each runway’s own safety factor. Before, they
  used the selected runway’s for all of them.
- Takeoff reports no longer mark a runway as too short only because the distance
  was read from the edge of the AFM’s tables, as for a light airplane.
- The widget and Siri leave out figures that need a warning they have no room
  for: landing distances the AFM gives as a minimum for a contaminated runway,
  takeoff distances on a runway that isn’t dry, and airports outside the AFM’s
  elevation limits.
- The warning of a crosswind above 18 knots with the flaps up is gone. The AFM
  has no such limit.

## 4.0.3

- SF50 TOLD asks once for your age range, as California law requires. It
  doesn’t use or keep your answer.
- Climb and go-around profiles are plotted when the airplane weighs less than
  4,500 lb, the lightest weight in the AFM’s climb charts. Regression estimates
  the climb at your weight. Tabular uses the 4,500 lb figures and says so.
- The Climb tab gives speed, rate, and gradient below 4,500 lb in the same way,
  where it used to go blank.

## 4.0.2

- Takeoff and Landing show inputs and results side by side only
  where the screen is wider than tall: iPad in landscape and iPhone
  Duo’s inner display. An iPad in portrait shows one form, inputs
  first, as iPhone does.
- A takeoff or landing report stays open when you unfold iPhone Duo
  or resize the app’s window on iPad.
- Stopping a navigation data update from the progress iOS shows no
  longer closes the app.

## 4.0.1

- Winds aloft come from the Open-Meteo forecast model everywhere. The National
  Weather Service stopped publishing its winds aloft forecasts on November 3,
  and since then the climb and terrain profiles have had no winds aloft.
- Takeoff and landing distances are read from the AFM tables at pressure
  altitude, worked out from the field elevation and your altimeter setting,
  rather than at field elevation. With a low altimeter setting the distances
  are longer than before, and with a high one shorter. Without an altimeter
  setting, the field elevation is used and the performance screens say so;
  takeoff and landing reports show the standard 29.92 inHg, which is the same
  thing.
- The climb and terrain profiles start the climb at 50 feet above the field,
  where the AFM’s takeoff distance ends, rather than at 35 feet.
- The climb gradient needed to clear a NOTAMed obstacle is worked out from the
  point where the takeoff reaches 50 feet, over the runway remaining plus the
  obstacle’s distance beyond the departure end. Takeoff reports had left the
  runway length out, and asked for far more climb than an obstacle needs.
- Takeoff and landing reports now stop the maximum weight search at the AFM’s
  tailwind, crosswind, airport elevation and temperature limits. A runway where
  one is exceeded shows N/A as its maximum weight, with WND, ELEV or TEMP as
  the limit, rather than a weight the search never checked. A maximum weight
  that rests on conditions colder or hotter than the AFM tables cover is marked
  offscale, as the distances beside it are.
- Takeoff and landing reports count a distance read from the nearest edge of
  the AFM tables as the AFM’s figure when they check it against the runway, so
  a clamped distance that does not fit limits the weight.
- New notes appear on the takeoff screen when an obstacle stands within the
  takeoff distance, which no climb can clear, and when the temperature is
  outside the AFM’s limits. The climb gradient note appears only when the climb
  falls short of what an obstacle requires, and a note says when the pressure
  altitude was taken from the field elevation.

- When an airport’s identifier changes in an airport data update, your
  favorites, recents and selected airports follow it. About lists every source
  the airport data comes from, and for airports drawn from openflightmaps, the
  runway picker offers to report a data error to them.
- On iPad and on iPhone Duo’s inner display, Takeoff and Landing show your
  inputs and the results side by side, so you can see what a change does to the
  numbers without scrolling.

## 4.0

- This version requires iOS 27. If your iPad is still on iOS 26, the App Store
  keeps you on 3.10 until you update it. Your airports, scenarios, terrain and
  airport data carry over.
- Expired airport data can now update in the background while the device is
  charging, so it’s usually current when you open the app. It waits for Wi-Fi
  unless you allow metered networks in Settings. As with any airport data
  update, NOTAMs you entered are cleared.
- Terrain over the sea and large lakes follows the water’s surface rather than
  the seafloor. Downloaded regions update once, in the background.
- Downloaded NOTAMs that likely affect runway performance, such as closures,
  displaced thresholds and obstacles, now come right after the ones the app can
  fill in from, outlined in red. The rest follow, and expired NOTAMs stay last.

## 3.10

- Downloaded NOTAMs now include runway closures, displaced thresholds, declared
  distances and runway condition reports, and busy airports are no longer cut
  off after 100 NOTAMs.
- A runway condition report, or an obstacle NOTAM for your runway, can fill in
  the runway’s NOTAM entries: tap Auto-Fill on its card, then check each value
  against the NOTAM. Undo restores what you had entered.
- The airport search field is there as soon as you open the airport picker, so
  searching takes one tap instead of two. Your search results replace the
  favorite, recent and nearby airports until you clear the search.

## 3.9

- Adds the G3 Vision Jet. Choose it in Settings; it uses the G2+ performance
  data, including the updated thrust schedule.
- Corrected landing figures: VREF at flaps 100 and flaps UP on a G2+ (it showed
  the flaps 50 speed), and flaps UP landing distance, now 38% over flaps 50, or
  52% in icing, as the AFM gives it.
- A wet runway now adds 15% to the whole landing distance, as the AFM does, on
  every model including the G1, and takes the dry safety factor rather than
  counting the increase twice. The wet safety factor is now the contaminated
  safety factor, for standing water, slush and snow.
- Corrected climb figures: the ice-contaminated climb profile showed climbs
  where the AFM shows none. Obstacle climb now comes from the AFM tables, and
  the en route climb tables run to FL310.
- Airports above 10,000 feet or below −1,000 feet are outside the AFM’s limits,
  and the app no longer gives takeoff and landing figures for them; it says why
  instead. Below sea level it uses the AFM’s sea-level figures. The experimental
  regression model still gives figures everywhere.
- The experimental regression model now gives the AFM’s VREF at every weight,
  and no longer says a flaps 100 landing meets the go-around climb gradient
  where the AFM says it doesn’t.

## 3.8.2

- The app no longer quits when the climb charts do not cover your conditions; it
  leaves those figures blank instead.
- A figure outside the charts now says which edge it ran off, instead of always
  reading "offscale high". Where a chart has a gap in it, it reads "N/A".
- Some conditions the charts do cover were reported as uncovered. They now give
  you a figure.
- When a terrain profile cannot be plotted, it now says why, and at what
  altitude.

## 3.8.1

- Version 3.8 closed immediately on launch and never reached the first screen.
  It opens again. Nothing you had saved was affected, and the terrain and
  airport data already on the aircraft are still there.

## 3.8

Terrain data now downloads through iOS itself rather than through the app, and
the airport database arrives ready-built instead of being assembled on the
aircraft.

### Terrain

- A region keeps downloading when you leave the app. iOS carries the transfer,
  shows its own progress, and resumes on its own.
- If iOS reclaims downloaded terrain for storage, Terrain settings marks those
  regions "Removed for space" with a Download button.
- Regions you have already downloaded are kept.

### Performance

- A number the AFM charts do not actually cover now says so. Below the lightest
  weight, the lowest field elevation, or the coldest temperature a chart runs
  to, the app reads the chart's edge — a longer distance than the real
  conditions would give — and marks the figure "offscale low". Landing charts
  start at 0 °C, so this shows up on any cold day.
- Above the range a chart covers, where reading it at the edge would give a
  distance shorter than the truth, no figure is shown at all. This affects
  contaminated-runway corrections and the wind and slope adjustments.
- The en route climb gradient and rate report N/A beyond the conditions their
  data covers, instead of a negative climb.
- On the climb and go-around profiles, the obstacle climb segment says it is
  drawn from the regression model even with the tabular model selected: the AFM
  tabulates no obstacle climb.
- A maximum takeoff weight, the required-gradient warning, and the go-around
  gradient note are now checked against a NOTAMed obstacle under the regression
  model as well as the tabular one.

### Navigation Data

- A database is used only while its cycle is in force; a lapsed one is passed
  over and the current cycle imported.
- An airport the new dataset no longer carries is forgotten along with its
  runway, instead of the widget and Siri failing on a retired one.
- A selection survives a dataset that cannot be read at all.

### Elsewhere

- Drag along the climb or go-around profile to read the terrain height and your
  height above it at any point.
- Each widget names the airport it reports, so several can sit on one screen.
- Ask Siri about a specific runway rather than only about an airport.
- VoiceOver now speaks the runway facts previously carried by color alone.
- When a position cannot be fixed, the app says why.
- Sharing a takeoff or landing report now offers it as text as well as a PDF:
  the whole report in fixed-width columns, to read over a radio or type into a
  scratchpad.
- A shared report is named for the airport, runway, and time it describes, and
  carries that name inside the file.
- Takeoff and landing reports measure their margins against the declared
  distance — TORA, TODA, or LDA, less anything a NOTAM has closed — not the
  whole pavement, so a displaced threshold or clearway no longer reads long.
- A takeoff report marks a runway short, and caps the weight, when the ground
  run does not fit the takeoff run available — not only when the distance to
  50 feet overruns.
- On the landing screen the total distance turns red when it overruns, as the
  takeoff screen already did, and VoiceOver says whether the landing distance
  available is sufficient.
- A departure or arrival time already behind draws its conditions from the
  forecast rather than the current observation.
- VoiceOver speaks a contaminant's depth with its unit, not a prime mark that
  some voices drop.
- A contaminated runway is answered only where the performance data reaches.

## 3.7.1

- Terrain now downloads after the app finishes installing rather than during it,
  so the app is usable straight away instead of waiting on several gigabytes.
- Download progress is reported by the transfer that is actually running, so the
  percentage advances instead of sitting still.
- A region reports the size it actually measures rather than an estimate of what
  it might have been.

## 3.7

### Weather

- The climb profile chart shows the weather the climb is flown through.
- Winds aloft are interpolated for airports that are not themselves reporting
  stations, instead of being left blank.
- The winds aloft forecast served is the one published for the time you planned
  for.
- Gaps in downloaded weather are filled from Open-Meteo.

### Nav data and stability

- Importing nav data takes about half as long.
- Running out of storage mid-import is now reported as a full disk rather than
  as an unexplained failure.
- Fixed a crash that could occur when reading a runway's surface type.
- The airport search field no longer lingers after its picker closes.

## 3.6.2

- Loading nav data no longer blocks the app while it decodes, so launching after
  an update stops hanging.
- An Aviation Weather outage is reported as an outage rather than as a defect in
  the app.

## 3.6.1

- Resetting nav data no longer freezes the app partway through.
- Nav data is distributed as a Swift package, which makes updates smaller and
  more reliable.

## 3.6.0

- Updated for iOS 26.
- Fixed a hang that could occur at launch while waiting for data to load, and
  the transient errors that came with it.
