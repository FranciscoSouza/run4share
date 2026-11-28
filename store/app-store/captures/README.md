# iPhone captures for the App Store screenshots

Put 8 iPhone screenshots (portrait, any iPhone) in en-US/ as 1.png ... 8.png,
in the order of docs/app-store.md, section 6. Other languages
(pt-BR, es-ES, fr-FR, de-DE) are optional; a missing one falls back to
English with translated captions. Then run:

    python3 tool/store/make_play_screenshots.py --apple

It writes ../screenshots/<locale>/1.png ... 8.png at 1320 x 2868 (6.9").
