# Phone captures for the Play screenshots

One folder per language (en-US, pt-BR, es-ES, fr-FR, de-DE); only en-US
exists, so the others use it with translated captions. Each holds
1.jpg ... 8.jpg captured on the phone (portrait, 1080 x 2340), in the
order listed in docs/google-play.md, section 5. Then run:

    python3 tool/store/make_play_screenshots.py

It writes metadata/android/<locale>/images/phoneScreenshots/1.png ... 8.png.
