#!/usr/bin/env python3
"""Build the two static pages. Supply only a confirmed public URL for indexable output."""
from argparse import ArgumentParser
from html import escape
from pathlib import Path
from shutil import copy2
import json
from datetime import date
from urllib.parse import urlsplit
from xml.sax.saxutils import escape as xml_escape

ROOT = Path(__file__).resolve().parent
REPO = "https://github.com/Anglersondev/mac-input-mapper"
TITLE = "Mac Input Mapper – Free Mouse Button & Keyboard Remapper for Mac"
DESCRIPTION = "Free, open-source app to remap mouse side buttons and keyboard keys on Mac. Per-app shortcuts, smooth scrolling, Ctrl + scroll zoom and pointer speed."
DONATE = "https://pixgg.com/Anglerson"
SITE = "https://anglerson.com.br/"

COPY = {
    "en": {
        "skip": "Skip to content", "other": "Português (Brasil)", "title": TITLE, "description": DESCRIPTION,
        "headline": "Free mouse button and keyboard remapper for Mac", "slogan": "Make any mouse and keyboard feel made for your Mac, with side buttons, special keys, smooth scrolling, page zoom and per-app shortcuts.",
        "download": "Download for macOS", "github": "View on GitHub", "features": "Features",
        "pending": "The stable download will appear here after device and signing verification.",
        "mouseAlt": "Mac Input Mapper mouse settings showing a middle-button mapping and extra mouse buttons",
        "keyAlt": "Mac Input Mapper keyboard settings with a physical keyboard layout and a connected Logitech Pebble K380s",
        "caption": "Mac Input Mapper settings on macOS.",
        "items": [
            ("Mouse buttons and gestures", "Map extra clicks, double-clicks, holds and drag gestures to shortcuts or system actions."),
            ("Keyboard remapping", "Detect special keys and map their actual signals, including camera and media keys. Apply rules globally or override them per app."),
            ("Smooth scrolling", "Adjust wheel speed and direction or enable smooth scrolling."),
            ("Ctrl + scroll page zoom", "Hold Control and turn the mouse wheel to zoom web pages in Safari, Chrome, Edge, Firefox, Arc and Brave. The page returns to normal size when you reload or switch tabs."),
            ("Pointer speed and DPI", "Set pointer speed by equivalent DPI and turn mouse acceleration off on supported devices."),
            ("Profiles by app", "Set different actions for the same input in different apps."),
            ("Native background helper", "Close the settings window while the helper runs. Turn on Open at login if you want it to start quietly."),
        ],
        "install": "Installation", "steps": [
            "Download the DMG, open it and drag Mac Input Mapper to Applications.",
            "Open Permissions and select Allow helper. In the macOS pane, add the current Helper and confirm with Touch ID or your Mac password if asked. Allow Input Monitoring for special keys and HID buttons.",
            "Record a key or detect a mouse button, then choose an action. Apply a per-app profile from App profiles.",
        ],
        "requirements": "System requirements", "specs": "macOS 13 or later. The package includes Intel and Apple silicon executables. USB and Bluetooth mappings depend on the events macOS receives. See the release notes for runtime verification.",
        "comparison": "Compare macOS input tools",
        "compare": "Use this app for combined mouse, keyboard and pointer settings. Logi Options+ handles Logitech-specific hardware features. Karabiner-Elements offers deeper keyboard rules. Mac Mouse Fix, BetterMouse, LinearMouse and SteerMouse are useful for comparing mouse controls and scrolling.",
        "privacy": "Privacy and source",
        "private": "Settings stay on your Mac. Device diagnostics are opt-in and stay in memory. There is no telemetry service. The source code is available under MIT with third-party attribution.",
        "faq": "Frequently asked questions",
        "questions": [
            ("How do I remap mouse side buttons on a Mac?", "Open Mouse, click Detect button and press the side button. Choose Back, Forward, Mission Control, a keyboard shortcut or any other action. Per-app profiles give the same button a different action in each app."),
            ("Can I map mouse buttons to keyboard shortcuts?", "Yes, for buttons exposed as mouse events or supported HID input. Click, double-click, hold and drag can each run a different shortcut."),
            ("How do I zoom web pages with Ctrl + scroll on a Mac?", "Turn on Scrolling › Page zoom. Hold Control (or Option or Command) and turn the wheel up to zoom in or down to zoom out in Safari and other browsers."),
            ("Is there a free alternative to SteerMouse, Logi Options+ or BetterTouchTool for mouse buttons?", "Mac Input Mapper is free and MIT-licensed. It covers mouse buttons, keyboard keys, scrolling and pointer speed in one native app without an account or telemetry."),
            ("Does it work with Logitech, Razer and other third-party mice?", "It works with USB and Bluetooth mice whose buttons reach macOS as mouse or HID events, without the vendor app."),
            ("Can I disable mouse acceleration on Mac?", "Open Pointer and enable custom pointer settings. Driver support varies by device."),
            ("Can I remap Logitech Pebble K380s special keys?", "Press an icon key in action mode to capture the signal macOS receives. Easy-Switch 1, 2 and 3 change devices on the keyboard. Some proprietary signals can keep their original action."),
        ],
        "credit": "Developed by Anglerson", "donate": "Donate via Pix", "guide": "User guide", "guidePath": "/blob/main/docs/GUIDE.md", "changes": "Changelog", "changesPath": "/blob/main/CHANGELOG.md",
    },
    "pt-BR": {
        "skip": "Ir para o conteúdo", "other": "English", "title": "Mac Input Mapper – Remapeador grátis de mouse e teclado para Mac",
        "description": "Remapeie botões do mouse e teclas especiais no Mac. Crie atalhos globais, perfis por app e ajuste a rolagem suave. Grátis e de código aberto para macOS.",
        "headline": "Remapeador grátis de mouse e teclado para Mac", "slogan": "Faça qualquer mouse e teclado parecerem feitos para o seu Mac, com botões laterais, teclas especiais, rolagem suave, zoom de página e atalhos por app.",
        "download": "Baixar para macOS", "github": "Ver no GitHub", "features": "Recursos",
        "pending": "O download estável ficará disponível após a validação de hardware e assinatura.",
        "mouseAlt": "Ajustes de mouse do Mac Input Mapper com uma ação no botão do meio e botões extras",
        "keyAlt": "Ajustes de teclado do Mac Input Mapper com layout físico e um Logitech Pebble K380s conectado",
        "caption": "Ajustes do Mac Input Mapper no macOS.",
        "items": [
            ("Botões e gestos do mouse", "Atribua atalhos e ações a cliques extras, cliques duplos, pressões longas e gestos de arrastar."),
            ("Remapeamento de teclado", "Detecte o sinal real das teclas especiais, como câmera e mídia. Aplique ações globais ou defina exceções por aplicativo."),
            ("Rolagem suave", "Ajuste a velocidade e direção da roda ou ative a rolagem suave."),
            ("Zoom com Control + rodinha", "Segure Control e gire a rodinha para dar zoom nas páginas do Safari, Chrome, Edge, Firefox, Arc e Brave. A página volta ao tamanho normal ao recarregar ou trocar de aba."),
            ("Controle do ponteiro", "Ajuste a velocidade e a aceleração em dispositivos compatíveis."),
            ("Perfis por app", "Defina uma ação diferente para a mesma tecla ou botão em cada aplicativo."),
            ("Helper nativo", "Feche os ajustes e mantenha o Helper em execução. Ative o início automático se quiser que ele abra em segundo plano."),
        ],
        "install": "Instalação", "steps": [
            "Baixe o DMG, abra e arraste o Mac Input Mapper para Aplicativos.",
            "Abra Permissões e escolha Autorizar Helper. Adicione o Helper atual no painel do macOS e confirme com Touch ID ou senha se solicitado. Libere Monitoração de Entrada para teclas especiais e botões HID.",
            "Grave uma tecla ou detecte um botão do mouse e escolha a ação. Use Perfis por app para regras específicas.",
        ],
        "requirements": "Requisitos do sistema", "specs": "macOS 13 ou mais recente. O pacote tem executáveis Intel e Apple silicon. O suporte a mouse e teclado USB ou Bluetooth depende dos eventos entregues ao macOS.",
        "comparison": "Compare utilitários para macOS",
        "compare": "Use este app para combinar os ajustes de mouse, teclado e ponteiro. O Logi Options+ tem recursos de hardware próprios da Logitech. O Karabiner-Elements oferece regras de teclado mais avançadas. Mac Mouse Fix, BetterMouse, LinearMouse e SteerMouse são alternativas para comparar ajustes de mouse e rolagem.",
        "privacy": "Privacidade e código-fonte",
        "private": "Os ajustes ficam no Mac. O diagnóstico de dispositivos é opcional e fica na memória. O app não tem serviço de telemetria. O código usa MIT e inclui os créditos de terceiros.",
        "faq": "Perguntas frequentes",
        "questions": [
            ("Posso usar um botão do mouse como atalho do teclado?", "Sim, se o macOS expuser o clique ou o sinal HID for compatível."),
            ("Como dar zoom nas páginas com Control + rodinha no Mac?", "Ligue Rolagem › Zoom de página. Segure Control (ou Option ou Command) e gire a rodinha para cima para aumentar ou para baixo para diminuir."),
            ("Posso desligar a aceleração do mouse?", "Abra Ponteiro e ative os ajustes personalizados. A aplicação depende do driver do mouse."),
            ("Posso remapear as teclas especiais do Logitech Pebble K380s?", "Pressione a tecla com ícone no modo de ações para capturar o sinal recebido. Os botões 1, 2 e 3 do Easy-Switch trocam de dispositivo no teclado. Alguns sinais proprietários mantêm a ação original."),
        ],
        "credit": "Desenvolvido por Anglerson", "donate": "Doar via Pix", "guide": "Guia de uso", "guidePath": "/blob/main/docs/GUIDE.pt-BR.md", "changes": "Histórico de mudanças", "changesPath": "/blob/main/CHANGELOG.pt-BR.md",
    },
}


def url(value):
    split = urlsplit(value)
    if split.scheme != "https" or not split.netloc or split.username or split.password or split.query or split.fragment or split.port:
        raise ValueError("Use the confirmed HTTPS URL without credentials, port, query or fragment")
    return value


parser = ArgumentParser(description=__doc__)
parser.add_argument("--base-url")
parser.add_argument("--download-url")
parser.add_argument("--repo-url", default=REPO)
args = parser.parse_args()
base = url(args.base_url).rstrip("/") + "/" if args.base_url else None
download = url(args.download_url) if args.download_url else None
repo = url(args.repo_url)
if base and not download:
    parser.error("indexable output requires a verified stable download URL")
dist = ROOT / "dist"
assets = dist / "assets"
assets.mkdir(parents=True, exist_ok=True)
(dist / "pt-br").mkdir(exist_ok=True)
copy2(ROOT / "style.css", assets / "style.css")
copy2(ROOT.parent / "Resources/AppIcon.svg", assets / "icon.svg")
for filename in ("mouse.png", "keyboard.png", "social-preview.png"):
    copy2(ROOT.parent / "docs/media" / filename, assets / filename)

for lang, c in COPY.items():
    en = lang == "en"
    suffix = "" if en else "pt-br/"
    rel = "./" if en else "../"
    prefix = rel + "assets/"
    other_lang = "pt-BR" if en else "en"
    other = "./pt-br/" if en else "../"
    metadata = '<meta name="robots" content="noindex, nofollow">'
    if base:
        current = base + suffix
        software = {
            "@context": "https://schema.org", "@type": "SoftwareApplication", "name": "Mac Input Mapper",
            "description": c["description"], "operatingSystem": "macOS 13 or later",
            "url": current, "downloadUrl": download, "applicationCategory": "UtilitiesApplication",
            "offers": {"@type": "Offer", "price": 0, "priceCurrency": "USD"},
            "softwareVersion": "1.1.0", "inLanguage": lang, "screenshot": base + "assets/mouse.png", "isAccessibleForFree": True, "license": repo + "/blob/main/LICENSE",
            "featureList": [heading for heading, _ in c["items"]], "author": {"@type": "Person", "name": "Anglerson", "url": SITE},
        }
        faq = {
            "@context": "https://schema.org", "@type": "FAQPage",
            "mainEntity": [{"@type": "Question", "name": q, "acceptedAnswer": {"@type": "Answer", "text": a}} for q, a in c["questions"]],
        }
        metadata = f'''<link rel="canonical" href="{escape(current, quote=True)}">
<link rel="alternate" hreflang="en" href="{escape(base, quote=True)}">
<link rel="alternate" hreflang="pt-BR" href="{escape(base + "pt-br/", quote=True)}">
<link rel="alternate" hreflang="x-default" href="{escape(base, quote=True)}">
<meta property="og:url" content="{escape(current, quote=True)}">
<meta property="og:image" content="{escape(base + "assets/social-preview.png", quote=True)}">
<meta property="og:image:width" content="1280"><meta property="og:image:height" content="640">
<meta property="og:image:alt" content="{escape(c["title"], quote=True)}">
<meta name="twitter:image" content="{escape(base + "assets/social-preview.png", quote=True)}">
<script type="application/ld+json">{json.dumps(software, ensure_ascii=False).replace("<", chr(92) + "u003c")}</script>
<script type="application/ld+json">{json.dumps(faq, ensure_ascii=False).replace("<", chr(92) + "u003c")}</script>'''
    features = "".join(f"<article><h3>{h}</h3><p>{p}</p></article>" for h, p in c["items"])
    steps = "".join(f"<li>{step}</li>" for step in c["steps"])
    questions = "".join(f"<details><summary>{q}</summary><p>{a}</p></details>" for q, a in c["questions"])
    download_link = f'<a class="button primary" href="{escape(download or "#installation", quote=True)}">{c["download"]}</a>'
    path = dist / suffix / "index.html"
    path.write_text(f'''<!doctype html>
<html lang="{lang}">
<head>
<meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1">
<title>{escape(c["title"])}</title>
<meta name="description" content="{escape(c["description"], quote=True)}">
<meta property="og:type" content="website"><meta property="og:site_name" content="Mac Input Mapper">
<meta property="og:title" content="{escape(c["title"], quote=True)}">
<meta property="og:description" content="{escape(c["description"], quote=True)}">
<meta property="og:locale" content="{"en_US" if en else "pt_BR"}">
<meta name="twitter:card" content="summary_large_image">
<meta name="twitter:title" content="{escape(c["title"], quote=True)}">
<meta name="twitter:description" content="{escape(c["description"], quote=True)}">
<meta property="og:locale:alternate" content="{"pt_BR" if en else "en_US"}">
{metadata}
<link rel="icon" href="{prefix}icon.svg" type="image/svg+xml"><link rel="stylesheet" href="{prefix}style.css">
</head>
<body><a class="skip" href="#main">{c["skip"]}</a>
<header><a href="./" rel="home"><img src="{prefix}icon.svg" alt="" width="40" height="40">Mac Input Mapper</a>
<nav><a href="#features">{c["features"]}</a><a href="{other}" hreflang="{other_lang}" lang="{other_lang}">{c["other"]}</a></nav></header>
<main id="main"><section class="hero">
<div><h1>{escape(c["headline"])}</h1><p class="sub">{c["slogan"]}</p><p>{escape(c["description"])}</p>
<div class="actions">{download_link}<a class="button" href="{escape(repo, quote=True)}">{c["github"]}</a></div>
{"" if download else f'<p class="wait">{c["pending"]}</p>'}</div>
<figure><img src="{prefix}mouse.png" width="930" height="817" alt="{c["mouseAlt"]}"><figcaption>{c["caption"]}</figcaption></figure></section>
<section class="segment" id="features"><h2>{c["features"]}</h2><div class="features">{features}</div></section>
<section class="segment two" id="installation"><div><h2>{c["install"]}</h2><ol>{steps}</ol><h3>{c["requirements"]}</h3><p>{c["specs"]}</p></div>
<figure><img src="{prefix}keyboard.png" width="930" height="817" loading="lazy" alt="{c["keyAlt"]}"></figure></section>
<section class="segment two"><div><h2>{c["comparison"]}</h2><p>{c["compare"]}</p></div>
<div><h2>{c["privacy"]}</h2><p>{c["private"]}</p></div></section>
<section class="segment"><h2>{c["faq"]}</h2>{questions}</section></main>
<footer><a href="{SITE}">{c["credit"]}</a><a href="{DONATE}">{c["donate"]}</a><a href="{escape(repo + c["guidePath"], quote=True)}">{c["guide"]}</a><a href="{escape(repo + c["changesPath"], quote=True)}">{c["changes"]}</a><a href="{escape(repo, quote=True)}">GitHub</a></footer>
</body></html>
''', encoding="utf-8")

if base:
    (dist / "robots.txt").write_text(f"User-agent: *\nAllow: /\nSitemap: {base}sitemap.xml\n")
    (dist / "sitemap.xml").write_text('<?xml version="1.0" encoding="UTF-8"?>\n<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">' +
        "".join(f"<url><loc>{xml_escape(base + page)}</loc><lastmod>{date.today().isoformat()}</lastmod></url>" for page in ("", "pt-br/")) + "</urlset>\n")
else:
    (dist / "robots.txt").write_text("User-agent: *\nDisallow: /\n")
    (dist / "sitemap.xml").unlink(missing_ok=True)
