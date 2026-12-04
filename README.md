# Card Box Maker

Make a 3D-printable two-part box for a deck of cards: a base tray with finger notches, and a slide-over lid that clicks shut on snap ridges. Pick a game (10,000+ card sizes), optionally add a name pressed into the lid, and export the base and lid STLs as one zip.

**Use it:** https://thegmarlow.github.io/card-box-maker/

Everything runs in your browser: OpenSCAD compiled to WebAssembly renders the model, so there is no server.

## Printing

Designed for PLA with a 0.4 mm nozzle. The STLs are already turned the right way up (base floor-down, lid top-down), and no supports are needed. The box leaves 0.5 mm per side around the cards, plus adjustable **Headroom** above the deck as a percentage of its height. 8% is a good default; worn cards stack thicker, so a worn deck may need more. A to-scale diagram under the model shows the room on each side. Snap and lid fit values are set in `card_box.scad`.

## Files

| File | What it is |
|---|---|
| `index.html` | The app: game search, 3D preview, export |
| `worker.js` | Runs OpenSCAD (WebAssembly) for one part |
| `card_box.scad` | The parametric model; also opens in desktop OpenSCAD |
| `catalog.json` | Card sizes and counts per game |
| `make_catalog.py` | Rebuilds `catalog.json` from the Sleeve Kings sheet's CSV export |
| `fonts/` | Liberation Sans Bold for the lid text |

Run locally with `python -m http.server 8765` and open http://localhost:8765 (the page can't be opened as a plain file).

## License

GPL-3.0-or-later, see `LICENSE`. The bundled font keeps its own license (SIL OFL 1.1).

## Credits

- Card sizes and counts: [Sleeve Kings](https://sleevekings.com) sleeve guide. Printings vary, so measure a card if the fit matters.
- [OpenSCAD](https://openscad.org) (GPL-2.0) via [openscad-wasm-prebuilt](https://www.npmjs.com/package/openscad-wasm-prebuilt), [three.js](https://threejs.org) (MIT), [fflate](https://github.com/101arrowz/fflate) (MIT).
- Liberation Sans font: SIL Open Font License 1.1, see `fonts/LICENSE-Liberation.txt`.
