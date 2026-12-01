# GitHub release setup

Target: the existing repository with ID 1475791353, formerly `Anglersondev/mouse-mapper-mac`. The change to `Anglersondev/mac-input-mapper` reuses its history, issues, stars and releases. Keep the inherited `v1.0.0` tag attached to its original Mouse Mapper Mac commit. Resolve the stable-tag naming conflict before publication.

The repository uses this expanded GitHub About description:

> Free, open-source mouse and keyboard remapper for macOS. Customize mouse buttons, remap keys, create shortcuts and per-app profiles, enable smooth scrolling, and adjust pointer speed and mouse acceleration. Native Swift app for Apple silicon and Intel. English and Brazilian Portuguese.

The following 20 topics are configured:

`macos`, `mac`, `swift`, `swiftui`, `mouse`, `keyboard`, `mouse-remapper`, `keyboard-remapper`, `key-remapping`, `mouse-acceleration`, `smooth-scrolling`, `keyboard-shortcuts`, `input-mapper`, `macos-app`, `macos-utility`, `apple-silicon`, `productivity`, `open-source`, `logi-options-alternative`, `mac-mouse-fix-alternative`.

Use `website/` as the static source when the final host is confirmed. The site build takes the actual HTTPS base URL to generate canonical, Open Graph, hreflang, robots and sitemap metadata. Deploy only after the linked release and Pages URLs work. Upload `docs/media/social-preview.png` under **Settings › General › Social preview** once generated.

The old Mouse Mapper Mac release was removed at the maintainer's request. Keep its historical Git tag attached to the original commit. The Mac Input Mapper candidate is distributed as `v1.0.0-rc.1`, marked as a pre-release, with an ad-hoc-signed Universal ZIP and SHA-256 checksum. Stable publication requires the gates in [RELEASE.md](RELEASE.md).
