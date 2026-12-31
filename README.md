# CozyEpubReader3D (Godot 4.3 Android — GitHub Actions)

A 3D realistic EPUB / TXT / MD / HTML book reader rendered with Vulkan Mobile, built automatically into an Android APK via GitHub Actions (no PC required).

## Features Included
- **Built-in EPUB & Text Parser (`epub_parser.gd`)**: Reads local `.epub` archives (`ZIPReader` + `container.xml` + `OPF` spine + HTML cleanup + entity decoding + auto Arabic RTL detection), `.txt`, `.md`, and `.html`.
- **High-Polygon 3D Book (`book_system.gd`)**: Curved open-book arch shader, 64x20 page flip mesh with corner peel based on touch position, flip-velocity motion blur, spine AO shading, dynamic left/right paper stacks, leather hardcover, brass corner guards, embossed title, silk ribbon bookmark.
- **Outdoor Realistic Meadow (`environment_builder.gd`)**: Rolling vertex-colored meadow terrain, 26 branching 3D trees with wind-swaying alpha leaf clusters & backlight translucency, 1,300+ swaying grass tufts, wildflowers, mossy stones, weathered oak plank garden table, bench, overhead moving dappled canopy shadows, atmospheric haze, ACES tonemapping, glow, fake GI bounce lights, `ReflectionProbe`, pollen motes & drifting leaves.
- **Lively Tabletop Props (`book_props.gd`)**: Smooth procedural lathe hollow porcelain cup, saucer, espresso crema with reflections, dual-layer rising steam, antique brass fountain pen, reflective reading glasses, cork coaster, companion pocketbook, fallen leaves.
- **Post-FX & Color Grading (`post_fx.gd`)**: Screen-space vignette, warm nostalgic film grading, subtle grain, and camera rotational motion blur.
- **Procedural Audio (`audio_synth.gd`)**: Serene stereo wind gusts + tactile paper page-flip foley + soft leather cover thud.
- **360° Controls & UI (`main.gd`)**: Full 360° orbit camera, 2-finger pinch zoom, `A-` / `A+` + slider text size, chapter menu, view presets, Sunny Day / Golden Hour / Misty Morning moods, Graphics & Audio toggles.

## Note on Ray Tracing on Android Mobile Vulkan
Godot 4.3's Android `mobile` Vulkan renderer does not support hardware ray tracing / SDFGI natively on mobile GPUs. This project delivers a comparable realistic look safely at smooth mobile FPS using `ReflectionProbe` + Sky IBL + 4-split 4096 directional shadows + dappled moving canopy light + fake GI bounce fill lights + ACES color grading + glow/bloom + atmospheric haze + PBR albedo/normal/roughness maps.

## How to Upload to GitHub & Build the APK (Phone Only)
1. Create a **new empty repository** on GitHub.
2. Unzip `CozyEpubReader3D-GitHub.zip` on your phone.
3. Upload all root files (`project.godot`, `export_presets.cfg`, `icon.svg`, `main.tscn`, `main.gd`, `textures.gd`, `environment_builder.gd`, `book_props.gd`, `book_system.gd`, `epub_parser.gd`, `post_fx.gd`, `audio_synth.gd`, `sample_book.json`, `README.md`) into the repository root.
4. **Important for Android browsers:** File managers often hide folders starting with a dot (`.github`). If `.github/workflows/build.yml` does not upload automatically, tap **Add file → Create new file** on GitHub, type `.github/workflows/build.yml` as the file name, paste the contents of `build.yml`, and commit.
5. Open the **Actions** tab → select **Build CozyEpubReader3D APK** → wait ~3–4 minutes → download **`CozyEpubReader3D-APK`**, unzip, and install `CozyEpubReader3D.apk`!

## Android Storage Note
When tapping **Open Book** on Android 11+, if the `Download` folder appears empty, open **Settings → Apps → CozyEpubReader3D → Permissions** and enable **Files / All files access**.
