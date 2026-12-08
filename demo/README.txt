ASSET TOOLS DEMO

Run scripts/launch-demo.ps1 from PowerShell. It builds the place, installs
AssetPreviewer.rbxm and AssetOrganizer.rbxm into your Studio local Plugins
folder, then opens build/AssetToolsDemo.rbxl in Roblox Studio.

Plugin installation is separate from the place file. Opening this place
alone does not grant its scripts plugin permissions. Use the launcher once,
or install both build/Asset*.rbxm files into Studio's local Plugins folder.
Existing versions of these two files are backed up in build/plugin-backups.
The plugins remain installed for other Studio places until you remove them.

TEST IN EDIT MODE (no Play button required):
1. Open Asset Previewer and Asset Organizer from Plugins > Asset Tools.
2. Select an asset in Workspace.AssetGallery; drag/scroll its 3D preview.
3. Select AssetGallery or a category folder to preview its children; nested
   Folders and Configurations expand recursively, while Models stay intact.
   Scripts and remotes are skipped inside containers; select one directly
   to see its card. Details_PathfindingModifier in PreviewExamples shows
   the details card used for classes with no visual preview.
4. Hover the viewer and open the top-right ellipsis menu for automatic page
   limits, autoplay, background, Fit/Fill, and lighting. Pagination appears only when
   more than one page is needed. Switch the Studio theme; adjust Lighting.
5. In Organizer, open Workspace > AssetGallery > a category folder. Services,
   Folders, and Configurations navigate like directories; asset files have
   small previews. Use Back, Forward, Up, and the breadcrumbs to navigate.
6. Toggle the popular DemoAsset or Geometry chips at the foot of the list.
   Search and filters include subfolders. In the drawer, choose Category and
   vegetation from the dropdowns. Opening another folder clears the filters.
7. Select some assets, open Selected instances in the drawer, choose
   Reviewed = true, apply, and test Studio Undo/Redo. CoreGui is excluded from Organizer only.
8. Select items in ReplicatedStorage.PreviewExamples for images, FX,
   animation, GUI, audio, and diagram previews. Value_Bool, Value_Vector3,
   Value_Color3, and Value_String show their values at a glance;
   Value_ObjectLink shows its target with a link badge. Lighting_Sky is a
   look-around sky box (drag to turn, scroll to zoom). Effect_Highlight,
   Lighting_ColorCorrection, Constraint_Spring, GUI_Gradient, and
   Audio_Equalizer are drawn as diagrams. Effect_LegacyFire plays as particles.
9. GUI_Label is hidden and GUI_DisabledScreen is disabled in the source;
   both should appear in the viewer. Compare Fit/Fill on these rectangular UIs.
10. Select Animation_LocalR15Wave to test the custom solver with a local clip.
    Select all three Audio examples: only the first should be audible, while
    all three build loudness graphs. The overlaid pause icon mutes a sound;
    its graph keeps running. Play restarts at zero and transfers audible output.
11. Resize the previewer tall/narrow or wide/short with several assets selected
    to check that every row is complete, including on the last page. Cell
    proportions adapt to fill the page; test 7, 10, and 14 selections. Normal dock
    sizes target sixteen items per page; settings can raise or lower the limits.
12. Select Animation_BoneStandIn for a non-R15 animation, or
    Keyframe_StandalonePose or Pose_StandaloneBranch for authored static poses.
13. Select Clothing_TShirt to preview a graphic on R15. Set ShirtTemplate or
    PantsTemplate on the other clothing fixtures to view their template images.
14. Click Grid beside Organizer's search box for previews with wrapped labels
    underneath; click List to return to rows. Grid's automatic page size is
    three times its previous fitted count, subject to the saved limits.
    Click the footer items/page button, disable Automatic page size, and set
    an exact count (1-200). List and Grid counts are saved independently.
    Increase the count and resize the dock: the icons/cards shrink so the
    complete page fits without scrolling. Search results also fit their paths.
    Grid cells stay square, with at least four columns, including narrow docks.
    UI Labs includes Explorer fitted pages and Plugin icons stories.
15. Material_OrganicSphere, Material_RegularCube, SurfaceAppearance_Mesh,
    Decal_Sparkles, and Texture_TiledMesh all show on the teapot sample mesh;
    hold the left mouse button and drag to orbit them.
16. Effect_LegacyFire and the other diagram examples have small previews in
    Organizer. Hidden_NonAssetsOnly and the Value_ examples are excluded from
    Organizer: code, values, and empty subfolders do not count as folder assets.

ReplicatedStorage.lib preserves all supplied library assets, names, tags,
attributes, meshes, and textures. Workspace.AssetGallery contains separate
display copies, uniformly resized and positioned on labelled stands.

The flipbook fixture demonstrates crop stepping using the built-in sparkle
image. Replace Image with a real 4x4 sprite sheet and set frame dimensions
for a meaningful animation. The R15 example uses Roblox's default idle ID;
asset loading still depends on your Studio session's network/permissions.

ServerStorage.PluginBuilds contains the two packaged plugins for inspection
or manual Save as Local Plugin. They do not run from ServerStorage.
ServerStorage.AssetToolsSchema contains a described, bounded example schema.
ReplicatedStorage.AssetTools contains the original UI Labs development tree.

The Studio MCP adapter is opt-in. Enable it inside Organizer, then use its
schema/query/preview/propose requests as documented in the repository README.
