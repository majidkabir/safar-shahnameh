# TestFlight

Same setup as aula-plus and iranseda-ios. Bundle ID: `com.majidkabir.safarshahnameh` (no App Group, no widget).

1. https://developer.apple.com/account/resources/identifiers/list → **+** → App IDs → App →
   Description `Safar Shahnameh`, Explicit Bundle ID `com.majidkabir.safarshahnameh` → Register.
2. https://appstoreconnect.apple.com → Apps → **+** → New App → iOS, name «سفر شاهنامه» (or `Safar Shahnameh`),
   Bundle ID above, SKU `safarshahnameh` → Create.
3. Repository secrets (same four values as aula-plus / iranseda-ios) at
   https://github.com/majidkabir/safar-shahnameh/settings/secrets/actions:
   `ASC_KEY_ID`, `ASC_ISSUER_ID`, `ASC_KEY_P8` (base64 of the .p8), `APPLE_TEAM_ID`.
4. Actions → TestFlight → Run workflow.
