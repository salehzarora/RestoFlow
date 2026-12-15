# Browser review

Run `npm run build` and `node scripts/dev.mjs 8796` from the site directory. Use an existing Playwright installation and a separate terminal.

```powershell
node review/refinement-browser-check.mjs '<Playwright host package.json>' '<Chrome executable>' '<absolute evidence directory>' 'http://127.0.0.1:8796'
```

The review runs locally using Chrome and intercepts lead submission. It blocks external requests and uses synthetic form values. Output goes to the designated evidence directory outside the source checkout.

The checks cover Arabic, English and Hebrew at eight widths from 320 to 1440 px, six fallback layouts without JavaScript and 36 simulated orders. They exercise the combined homepage display, 30 in-place previews across all five devices and three languages on mobile and desktop, tapping or clicking each magnifier, reduced motion, hiding the cues while expanded or without JavaScript, closing by button, second click and Escape, focus restoration, return to the original screen bounds, preservation of the scroll position, URL and gallery selection, eight gallery views with matching descriptions, return from zoom, generic restaurant labels, the five paired animation states, zooming both devices at each phase, panning and fitting wide images on a portrait phone, independent kiosk side previews, live cashier acceptance inside the viewer, six menu items, touch-style dragging, directional keys, both sets of arrows, status transitions, locked zoom, two kiosk themes, floor maps and kitchen views. They also check navigation, legacy bookmarks, FAQ, the mobile menu and locale picker, validation and repeated submission. See screenshots and report.json in the evidence directory. The VM suite covers autoplay and pause behavior.

The five role cards are checked at every width in each language. For each active card the review checks the selected panel, text bounds and the position and source of its localized screenshot. At 390 and 1440 px it opens all five projected screens, verifies that the viewer uses the very same image and checks that closing preserves the URL and scroll position. It also exercises the carousel controls and both POS scenes.

The motion check uses a phone viewport in each language. It confirms the reduced-motion default, enables playback and checks the sequence of all 23 captions and screen states, looping back to the start on each device. It also checks pause and resume on the kiosk, zooming a paused kitchen order and suspension when scrolling away. A separate pass zooms each of the five running workflows, checks that the action advances with its caption and pauses in the dialog, verifies the mobile pan offset and miniature, and checks playback state and focus after closing. Only the test browser shortens the cycle.

The same phone check exercises the five hero animations in each language. It checks that all five advance, then taps each magnifier to verify the current step, pause and resume, and that the other four stay still. Closing restores keyboard focus without scrolling or changing the URL. The visual tests check the order of all 22 hero steps and their distinct captions.

The dessert journey checks the exact customer and till captures for all five phases in each language. The live phone check pauses the enlarged guest view for a complete cycle, closes it, opens the cashier at that same step and checks the miniature and manual pan while playback continues. The timer test checks that opening and closing keep the current interval. Following the interactive order link selects the pistachio waffle. In the phone motion test, dragging from the last photo back to the first moves the track in the direction of the drag, leaves the vertical position unchanged and preserves the cashier photo crop. The test then reverses course and switches quickly between devices.

The legacy subdirectory holds the previous site's media outside the public build directory.
