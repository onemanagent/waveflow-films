# waveflow-films

Draws Waveflow's 3D films. Waveflow starts the **Render** workflow with a job; GitHub's machines draw the film in parts, join them and send the video back.

- `films/waveflow3d/main.blood`: one program with four templates (`planet`, `showroom`, `swarm`, `reveal`), 5 seconds, 24 fps, no sound. Written in [Blood](https://github.com/anomalyco/blood) for [Bloodshot](https://github.com/anomalyco/bloodshot) (MIT), pinned to commit `5010e684`.
- `scripts/job.py`: the only values a job may have. The app's list is `src/core/film3d.ts` in the Waveflow module; keep both the same.
- `scripts/clean_logo.py`: turns any SVG into plain filled shapes.
- `scripts/build.sh`: builds the program once and packs it with its libraries. The result is cached until the film or the build changes.
- `scripts/draw.sh`, `scripts/clean.py`, `scripts/join.sh`: draw a range of frames, clean each one with [Open Image Denoise](https://github.com/RenderKit/oidn) (Apache-2.0), join the parts. A draft is 640x360; a final is 1920x1080 in 12 parts.

## A job

```json
{"template":"planet","material":"rock","color":"#ff4f00","back":"#10121a","amount":50,"aspect":"16:9","quality":"draft"}
```

Run it by hand from Actions > Render. Without `callback` it uses the test shape in `films/waveflow3d/logo.svg` and leaves the video as the artifact `film`.

With `callback` (an https address) and `token`, the workflow sends the header `x-waveflow-job: <token>` to:

| Request | When |
|---|---|
| `GET <callback>/logo` | at the start |
| `POST <callback>/progress` `{part, done, total}` | while it draws. A 404 stops the drawing |
| `PUT <callback>/poster`, then `PUT <callback>/video` | when it is ready |
| `POST <callback>/failed` `{message}` | when it can't be drawn |

The token works for one job only, and it also encrypts the logo and the film while they travel between machines (`scripts/seal.sh`), because the files and logs of a public repository can be read by anyone. The job values are in the logs. This repository holds no keys and no logos, and films written by other people must never run here with one.

## Tests

`pip install picosvg==0.23.0 && python3 -m unittest discover -s tests`. A pull request also draws a small film.
