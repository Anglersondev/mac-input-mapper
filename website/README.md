# Static landing page

Run `python3 website/build.py` for a local English and Brazilian Portuguese preview. Serve `website/dist/` with `python3 -m http.server --directory website/dist`. The preview is marked noindex.

After the stable ZIP and public website exist, run:

```sh
python3 website/build.py --base-url "$PUBLIC_SITE_URL" --download-url "$STABLE_DOWNLOAD_URL" --repo-url "$PUBLIC_REPOSITORY_URL"
```

The command generates the canonical and alternate links, social metadata, SoftwareApplication JSON-LD, sitemap and robots policy for the confirmed URLs. Deploy only `website/dist`. Confirm both language URLs, download and sitemap return the expected response before adding the sitemap to Search Console.

## Publishing

The `Website` workflow builds the indexable pages for `https://anglersondev.github.io/mac-input-mapper/` with the latest release as the download, and deploys them to GitHub Pages on every change under `website/`. Enable it once in **Settings › Pages › Source: GitHub Actions**. Then add the site to Google Search Console and submit `sitemap.xml`.

## Português (Brasil)

Execute `python3 website/build.py` para a prévia local. Informe as URLs públicas confirmadas para gerar a versão indexável. Envie apenas `website/dist` ao servidor escolhido.
