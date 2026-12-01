# GitHub release setup

Target: the existing repository with ID 1475791353, formerly `Anglersondev/mouse-mapper-mac`. The change to `Anglersondev/mac-input-mapper` reuses its history, issues, stars and releases. Keep the inherited `v1.0.0` tag attached to its original Mouse Mapper Mac commit. Resolve the stable-tag naming conflict before publication.

Set the GitHub description to:

> Customize mouse buttons, remap keyboard keys, enable smooth scrolling and control mouse acceleration. Free, lightweight and open-source for macOS.

Set these topics:

`macos`, `mac`, `swift`, `swiftui`, `mouse`, `keyboard`, `mouse-remapper`, `keyboard-remapper`, `key-remapping`, `mouse-acceleration`, `smooth-scrolling`, `keyboard-shortcuts`, `input-mapper`, `macos-app`, `macos-utility`, `apple-silicon`, `productivity`, `open-source`, `logi-options-alternative`, `mac-mouse-fix-alternative`.

Use `website/` as the static source when the final host is confirmed. The site build takes the actual HTTPS base URL to generate canonical, Open Graph, hreflang, robots and sitemap metadata. Deploy only after the linked release and Pages URLs work. Upload `docs/media/social-preview.png` under **Settings › General › Social preview** once generated.

Retain branches, issues, stars and releases in their respective repositories. Upload the signed release ZIP and SHA-256 file only after the gates pass.
