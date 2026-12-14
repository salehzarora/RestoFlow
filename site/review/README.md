# Browser review

Run `npm run build` and `node scripts/dev.mjs 8796` from the site directory. Use an existing Playwright installation and a separate terminal.

```powershell
node review/refinement-browser-check.mjs '<Playwright host package.json>' '<Chrome executable>' '<absolute evidence directory>' 'http://127.0.0.1:8796'
```

The review runs locally using Chrome and intercepts lead submission. It blocks external requests and uses synthetic form values. Output goes to the designated evidence directory outside the source checkout.

The checks cover Arabic, English and Hebrew at eight widths from 320 to 1440 px, six fallback layouts without JavaScript, and eighteen sample order journeys across three restaurant identities. They exercise the menu and locale controls, quantities, cart, cashier and kitchen stages, image decoding and zoom, alternate screen navigation, old bookmarks, FAQ, form validation and duplicate submission guards. Screenshots and report.json document the run.

The legacy subdirectory holds the previous site's media. These files are outside the build's public directory.
