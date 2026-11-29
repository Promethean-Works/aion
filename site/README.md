# Aion website

A static site (plain HTML and CSS, no build step, no dependencies). Open `index.html`, or serve the folder:

```bash
cd site && python3 -m http.server 8422
```

`.github/workflows/pages.yml` publishes it to GitHub Pages (https://promethean-works.github.io/aion/) on every push to `main` that touches `site/`. Keep screenshots in `assets/` in step with the app. The placeholder copy is marked `TODO`.

The Promethean Works site (`Promethean-Works/website`) lists Aion in its Projects section and links here; update both when the name, tagline or screenshot changes.
