# Asset Tools for Roblox Studio

Two independent Studio plugins built with strict Luau, React 17, and [StudioComponents](https://github.com/sircfenner/StudioComponents). Wally manages runtime dependencies, including `MaterialIcons = "nightcycle/material-icons@1.0.3"`, and the UI Labs development dependency. Folder, navigation, menu, and fallback asset icons use MaterialIcons sprite sheets and Studio theme colors.

Both widgets open from one shared **Asset Tools** plugin drawer/toolbar group. Previewer uses a Material cube + eye mark; Organizer uses a folder + tag mark. [Asphalt maintains their source SVGs and generated asset references](assets/README.md), with uploads owned by group **4181328**. The local launcher installs the images for the current Studio version. Before publishing plugins, run an authenticated cloud icon sync and commit its lockfile/generated module; local content references cannot be used on other machines.

- **Previewer** follows Explorer selection, expands services, Folders, and Configurations recursively into their children, arranges complete rows with an adaptive default target of 16 per page, and dispatches each instance to a class-specific renderer. Models, Tools, and Accessories stay intact; overlapping selections are deduplicated. Adding or removing children updates the previews. A selection inside CoreGui previews like any other.
- **Organizer** browses folders and asset files with thumbnails, defines a place-local metadata schema, filters assets by hierarchy, tags, and attributes, and applies undoable batch edits.

## Develop and install

For a ready-made test place, run `pwsh -File scripts/launch-demo.ps1`. It builds and checks the project, installs both local plugins (backing up changed existing versions), and opens `build/AssetToolsDemo.rbxl` in Studio. The demo includes your complete asset library at `ReplicatedStorage.lib`, a labelled gallery at `Workspace.AssetGallery`, an example Organizer schema, media/material fixtures, and the UI Labs development tree. Plugin builds are also embedded under `ServerStorage.PluginBuilds` for inspection.

The source library is vendored at `demo/assets/lib.rbxm`; the original file in `local-package` is not changed. Gallery copies are uniformly resized and positioned, while the imported library remains intact. Use `-SkipBuild` to reopen an existing build, `-NoOpen` to install without launching Studio, or `-PluginDirectory` / `-StudioPath` for a custom Studio installation. The launcher runs on Windows. Local plugins remain installed across places; opening an RBXL alone does not install or execute plugins. See `demo/README.txt` for the test walkthrough.

Install [Rokit](https://github.com/rojo-rbx/rokit), then run from this repository:

```powershell
rokit install
wally install
pwsh -File scripts/sync-icons.ps1 -Target studio
pwsh -File scripts/check.ps1
rojo serve default.project.json
```

Connect Rojo in Studio. The development tree appears at `ReplicatedStorage.AssetTools`. With the **UI Labs Studio plugin installed**, open the **Asset Tools** storybook. The Wally UI Labs package supplies story utilities; it does not install the Studio plugin itself.

The check command emits:

| File | Purpose |
| --- | --- |
| `build/AssetPreviewer.rbxm` | Standalone Previewer plugin |
| `build/AssetOrganizer.rbxm` | Standalone Organizer plugin |
| `build/development.rbxl` | Development place containing the complete source, dependencies, stories, and tests |
| `build/AssetToolsDemo.rbxl` | Interactive test place with the supplied asset library, labelled gallery, media fixtures, schema, and embedded plugin builds |

To install local plugin builds:

```powershell
rojo build previewer.project.json --plugin AssetPreviewer.rbxm
rojo build organizer.project.json --plugin AssetOrganizer.rbxm
```

Enable each plugin from the **Asset Tools** toolbar. Their stable widget IDs and `overridePreviousState=false` let Studio restore docking, size, and open/closed state across sessions. A widget that was closed last session is created on its first toolbar click, not at startup: Studio shows a restored floating widget for a moment while it is created, even when it is closed. Each plugin saves its open state in the `<widget ID>.Open` plugin setting to make that decision; the first start after this update still creates the widget once. Play-test DataModels create a widget only when you click its button. Closing a widget unmounts its UI and releases preview resources; the bridge is also stopped. Plugin settings remember background, Fit/Fill, autoplay, page limits, and Organizer's List/Grid preference.

## Preview behavior

| Selection | Renderer |
| --- | --- |
| Service, Folder, Configuration | Expand into previewable children; nested containers expand recursively. Scripts, remotes, bindables, cameras, and classes with only a details card are skipped unless directly selected |
| BasePart, Model, Accessory, Tool, SpecialMesh and other DataModelMesh classes | Sanitized clone in a WorldModel/ViewportFrame; drag with the left mouse button to orbit and scroll to zoom |
| Animation, KeyframeSequence, CurveAnimation | R15 animation when body joints match; otherwise an animated bone stand-in |
| Keyframe, Pose | Its authored pose hierarchy on the R15 rig or bone stand-in |
| Shirt, Pants | Template image in an ImageLabel, avoiding unreliable edit-mode clothing compositing |
| ShirtGraphic (T-shirt) | R15 mannequin, with an image fallback if avatar creation fails |
| MaterialVariant | Native variant on the teapot sample mesh for Organic and Regular patterns, enlarged to show two texture tiles |
| SurfaceAppearance, Decal, Texture | Teapot sample mesh, preserving PBR maps, tint, transparency, and texture tiling |
| Images with flipbook metadata | Animated sprite-sheet frames |
| ParticleEmitter | Animated 2D approximation with color/size/transparency sequences, velocity, acceleration, drag, rotation, and standard flipbook layouts |
| Beam | 2D ribbon approximation with attachment-based cubic curves, endpoint widths, color/transparency sequences, and scrolling textures |
| Trail | Animated 2D ribbon on a looping sample path, with attachment spacing, lifetime, width/color/transparency sequences, and textures |
| GuiObject or LayerCollector, including ImageLabel/ImageButton | GUI clone with child hierarchy preserved; root Visible/Enabled is forced true; scripts are removed |
| Sound | Continuous silent loudness visualization, exclusive audible playback, and elapsed/total track time |
| BoolValue; IntValue, NumberValue; constrained values | Green check or red cross; the number in large type; number with a min–max meter |
| StringValue | Quoted text, or the image when the text is a content URI (`rbxassetid://`, `rbxasset://`, `rbxthumb://`, or a Roblox asset URL) |
| Color3Value, BrickColorValue | Colour swatch with the hex code and RGB values or BrickColor name |
| Vector3Value, CFrameValue, RayValue | Arrow, axis triad, or ray on a 3D graph with X/Y/Z axes; the grid scales to the value and the caption gives the numbers |
| ObjectValue | The target's own preview with a link badge; a link-off card when `Value` is nil |
| Sky | Look-around sky box from the six face textures; drag to turn, scroll to zoom |
| Atmosphere, Clouds | Painted sky with the haze, glare, and colours, or the cloud cover and colour |
| ColorCorrectionEffect, ColorGradingEffect | A reference colour palette before and after the effect; the tonemapper preset name |
| BloomEffect, BlurEffect, DepthOfFieldEffect, SunRaysEffect | Glow samples, blurred text, a blur-by-distance chart, or sun rays |
| PointLight, SpotLight, SurfaceLight | Top-down light diagram with colour, range, and cone angle |
| Highlight | 2D outlined box with the fill and outline colours, half behind a wall to show `DepthMode` |
| SelectionBox, SelectionSphere, handle adornments | The adornment on a sample part, or its own shape, on a 3D graph |
| Explosion, ForceField | Blast radius with the joint-break radius and pressure; the shield shell |
| Fire, Smoke, Sparkles | Particle stand-in built from the effect's colours, size, and speed |
| Attachment, Bone | Axis triad in a ghost of the parent part |
| Motor6D, Weld, WeldConstraint, NoCollisionConstraint | The two parts as ghosts with the joint frames |
| Rope, Rod, Spring, Hinge, Prismatic, Cylindrical, BallSocket constraints | Schematic of the constraint with its limits; other constraints show a dashed link between two triads |
| VectorForce, LinearVelocity, AngularVelocity, Torque, AlignPosition, legacy Body movers | Direction arrow on a 3D graph with the magnitude |
| UIGradient, UIStroke, UICorner, UIPadding, UIScale, layouts, flex and size constraints, Path2D | The modifier applied to sample frames or text |
| SoundGroup, sound effects, AudioFader/Filter/Equalizer and other Audio effects | Volume meter, band gains, filter response, echo taps, compression curve, or modulation wave |
| BodyColors, Humanoid, CharacterMesh, HumanoidDescription | Coloured block figure; health bar and stats; mesh IDs; the described avatar (colours card if avatar creation fails) |
| FloatCurve, Vector3Curve, rotation curves | Curve chart of the keys |
| LocalizationTable, Team, ProximityPrompt, ClickDetector, DragDetector, Dialog, DialogChoice | Entry rows, team colour, the prompt as shown in game, activation ring, or speech bubbles |
| Script, LocalScript, ModuleScript | First lines of the source with line numbers (direct selection only) |
| RemoteEvent, RemoteFunction, BindableEvent, BindableFunction | Client/server or script-to-script arrows (direct selection only) |
| Camera | View frustum with the field of view (direct selection only) |
| Other classes | Details card when directly selected: class icon, class name, child/tag/attribute counts, and attribute values |

Beam and Trail previews show the effect even when its source `Enabled` is false, without changing the source. Missing attachments use sample endpoints/spacing; Beams read existing attachment and Bone frames live. Trails use circular sample motion with up to four seconds of history, honoring `MinLength` and `MaxLength`. Texture Wrap/Static/Stretch, `TextureLength`, and Beam `TextureSpeed` are approximated with up to 32 texture repetitions and 64 path segments per tile. Play/pause freezes motion and texture scrolling, including in thumbnails. These are flat, camera-facing previews; lighting, additive blending, `FaceCamera`, and depth offsets are not simulated. Select the Beam or Trail itself to preview it; geometry previews do not composite embedded effects.

The interface follows Studio's theme live through StudioComponents. Previewer fills the widget with previews and shows pagination only when there are multiple pages. Hover the viewer to reveal the top-right **⋯** button for a dismissible options drawer: **Studio**, **Dark**, or **Light** backgrounds, **Fit/Fill**, autoplay, page limits, and place lighting. Fit shows the whole asset; Fill enlarges it to cover the preview and crops overflow. GUI canvases retain their proportions, image sheets use fit/crop, and 3D previews adjust camera framing. Changing Fit/Fill preserves playback. Every page, including the last, uses complete rows without empty slots. The layout chooses the closest-to-square cells among grids that fit the visible count exactly; rectangular cells take priority over an incomplete row. Prime counts such as seven use one full row or column according to the panel proportions. Animated tiles have translucent play/pause icons over the content, visible on hover or while paused; audio controls stay visible. Tile headers and informational footers are hidden; loading and error messages overlay the preview when needed. Only the visible page mounts renderers. Selected-source edits are debounced; descendant property watching is capped at 1,000 nodes per tile. Larger assets can be refreshed by reselecting them.

Page size adapts to the widget area at roughly 100 pixels per square slot, within the minimum and maximum configured in the options drawer. Previewer defaults to 1–16 items and supports limits up to 64; existing saved limits are respected. Assets auto-play by default; turn off **Auto-play assets** to start new selections/pages paused, then use the overlaid controls to start them manually. Sound analysis continues silently with autoplay off. The settings persist across Studio sessions. Camera framing solves the horizontal and vertical frustum constraints using visible part bounding-box corners, excludes invisible helper parts, and leaves a small border. Animated rigs use a sampled motion envelope to keep the camera stable.

An orbit drag continues when the pointer leaves its tile and ends when the button is released anywhere in the widget. Studio does not report a release outside the widget, so the drag ends when the pointer returns. Cloning does not change the original asset. Non-Archivable selections report an error; Roblox may omit non-Archivable descendants. Scripts and embedded sounds are stripped from cloned geometry/GUI. Downloaded animations still require asset access. Failed previews show a broken-image icon in both the viewer and Explorer thumbnails; loading thumbnails keep their class icon. A class with no visual preview shows a details card instead. Error details remain available below the full preview.

Animations load through [AnimationClipProvider](https://create.roblox.com/docs/reference/engine/classes/AnimationClipProvider) and sample KeyframeSequence poses or CurveAnimation position/rotation curves. A custom solver positions anchored R15 parts from joint offsets and sampled transforms; playback does not depend on a live Humanoid or Animator. When no R15 body joints match, a colored bone-and-joint stand-in shows the animation hierarchy and movement. Channel paths distinguish repeated bone names on separate branches. If the selected clip is inside its original rig Model, available Bone/Motor6D rest offsets are used; without those offsets, the stand-in is schematic rather than a reconstruction of the original mesh. Facial channels are not rendered. Local clips, individual Keyframes, and Poses can be selected without uploading them; a lone Keyframe or Pose displays its weighted static pose hierarchy. R15 mannequins are created through Roblox's avatar service.

Audio is cloned into the plugin widget, detached from the source SoundGroup, and capped at 50% audible volume (zero-volume sources use 50% for preview). Every visible sound loops continuously for analysis, with zero output volume while paused or not selected for listening. The first visible sound auto-plays audibly unless disabled in settings; clicking another sound transfers audible playback to it. Play always restarts that sound at zero; Pause mutes it while its visualization continues. The graph accumulates peak [PlaybackLoudness](https://create.roblox.com/docs/reference/engine/classes/Sound/PlaybackLoudness) samples across track time and retains them over loops and play/pause, making sounds easier to distinguish. It fills as the sound plays and is not a precomputed waveform or frequency spectrum. All playback stops on unmount. Loading failures remain visible; private audio still requires access in the current Studio session. Track length appears after loading. Organizer's sound thumbnails remain silent icons; opening the selected asset preview uses its autoplay preference.

MaterialVariant previews register uniquely named, non-archivable clones under MaterialService, as required by [Roblox's material API](https://create.roblox.com/docs/reference/engine/classes/MaterialVariant), and remove them on unmount. Preview internals are excluded from selection expansion and Organizer queries; original materials and global material overrides are untouched. Surface and material samples use a teapot mesh (`rbxassetid://430920848`) sized 5.038 × 2.488 × 3.081 studs. One download is shared by every tile. A material sample is scaled uniformly, from 1× to 16×, until its longest side spans two tiles of the variant's `StudsPerTile`. If the teapot cannot be downloaded, Studio's bundled AssetImporter mesh, then a bundled sphere, stand in, and the download is tried again after 30 seconds. If no mesh loads, a material uses a sphere (Organic) or cube (Regular) and other surfaces show their color/texture image. Decal samples face the camera initially; texture tiling and offsets remain intact. PBR previews include a reflection sky even when the place has none.

### Lighting and FX limitations

Place matching approximates ambient light, sun direction, brightness, and color shift; a Sky clone supplies viewport reflections. Roblox's [ViewportFrame limitations](https://create.roblox.com/docs/reference/engine/classes/ViewportFrame) still apply: no scene shadows or post-processing, and some materials differ from Workspace. This is not a pixel-identical scene render.

Particle FX use an explicitly labelled 2D approximation because native emitters do not render in ViewportFrames. The approximation is capped at 128 sprites per tile, emits even for disabled emitters, and uses the X/Y projection of motion. It does not reproduce emitter shapes, world collisions, Z motion, lighting/occlusion, beam/trail effects, or all envelope/flipbook behaviors. Select an emitter inside a model to view its FX. Fire, Smoke, and Sparkles play through the same approximation with a stand-in emitter.

Diagram previews (values, lighting and post-processing, highlights, constraints, UI modifiers, audio effects, and the details card) are drawn from the instance's properties. They are schematics, not engine renders: a Highlight is a flat outlined box, post-processing effects show a reference palette or chart, constraints with unassigned attachments use sample endpoints, and light diagrams show range and angle but not real falloff. The sky box maps each face texture to a wall, without the sun, moon, stars, or atmosphere. ColorGradingEffect shows only its preset name. A card redraws when its source changes; it does not follow later changes to other instances it reads, such as an ObjectValue's target or a constraint's attachments.

For sprite sheets, set these numeric attributes on the selected image instance:

| Attribute | Meaning | Default |
| --- | --- | --- |
| `Preview_FlipbookColumns` | Enables flipbook mode; number of columns | 1 |
| `Preview_FlipbookRows` | Rows in the sheet | 1 |
| `Preview_FrameWidth` | Pixel width of one frame | 256 |
| `Preview_FrameHeight` | Pixel height of one frame | 256 |
| `Preview_FPS` | Playback rate | 24 |

ParticleEmitter flipbooks use their native layout/mode properties. `Preview_TextureSize` specifies square sheet dimensions when different from the 1024-pixel default.

### Add a renderer

Add a strict module under `src/Preview`, then register it in `Registry.luau`. A renderer has `id`, `label`, `supports(instance)`, and `mount(context)` functions, typed by `Shared.Types.Renderer`. Registering after initialization inserts before the fallback; an explicit priority can override a broader renderer. Set `direct = true` for a class that should preview only when selected directly, not when a container expands.

`context.host` is a disposable Frame. Use `context.onCleanup` for every instance, connection, and track. Register cleanup before yielding; check `context.isAlive()` after async work. `context.options.playing`, `scaleMode`, and background update without remounting, so pause and framing changes preserve playback position. `context.palette` provides live theme colors for native renderer visuals. Send status/errors through `context.report`. Add a UI Labs story and a dispatch assertion in `tests/studio/Core.spec.luau`.

For a diagram preview, add a plan to the matching family module (`Values`, `Environment`, `Adornments`, `Mechanics`, `Interface`, `AudioFx`, `Characters`, or `Data`) instead of a new renderer. A plan returns `draw(board)` for a 2D card or `scene()` for a 3D model, plus an optional caption. `Draw` has the 2D helpers for the 200×200 card canvas (text, lines, arrows, meters, charts, icons); `Gizmo` has the 3D helpers (lines, arrows, axes, grids, arcs); `Sketch` mounts the plan and fits it to the tile. Plans build instances only, so they run in Lune. Add the class to `tests/studio/SketchFixtures.luau`; `Sketches.spec` then builds its card or scene at both sizes, and `SketchesRuntime.spec` mounts it in Studio. Add any new icon name to `Draw.Icons` so `tests/run.luau` checks it against the icon package.

## Organizer

1. Open the **☰ drawer → Tag and attribute schema** and create tags or attributes. Every definition requires a description. Existing names from the current scope are offered in dropdowns; new definitions can still be typed.
2. Numbers require finite inclusive minimum/maximum bounds; enums require an explicit list of allowed strings; booleans accept exactly `true` and `false`. Freeform string attributes are deliberately excluded.
3. Start at the place root and click a service folder, then click Folders or Configurations to open the next layer. Back, Forward, Up, and clickable breadcrumbs navigate between locations. **Menu → Filters and scope** also offers a canonical path field with **Open location**, and **Open selected folder or containing folder** for Studio's current selection. Folder-view rows show names and asset types; search/filter results also show the instance's `GetFullName()`, derived from its current hierarchy, never stored as an attribute.
4. Toggle tag chips at the foot of the list, or choose tags and an attribute/value from the drawer dropdowns. Tag filters require every selected tag; attribute filtering preserves the value's type (`false`, `"false"`, `0`, and `"0"` are different values).
5. Click an asset file to select it while keeping the list visible. Open **Menu → Selected instances** for its preview and metadata editor. Add/remove managed tags or set an attribute on the current Explorer selection, up to 200 targets per batch.

The ordinary folder view shows only immediate children, with folders first. Empty services, Folders, and Configurations are hidden, including branches containing only other empty folders. Services (direct children of the DataModel) are represented internally as virtual Folder records; the actual services are never cloned, renamed, or replaced. They are navigation targets only and cannot be selected as assets, annotated, or submitted for MCP preview/classification. Models, Tools, and other non-container instances are files; their internal descendants do not appear as separate browser entries.

Click **Grid** beside the search box to show larger previews with wrapped instance names underneath; click **List** to return to rows. The choice persists across sessions and is also available under **Menu → View and playback settings**. Full paths appear only in search/filter results. Click the footer's **items/page** button to open settings: disable **Automatic page size** and enter an exact count from 1–200. List and Grid counts are saved independently. Automatic Grid pages load 3× the previous fitted count, bounded by the configured minimum/maximum (8–100 by default). Automatic List pages retain the fitted count. Every page fits the available area without an inner scrollbar: increasing the count shrinks icons/cards, and Grid uses square cells with at least four columns, adding more columns as needed to fit the page. Search results keep the same square shape, with names and paths inside each cell. Labels wrap beneath Grid icons and scale down as needed. Resizing changes automatic page counts or fits the chosen fixed count; page-count changes retain the page containing the previous first item.

Explorer excludes scripts (including ModuleScripts), value objects, remotes, bindables, cameras, Terrain, and package metadata. These objects, private preview data, and empty folder branches do not make a containing folder visible. Folders with only those contents disappear from browsing, search, tag counts, and suggestions. Models and other asset files remain atomic; assets without a visual preview are still listed, with a class icon or initial as their thumbnail. This browsing filter does not change direct metadata API queries or modify place instances.

Typing in search or enabling a tag/attribute filter searches recursively through the current location's folders. Search covers names, classes, and full paths. Opening a new location clears those filters. Thumbnails mount only for visible file rows, are released on scrolling away, and do not intercept row selection or scrolling. Sounds use a MaterialIcons glyph; other classes reuse the shared preview renderers, including the diagram previews.

The footer shows the 12 most populous tags under the current folder, sorted by instance count, plus any other active tag filters. Scroll the chip strip horizontally for more. Counts and dropdown suggestions include the folder's browsable contents recursively before search, filters, and pagination; services and file internals do not contribute metadata. Filters can use existing metadata without a schema definition; edits still require described tags and bounded attributes. The drawer also contains schema editing, MCP controls, and proposal review.

CoreGui and its entire subtree are excluded from Organizer results, counts, and suggestions, including explicit scopes inside CoreGui. Previewer is not affected: select an instance in CoreGui to preview it. Direct metadata/preview/edit requests against that subtree are rejected. A user-created Folder named `CoreGui` is unaffected.

The schema is JSON in `ServerStorage.AssetToolsSchema` (StringValue, version 1), saved with the place. Values are native instance attributes; tags are native CollectionService tags. No external database is needed. Existing tags and attributes outside the edited fields are preserved. Schemas do not automatically migrate existing values when definitions change.

Edits validate the full batch first, record a Studio undo operation, and roll back on write failure. Studio Undo/Redo and opening the drawer refresh the list. Use **Refresh instances and suggestions** in the drawer after changes made elsewhere, including Team Create changes. The query engine traverses the current hierarchy in sorted order and yields in batches; it does not maintain a stale index. The UI page size adapts within the configured limits; the API allows up to 200.

Paths use `game/Service/Folder/Name`, with percent-escaped segments, rather than executable Luau expressions. Dots, slashes, percent signs, and Unicode names round-trip safely. Duplicate sibling names are rejected as ambiguous, and affected query entries are counted and skipped. Rename duplicate siblings before using them as query scopes or annotation targets. Renames/moves are reflected on the next query. Corrupt or newer schema versions are reported and never silently overwritten.

## Studio MCP integration

Organizer includes an **opt-in adapter for the existing Studio MCP server**, not a second MCP server or an embedded vision model. Click **Enable Studio MCP bridge** under **☰ → Filters and scope** while the Organizer widget is open. This creates a non-Archivable `BindableFunction` at `ServerStorage.AssetToolsMCP` and removes it when disabled/unloaded.

A client with Studio's `execute_luau` tool can invoke the adapter:

```lua
local HttpService = game:GetService("HttpService")
local bridge = game:GetService("ServerStorage"):FindFirstChild("AssetToolsMCP")
assert(bridge and bridge:IsA("BindableFunction"), "Enable the Organizer MCP bridge")
return bridge:Invoke(HttpService:JSONEncode({ action = "schema" }))
```

The JSON response is `{ok=true,result=...}` or `{ok=false,error=...}`. Requests are limited to 256 KiB.

| Action | Input | Output / behavior |
| --- | --- | --- |
| `schema` | No additional fields | Versioned definitions, descriptions, and bounds |
| `query` | `scope`; optional `search`, `className`, `tags`, `attributes`, `offset`, `limit`, `browse`, `recursive` | `records`, total count, ambiguous-path count, scope `catalog` of tag counts and observed attribute values |
| `preview` | `path` | Opens that asset in Organizer's selection drawer; returns its metadata |
| `capture` | `path` | Stages the asset's renderer on a temporary, viewport-filling BillboardGui; returns metadata and a capture session (`id`, `status`, `renderer`, `message`, viewport dimensions, `expiresIn`) |
| `captureStatus` | `id` | Returns `loading`, `ready`, `error`, `expired`, or `finished`, plus the current message and viewport dimensions |
| `finishCapture` | `id` | Removes that session's temporary part, GUI, clones, connections, and renderer resources; safe to repeat for the same session |
| `propose` | `annotations = [{path,tags,attributes}, ...]` | Validates and queues a batch for review without applying it |

Queries default to recursive instance search, excluding service objects. Set `browse=true, recursive=false` for a direct-child directory listing; `browse=true, recursive=true` searches through nested directory containers without descending into files. Both browser modes omit completely empty directory branches. Records include `kind` (`folder` or `asset`), `selectable`, and `sourceClassName`; service navigation records use `className="Folder"` with `selectable=false`. CoreGui remains excluded in every mode.

For example, a proposal body is:

```json
{
  "action": "propose",
  "annotations": [
    {"path": "game/Workspace/Assets/Rock", "tags": ["Nature"], "attributes": {"Complexity": 2}}
  ]
}
```

A vision-capable MCP client can read the schema, query candidate paths, capture a preview, and propose classifications. `preview` opens the dock widget; for Studio MCP's viewport-only screenshot tool, use this sequence:

1. Invoke `{action="capture", path="game/..."}` and save `result.capture.id`.
2. Invoke `{action="captureStatus", id=id}` until `result.status` is `ready`. Stop on `error`, `expired`, or `finished`; `message` explains loading failures. Loading includes renderer setup, asset preloading, and layout settling.
3. Call Studio MCP `screen_capture` with the same Studio ID and a capture ID, **without camera position/look-at overrides**.
4. Always invoke `{action="finishCapture", id=id}` in the MCP client's `finally`/cleanup path, including when the screenshot fails.

The screenshot tool returns the image; the plugin action itself returns JSON metadata. The plugin cannot invoke the external MCP screenshot tool, so staging and cleanup are separate actions. Only one capture can be active per bridge. Sessions expire after 120 seconds from creation and also clean up when the bridge/widget closes, its endpoint is destroyed, or the edit session/camera/source is lost. Unknown or stale IDs cannot remove a newer session. The latest completed session remains queryable until another capture starts.

Capture reuses the class-specific preview renderer with a dark background, Fit framing, paused playback, and muted audio. A non-Archivable, non-collidable part follows the camera without modifying it. Its width and height match the camera frustum at the capture distance; the BillboardGui uses those stud dimensions and tracks viewport/FOV changes. The GUI is parented to CoreGui with the part as its `Adornee`, since parenting directly under the part can leave ViewportFrames blank. `AlwaysOnTop=false` keeps it in the world render pass captured by Studio MCP. All temporary objects are excluded from Organizer queries. World occlusion and scene post-processing can affect this GUI; existing preview-renderer limitations still apply.

The BillboardGui → Studio MCP screenshot → cleanup flow was verified in Studio with an HD birch tree. Engine-only regression checks are in `tests/studio/Capture.spec.luau`; run that module in edit mode alongside the core/preview tests. It checks viewport coverage across camera FOV modes and cleanup after failure, timeout, shutdown, and stale-ID requests.

Review lists every proposed tag and value before **Apply proposals**. It revalidates against the latest schema, verifies the same instances still occupy the proposed paths, and applies one undoable batch. Dismiss clears the batch. Only one batch can be pending. There is no arbitrary-code or direct-apply action in the adapter.

## UI Labs

**Explorer fitted pages** provides a 210-asset fixture and a configurable page count for resizing and density checks. **Plugin icons** previews both Asphalt compositions against either Studio theme.

**Beams, trails, and particles** includes curved Beam and moving Trail previews with texture, curve, and lifetime controls. The demo place also includes `FX_Beam` and `FX_Trail` in `ReplicatedStorage.PreviewExamples`.

Stories include **Full stack**, **Previewer**, **Organizer**, **Organizer drawer**, **Asset thumbnails**, **Material icons**, **Popular tag chips**, **Preview card**, **Preview menu**, **Images, audio, and R15**, **GUI mounting**, **Bone stand-in**, **Classic clothing**, **Schema editor**, **Metadata editor**, and **Core controls**. Every story has a light/dark theme control. Previewer controls cover Folder and Configuration selection, a single preview, and an empty selection. Organizer stories include List/Grid views, nested Folders/Configurations, a Model file, navigation, thumbnail visibility, filters, metadata/schema drawers, and dropdowns. Full stack shares selection between both screens. Media controls accept image, animation, and sound IDs and include a local animation clip. GUI mounting covers hidden roots, disabled screens, and Fit/Fill; Previewer includes tall/wide panel controls. Bone stand-in covers non-R15 motion and single Keyframes. Classic clothing accepts Shirt/Pants templates and a T-shirt image. The fixture hierarchy is isolated from the actual place, and its edits do not use Studio's undo history.

Production Rojo projects exclude DevPackages, this project's stories/tests, and dependency-supplied story files. Artifact tests enforce that separation. Only the development project includes UI Labs.

## CI/CD

`ci.yml` installs Wally packages, checks the committed lockfile, runs strict Luau analysis and formatting, runs core and publishing-tool tests, builds both plugins and the UI Labs development place, and checks production contents.

`publish.yml` runs that validation first and publishes its exact artifacts on a `v*` tag or a manual dispatch (Previewer, Organizer, or both). Configure the GitHub environment **roblox-production** with:

| Setting | Type | Meaning |
| --- | --- | --- |
| `ROBLOX_OPEN_CLOUD_API_KEY` | Secret | API key for the publishing creator and execution universe |
| `PREVIEWER_PLUGIN_ID` | Variable | Existing Previewer plugin asset ID |
| `ORGANIZER_PLUGIN_ID` | Variable | Existing Organizer plugin asset ID |
| `ROBLOX_CREATOR_ID` | Variable | Owning user or group ID |
| `ROBLOX_CREATOR_TYPE` | Variable | `User` or `Group` |
| `PUBLISH_UNIVERSE_ID` | Variable | Dedicated publishing experience universe ID |
| `PUBLISH_PLACE_ID` | Variable | Published place within that experience |

Create each plugin once in Studio to obtain its ID. Use a dedicated empty publishing place owned by the creator. Enable the appropriate Open Cloud Luau execution read/write permissions and asset write permissions for that creator; see [API scopes](https://create.roblox.com/docs/cloud/reference/scopes). Configure environment protection if releases should require approval.

Publishing uploads the RBXM as a binary input, runs [Open Cloud Luau execution](https://create.roblox.com/docs/cloud/reference/features/luau-execution), deserializes the plugin, and calls `AssetService:CreateAssetVersionAsync` with `Enum.AssetType.Plugin`. It does not run the plugin, save the publishing place, or use an account cookie. This follows the route used by [Rojo's plugin release workflow](https://github.com/rojo-rbx/rojo/blob/master/.lune/upload-plugin.luau).

Both selected artifacts/configurations are preflighted before publishing either. A publish is not atomic across two asset IDs; if the second fails, inspect the task/version logs before retrying. Task creation is never retried automatically. A successful response must contain the expected plugin ID and new version. Timeouts and ambiguous results fail the workflow rather than claiming success.

With the variables set locally, `python scripts/publish.py previewer --dry-run` validates configuration and the built artifact without network access. **No plugin has been published by this implementation; real IDs, credentials, and a live publishing run are still required.**

## Verification status

Local checks cover strict typing of application code, stories, Studio tests, plugin entrypoints, and the cloud publishing script; formatting; core behavior in Lune using Roblox instances; publishing-client unit tests; and all three builds. The core test module can also be run in Studio:

```lua
print(require(game.ReplicatedStorage.AssetTools.Tests["Core.spec"])())
print(require(game.ReplicatedStorage.AssetTools.Tests["Ribbons.spec"])())
print(require(game.ReplicatedStorage.AssetTools.Tests["RibbonsRuntime.spec"])())
print(require(game.ReplicatedStorage.AssetTools.Tests["Sketches.spec"])())
print(require(game.ReplicatedStorage.AssetTools.Tests["SketchesRuntime.spec"])())
```

Beam/Trail validation includes 28 geometry/selection assertions in Lune and 24 engine-only assertions in Studio using detached GUI fixtures, covering pause/resume, resize/Fit/Fill, texture modes, source preservation, and teardown. The effects story provides visual smoke testing; the detached runtime tests do not verify rendered pixels. Lune service adapters do not simulate Studio rendering or ChangeHistoryService.

Diagram previews are covered in Lune by `Sketches.spec`: every class in `SketchFixtures.luau` must resolve to its renderer and build a non-empty card (full size and thumbnail) or scene, with further checks on value formatting, graph scaling, sky wall placement, colour correction, highlight depth order, constraint limits, filter responses, and container expansion rules. `tests/run.luau` also checks each icon name against the icon package. `SketchesRuntime.spec` is engine-only: it mounts each diagram renderer on a detached host and checks cleanup. It has not been run in Studio yet, and no diagram preview has been checked visually in Studio: Lune cannot load the icon sheet, class icons, text measurement, or ViewportFrame rendering.
