# App screenshots (made by a test, not by hand)

Every main screen on a normal (360×740) and a large (430×932) phone, in
English (`_en`), Urdu right-to-left (`_ur`) and Roman Urdu (`_ur_latn`).
All text is made up (fake APIs). Re-create them from `app/`:

    flutter test test/ui_layout_test.dart --update-goldens --dart-define=SCREENSHOTS=true

The same test (without the flags) runs with every `flutter test` and fails on
cut-off content, overlapping buttons, buttons off the side of the screen, and
a text box hidden by the keyboard — on small (320×568), normal and large
phones, in all three languages, and with 1.3× text.
The fonts are the Flutter SDK's Roboto + the bundled Noto Nastaliq Urdu; on a
phone the app uses Outfit (Google Fonts), so letters look slightly different.
