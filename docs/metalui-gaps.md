# MetalUI gaps hit by MetalCreator

MetalUI's design agent reads this file (MetalUI item C7). Each entry gives a concrete use case:
which button or gesture, which coordinates, what we do in the meantime.

## Summary (M7, 2026-10-09)

Every gap in this file, the MetalUI item that owns it and where it stands, checked against MetalUI master `2155f1e`
and its branches (the PERF-b row alone was re-checked against `e85cb07a` when C14 slice 1 was adopted).
A gap marked fixed and adopted no longer has a stopgap in MetalCreator; its entry below keeps the use case and the
stopgap as they were. The sections below keep each gap's full use case.

| Gap | What | MetalUI item | Status |
|---|---|---|---|
| 1–5 | Scroll wheel, pinch/rotate, middle and right drags, tap location, cursor and drag modifiers | C7 | ✅ fixed (c62d6ba), adopted by the viewport and the graph panel |
| M4-a | An element's size (`onGeometryChange`), focus on click | C9 | ✅ size: fixed by C9 (`onGeometryChange`, KF-J) and adopted (plan `2026-10-12-adopt-c15`): `ViewportView` records the viewport's size from its layout (`AppWindowTests.theViewportLearnsTheWindowsSizeFromItsLayout`, `aResizedWindowResizesTheViewport`, `aDocumentLoadedIntoTheWindowLearnsTheSizeToo`, `ViewSizeObservationTests`); the draw-time record and `observedViewSize` are gone. Focus on click: C9's key regions are adopted for the graph canvas (M5-b, M5-g); the viewport's pointer veto stays (M5-b); its press-resigns-focus hook (`releaseTextFocus`) is gone, `AppWindowRoot` resigns on a press (CT-a, MetalUI C24) |
| M4-b | Opaque helper inside a builder `for`; redraw labels during a camera animation (`TimelineView`) | C9 | 🔄 half fixed: C9 is on MetalUI master and has `TimelineView(.animation)` (api-overview, "Animation"), not adopted: the labels are still hidden while the camera animates (S5-c); the opaque-helper half is not re-checked, the viewport's label loops are still written inline |
| M5-a | `Slider` `onEditingChanged` | C10 | ✅ fixed (2155f1e), adopted (Adopt C10) |
| M5-b | Hover- or region-scoped key bindings | C9 | ✅ fixed by C9 (`feat/key-focus`: `hoverKeyRegion`, `onKeyPress`), adopted for the graph canvas (Comments typing plan); the viewport still runs its pointer veto (M4-a) |
| M5-c | Materials and blur | C10 | ✅ fixed (2155f1e) as a flat tint, adopted by decision (the glass kept the theme's tint); the backdrop blur came with C21 and is adopted (C10-a) |
| M5-d | Gradients | C10 | ✅ fixed (2155f1e), adopted (Adopt C10) |
| M5-e | Modifiers on a press | C7 | ✅ fixed (c62d6ba), adopted |
| M5-f | Canvas scroll and pinch | C7 | ✅ fixed (c62d6ba), adopted |
| M5-g | A press elsewhere ends text editing | C9 | ✅ fixed by C9 (`feat/key-focus`: a key region clears a field's focus on a press), adopted for the graph canvas (Comments typing plan); a press outside every region now resigns too, since the app's root is a resign region (CT-a, MetalUI C24): `AppModel.releaseTextFocus` is gone |
| M5-h | ↑/↓ in a focused single-line field | C9 | ✅ fixed by C9 (`onKeyPress(keys:)` on the field), not adopted: the palette's ↑/↓ stay a keymap action (`PaletteMove`) until the palette is moved onto it |
| M5-i | Keyframe animation | C10 | ✅ fixed (2155f1e), adopted (Adopt C10) |
| M5-j | `ProgressView` | C10 | ✅ fixed (2155f1e), adopted (Adopt C10) |
| M6-a | Window title and edited marker | C8 | ✅ fixed (MetalUI 70e9389, PR #61), adopted (plan `2026-10-09-adopt-c8`) |
| M6-b | Close and quit veto | C8 | ✅ fixed (MetalUI 70e9389, PR #61), adopted (plan `2026-10-09-adopt-c8`) |
| M6-c | Full-size content view | C8, C22 | ✅ fixed (MetalUI 70e9389, PR #61), adopted (plan `2026-10-12-adopt-c22`, with C8-a): the window opens with `windowStyle: AppLayout.windowStyle` (`.hiddenTitleBar`), pending human check AS-5, the live test of the drag |
| M6-d | Open-document events | C8 | ✅ fixed (MetalUI 70e9389, PR #61), adopted (plan `2026-10-09-adopt-c8`) |
| C8-a | Window drag region for a hidden title bar under a gesture-carrying view | C22 | ✅ fixed (MetalUI 930db4a, PR #70: `WindowDragGesture`), adopted (plan `2026-10-12-adopt-c22`), pending human check AS-5: `WindowDragHandle` marks the top bar's empty space and the strip above it (`WindowDragWindowTests`, `SketchWindowDragWindowTests`, `TitleBarClearanceWindowTests`); the real AppKit drag is unproven live (MetalUI's WD1–WD7) |
| M6-e | Public headless test window | item 8 (test harness) | ✅ fixed (MetalUI 280d706, PR #65: `MetalUITesting`), adopted in the test targets (plan `2026-10-12-adopt-test-harness`): `AppWindow` opens the app's real root in a `TestWindow` (`AppWindowTests`), and the observable key routing is pinned by the window tests (`ViewportKeyRoutingWindowTests`, `EditMenuRoutingWindowTests`, `PaletteKeyRoutingWindowTests`), while the canvas hover veto and the `Panel` key context stay pinned only by mapping tests (`AppInputTests`); MetalCreator had no platform fake of its own to replace; the harness's one limit for this app (no `MetalView` draw, so no window size) is gone: the size and the panel's frame come from `onGeometryChange` (M4-a, EP-a) |
| M6-f | `ColorPicker` | C10 | ✅ fixed (2155f1e), adopted (Themes Task 11) |
| M6 resize cursor | Column/row resize cursor | C7 | ✅ fixed (c62d6ba), adopted |
| VI-a | A dropped gesture's end | C16 | ✅ fixed (MetalUI a720fba, PR #67: `.onCancelled` on Drag/Magnify/Rotate gestures; a synthesized `.cancelled` scroll when the window stops being key), adopted (plan `2026-10-12-adopt-c16`): the viewport's three button drags and pinch, the canvas's press, middle pan and pinch, the library row's drag and the panel's resize edge end through it (`ViewportCancelWindowTests`, `CanvasCancelWindowTests`, `PointerCancelTests`); the lost-pinch guesses are gone. A primary drag whose release was lost ends at the next press, through VI-b's fix (MetalUI C26); a plain move still doesn't end it (VI-c) |
| VI-b | A press that continues a gesture arena fails a drag that had reported, without `onCancelled` | C26 | ✅ fixed (MetalUI ff8a1ea4, PR #72: a primary press that finds the arena still pressing is a lost release, so that arena is abandoned through `cancel()` and a fresh arena forms; `press(… continuing: true)` also cancels a reported drag it fails), ✅ adopted (plan `2026-10-12-adopt-c26`): the three stopgaps are gone (the same-button branch of `ViewportModel.beginDragIfNeeded`, the primary half of the drag-ending line in `click(at:)`, `EditorModel.ensurePress`'s drop) and window tests show the viewport's orbit, a handle edit's end and the canvas's move and box ending at the press (`ContinuingPressCancelWindowTests`, `ViewportCancelWindowTests`) |
| VI-c | A lost primary release is not cancelled by the pointer's next plain move, only by the next press | none (MetalUI ruling `GC-C`; SwiftUI behaves the same) | ➖ accepted divergence, found by the C26 adoption (plan `2026-10-12-adopt-c26`); not sent; no stopgap; pinned by `ContinuingPressCancelWindowTests.aPlainMoveDoesntEndALostPrimaryDragOnlyTheNextPressDoes` |
| GI-a | Modifiers on a tap | C16 (with S5-a) | ✅ fixed (MetalUI a720fba: `SpatialTapGesture.Value.modifiers`), adopted (plan `2026-10-12-adopt-c16`): the viewport's click passes its tap's modifiers (`ViewportModifiersWindowTests.aCommandClickReachesTheToolWithCommandAndAPlainOneWithout`); the graph canvas needs nothing, since its one zero-distance drag already carries them and must stay a drag |
| GI-b | Wheel latching (`CI-AD`) | C16 | ✅ fixed (MetalUI a720fba: a scroll latches to the element under its `.began`, momentum included; synthesized `.cancelled` on key loss), adopted (plan `2026-10-12-adopt-c16`) with no code to remove (the entry's stopgap was none): `ScrollLatchWindowTests` pins the canvas's glide staying on the canvas, the viewport's staying off it and key loss mid-glide; human check C16-1 |
| PERF-a | Shadow re-rasterized and re-blurred every frame its content moves | C13 | ✅ fixed (MetalUI ebcf3c7, PR #63), adopted with no code change; idle re-measure pending |
| PERF-b | Every observed change rebuilds, lays out and paints the whole window | C14 | 🔄 partly fixed (MetalUI e85cb07a, C14 slice 1), adopted: unchanged canvas views skip their content getter; build, prepaint and paint still run whole (C14-b queued); timing re-take owed; measured by M7 (below) |
| PERF-c | A memoized (`.equatable()`) component keeps the `@Observable` objects it read alive after its window or `renderFrame` is released (a strong cycle through the observation's `onChange`) | MetalUI L1 (PR #95, 01631221) | ✅ fixed in MetalUI L1 (PR #95, 01631221); found by the preview sweep (entry "Found by the preview sweep") |

| PERF-b | Every observed change rebuilds, lays out and paints the whole window | C14 | 🔄 partly fixed (MetalUI e85cb07a, C14 slice 1), adopted: unchanged canvas views skip their content getter; C14b-2 (MetalUI b50a1902, record §110) also skips the build recursion of an unchanged occurrence, grafts its layout nodes and replays its prepaint and paint, adopted (`CanvasContentSkipWindowTests` counts grafts); `CanvasLayers` itself still rebuilds; C14-c (MetalUI 41a2180f, PR #96, record §120) adopted: `BoxSelectionView` reads `@Environment(ThemeStore)` and is `.equatable()`; C14b-3 (MetalUI 711ab9c4, PR #100, record §121) adopted: reading control state is no longer a write, so an `.equatable()` subtree holding an unfocused field, unscrolled scroll view, unmoved List or unchanged `.onDemand` GPUSurface stays replay/graft eligible; the panels are `.equatable()` (C14-d); **C14-d adopted (MetalUI 99b21a1c, PR #104, 2026-10-20):** the `.equatable()` Component is the retention unit (already the case for every canvas view), and `DocumentModel` now holds the pan state apart from `dock` and `showsLibrary` so a pan skips `GraphPanelBody` (counters in docs/verification/performance.md, "C14-d adopted"); the warm pan's element requests (1409) did not move; **C14-i adopted (MetalUI 195ff2c8, 2026-10-21):** an affine change of the render effect above an `.equatable()` occurrence replays and grafts instead of refusing (`effectNotTranslation` is gone; the refusal names are now flattensChanged, namedSpaceNote, prepaintContextChanged, effectScopeChanged), and `@FocusState` under `.equatable()` is memoized; the warm zoom's element requests fell from 1857 to 192 (median, two identical runs; pinned by `aSteadyWarmZoomOfFiftyNodesGraftsAndNeverRedoes`), pan 192, fillet 770-818, orbit 130 / 131 unchanged; **C14-j adopted (MetalUI PR #120, b1c1269f; xp-3):** an `.equatable()` occurrence whose value changes costs one miss, not a refusal of every row below it (the warm fillet drag's per-frame `retainedMisses` are pinned in `WarmWorkPinTests`); **C14-k/l adopted (PR #126, ff0db06e):** moves cost one miss; drag transaction out of the retained key; fillet drag misses unchanged at 9/14 (median/max; the 187 colorScheme trace lines were a one-time window-start burst, C14-m closed with pins only); timing re-take owed; measured by M7 (below) |
| EP-a | Element frame in window coordinates, hover coordinate space, window size | C15 | ✅ fixed (MetalUI 0abce86, PR #66: `CoordinateSpace.named`, `onGeometryChange` with `.global`/`.named`, `onContinuousHover(coordinateSpace:)`, `\.windowSize`), adopted (plan `2026-10-12-adopt-c15`): the graph panel measures itself (`PanelPlacementTests.theEditorIsToldWhereItsCanvasIs`, `aGrownWindowRebuildsTheCanvasWithWhatItUncovers`, `hidingThePanelClearsThePlacementAndShowingItBringsItBack`, `aNewDocumentIsPlacedToo`) and the palette opens at the canvas's `.global` hover (`PaletteOverlayWindowTests.itOpensWithItsTopLeftCornerAtThePointerWhateverTheViewportHasDrawn`, `FloatingPaletteTests`) |
| EP-b | Chrome-less point-anchored popover that closes on an outside press | C15 | ✅ fixed (MetalUI 0abce86, PR #66: `.anchoredOverlay(isPresented:at:in:anchor:content:)`), adopted (plan `2026-10-12-adopt-c15`): `SearchPaletteOverlay` is an `anchoredOverlay`, and the stopgap's known limits are pinned fixed (`PaletteOverlayWindowTests.aPressIntoATextFieldClosesItAndTheFieldGetsFocus`, `aRightClickThatOpensAContextMenuClosesItAndTheMenuStillOpens`, `aScrollOverItDoesNotReachTheCanvasOrTheViewport`, `itFlipsLeftAtTheRightEdgeAndUpAtTheBottom`) |
| P-a | Third-party notices | C17 | ✅ fixed (67a579e), adopted |
| LF-a | A clip inside an `offset` or uniform `scaleEffect` | C18 | ✅ fixed (0b400b4) |
| LF-b | A clip inside nested flattening effects (LF-a's regression) | C19 | ✅ fixed (9ad2254) |
| TH-a | Menu content can't be evaluated outside MetalUI | none yet (with M6-e) | ✅ fixed (MetalUI 280d706, `MenuEvaluation`, `TestApp.menuBar`), adopted (plan `2026-10-12-adopt-test-harness`): `ThemeMenuEvaluationTests` |
| S5-a | Modifiers on a hover (and a tap, GI-a) | C16 (with GI-a) | ✅ fixed (MetalUI a720fba: `.onModifierKeysChanged(mask:initial:_:)`, also while the pointer is still and on key loss), adopted (plan `2026-10-12-adopt-c16`): `ViewportView` watches ⌘, `ViewportModel.modifiersChanged(_:)` replays the tool's hover with it (`ViewportTool.pointerMoved(to:modifiers:projector:)`), and the sketch editor's rubber band and glyphs drop inference while ⌘ is held, with no mouse move (`InferenceGlyphTests`, `ViewportModifiersWindowTests`); human check C16-2 |
| S5-b | No click count on a drag's value (canvas double click) | C16 (with GI-a) | ✅ fixed (MetalUI a720fba: `DragGesture.Value.clickCount`), adopted (plan `2026-10-12-adopt-c16`): `EditorModel` pairs a click counted 1 and one counted 2 on one target; its own 0.4 s / 4 pt timer, `RecentClick` and the injectable `now` are gone, and the user's double-click speed decides (`DoubleClickTests`, `CanvasDoubleClickWindowTests`); human check C16-3 |
| S5-c | A `MetalView` draw can't draw text (world-anchored labels), and a text's size can't be asked | C23 | ✅ measuring fixed by C23 and adopted; ➖ `drawText` deferred by MetalUI to C14's close-out (GT-F), labels stay views (see entry) |
| M7-a | `ForEach` identity is an id's description | C20 | ✅ fixed by C20 (MetalUI master 5f35df6: identity by `Hashable` equality); nothing to adopt, the canvas's `\.id.rawValue` keys stay correct |
| M7-b | No warm headless frame for measuring | none yet (with M6-e) | ✅ fixed (MetalUI 280d706, `TestWindow` warm frames and `FrameWork`), adopted for work counts (plan `2026-10-12-adopt-test-harness`): `WarmFrameTests`; the release benchmarks (`Bench`) still report cold-frame milliseconds until they are moved onto it |
| C10-a | No backdrop blur behind a material | C21 (was C10-c) | ✅ fixed by C21 (MetalUI master d6a815c: a material blurs what MetalUI drew beneath it, GPU surfaces included; divergences 245 to 248), adopted (plan `2026-10-12-adopt-c21.md`): every glass panel is a material under the theme's tint (`GlassStyle`); human checks C21 pending |
| C21-a | A `Material`'s tint opacity can't be read, so a theme's tint can't be sized against it | C27 | ✅ fixed by C27 (MetalUI master 848ee029, PR #76, record §101: `Material.tint(in:)`, ruling `MT-B`), adopted (plan `2026-10-13-adopt-c27.md`): `GlassThickness.materialOpacity(isDark:)` reads it; the copied `LK-L` table is gone and `GlassMaterialTableTests` with it, `GlassMaterialOpacityTests` checks the read against the drawn backdrop; MetalUI human check MT-3 covers the solve |
| C21-b | Reduce Transparency is neither readable by an app nor honoured by materials | C27 | ✅ fixed by C27 (MetalUI master 848ee029, PR #76, record §101: `EnvironmentValues.accessibilityReduceTransparency`, materials draw an opaque grey with no blur, divergence 315; `TestWindow.setReduceTransparency`), adopted (plan `2026-10-13-adopt-c27.md`): the glass panels and chips read it and the theme's tint goes opaque with MetalUI's grey (`GlassReduceTransparencyWindowTests`); C21-5 runs on a real system |
| CM-a | `TextEditor` has no commit key (⌘↩ or `onSubmit`) | C9 | ✅ fixed by C9 (KF-Z/KF-AA: ⌘↩ is no editing key of a `TextEditor`, so an `onKeyPress` for it commits), adopted by the inspector's note box and the canvas editor (Comments typing plan) |
| CT-a | A press outside every key region resigns no focus, and nothing asks it to without taking over key routing | C24 | ✅ fixed (MetalUI 0fb2ea6e, PR #74, record §98, rulings RF-A…RF-I: `.resignsFocusOnPress(_ isEnabled: Bool = true)`, an opt-in container modifier: a primary press inside it resigns a focused field and routes no key by hover), ✅ adopted (plan `2026-10-13-adopt-c24`): `AppWindowRoot` (and `GraphPanelPreview`'s root) carry it; the viewport's `releaseTextFocus` hook is gone; a press on inert chrome ends a canvas edit and commits a typed inspector value (`CanvasResignOnPressWindowTests`, `InspectorFieldResignWindowTests`) |
| CT-b | No way to set a text field's selection or caret (a field focused from code opens with its caret at the start) | C25 | ✅ fixed by C25 (MetalUI master 3fce05f: `TextField(_:text:selection:)` and `TextEditor(_:text:selection:)` over `Binding<TextSelection?>`; divergences 265, 266), adopted (plan `2026-10-12-adopt-c25.md`): a frame's title opens with all of it selected and a note with the caret at its end (`CommentEdit.selection`); human checks C25 pending |
| CT-c | The canvas typing's key, focus and press routing can't be driven from a test (the C9-dependent behaviour is pinned only by human checks CT-1..CT-9) | M6-e (public headless `Window` with `simulateInput`) | ✅ fixed (MetalUI 280d706), adopted (plan `2026-10-12-adopt-test-harness`): `CanvasNoteTypingWindowTests`, `CanvasTitleTypingWindowTests`, `CanvasTypingKeysWindowTests`, `CanvasTypingFocusWindowTests`, `CanvasTypingUndoWindowTests`; CT-1..CT-11 keep only their visual and machine-specific parts |
| CT-d | The test harness can't drive an input method, so a field's composing (marked text) next to a selection write has no automated test | C28 | ✅ fixed by C28 (MetalUI master f6f865c1, PR #75, record §102: `TestWindow.setMarkedText`, `commitMarkedText`, `cancelMarkedText`; divergences 325 and 326), adopted (plan `2026-10-13-adopt-c28.md`): `CanvasTypingCompositionWindowTests`, `InspectorFieldCompositionWindowTests`; ⌘Z after a selection write is documented and pinned; C25-3 keeps only the feel |
| XP-G3 | Custom chrome or a hidden title bar on SDL (divergence 276) | MetalUI S1 (in progress, record §112, `CW-`) | ✅ fixed by MetalUI S1 (master `ceca59f6`, record §112, `CW-`), adopted (branch `xp-adopt-s1`): the window is borderless on SDL, MetalUI draws minimise, zoom and close, `TopBar` clears `titleBarInsets` at both ends, Close reaches `AppModel.closeRequested()`. **But the drag regions are not published while a real (gesture-taking) viewport is behind the bar: see XP-G11, which bites at xp-3** (human checks XP-11..XP-14) |
| XP-G11 | A window-drag handle above a full-window pointer-taking view gets no SDL drag region (S1, divergence 426) | MetalUI S1b (PR #87, ruling CW-V) | ✅ fixed by MetalUI S1b (PR #87, master `a4ebe288`, ruling CW-V), adopted (branch `xp-adopt-s1b`, CI pin `a4ebe288`): a hitbox carves a `WindowDragGesture` handle only if it ranks strictly above the handle's own hitbox (layer, registration index), and the title band has no element of its own: every blocker carves it except a backdrop (a blocker as wide as the window that reaches below the band), which MetalCreator's full-window viewport is. Buttons, fields and taps in the bar still carve (divergence 426). Divergence 425 is amended: a window-wide pointer-taking view behind the bar loses its presses inside the band to the drag; nothing in MetalCreator relies on a viewport press there. `SDLChromeWindowTests` no longer pins it: the band and the bar's regions are asserted on macOS with the real viewport |
| XP-G4 | Grey pixels and EXIF orientation from PNG/JPEG without ImageIO | MetalUI S2 (record §113, `IB-`, PR #84) | ✅ fixed by MetalUI S2 (master `dea698ca`), adopted (branch `adopt-s2`): `GreyImageDecoder` decodes through `DecodedImage(data:format: .rgba)` on every platform, so the Image Field works on Linux and Windows; ImageIO is gone from `Sources`, and so are `GreyImageDecoder+ImageIO.swift`, `ImageProblem.platformUnsupported` and its sentence. Left open at MetalUI: XP-G10 (a header-only read) |
| XP-G5 | Open-document events on SDL (divergence 176) | answered | ✅ adopted by xp-2 (desktop entry, MIME type, icon, tarball and AppImage, `register-mcgraph.ps1`, several command-line documents; `DesktopEntryTests`); ✅ answered by MetalUI (`Platform.onOpenURLs` → `.onOpenURL`; command-line files via `app.open(…)` after the first window; `.desktop` `Exec=… %F` + `MimeType=`); xp-2's (packaging), not adopted in xp-1. **Single instance (MetalUI S7, PR #99, CI pin `4d91f27f`, branch `s7-adopt`):** a second launch on Linux and Windows forwards its document to the running instance and exits (`SDLPlatform.launchingSingleInstance`, id `AppBundleInfo.identifier`; the smoke test stays offscreen and claims nothing), human check XP-15 |
| XP-G6 | `ContentType` filtering by extension (divergence 129) | answered | ✅ answered and already in use: every `ContentType` the file panels use declares `filenameExtensions` (`ContentType+MetalCreator`, `+Images`, `+Theme`), pinned by `ContentTypeTests`; nothing to change for xp-1 |
| XP-G7 | Clipboard types beyond text (graph fragments) | MetalUI S3 (queued) | 🔄 queued at MetalUI. Nothing to do in xp-1: MetalCreator's graph-fragment clipboard is in memory (`NodeClipboard`) and never reaches the system pasteboard on any platform; a system clipboard (marked JSON text now, S3's custom types later) is a feature of its own |
| XP-G8 | Hand and zoom cursor fallbacks | MetalUI S4 (record §116, `IC-A`…`IC-I`, master `565abe67`) | ✅ fixed by MetalUI S4, adopted (branch `adopt-s9-s8-s4`): S4 ships `.pointerStyle(.image(_:hotSpot:))` but no art, and SDL's hand and zoom statics stay system cursors, so the one hand the app uses (the closed hand while a drag pans) is drawn in code (`GrabCursor`, `HandArt` in `CreatorStyle`) and used on Linux and Windows; macOS keeps `.grabActive` (human check XP-8) |
| XP-G9 | `SDLPlatform(hiddenWindows:offscreenRenderers:)` is `@_spi(Checks)` | MetalUI S8 (record §116, `IC-J`…`IC-M`, master `565abe67`) | ✅ fixed by MetalUI S8, adopted (branch `adopt-s9-s8-s4`, CI pin `b15e038c`): `makeApp` opens `SDLPlatform(options: .headless)` and `main.swift` imports `MetalUISDL` as plain public API; no SPI is left in the app |
| XP-G10 | A header-only read of a picture's size and orientation (before any pixel is decoded) | MetalUI S9 (record §117, `IH-`, master `d3ebfa18`) | ✅ fixed by MetalUI S9, adopted (branch `adopt-s9-s8-s4`, CI pin `b15e038c`): `GreyImageDecoder.inspect` reads format, stored size and orientation with `ImageInfo(data:)` and `ImageHeader` is gone. One part stayed: `ImageInfo` answers `nil` for a GIF or TIFF as for garbage, so the "picture type we refuse" sentence needs `OtherPictureSignature` (XP-G12) |
| XP-G12 | `ImageInfo` cannot tell a recognised-but-unsupported picture format from a non-picture | MetalUI image sniff (record 130, `IS-`, master `05bb9a31`) | ✅ fixed by MetalUI `05bb9a31`, adopted (branch `adopt-fh`, CI pin `1bdead8d`): `ImageInfo.sniffedFormat(of:)` and `(ofFile:)` name the format from the first 18 bytes (`ImageFileFormat`: `.png`, `.jpeg`, `.gif`, `.tiff`, `.bmp`, `.webp`, `.heif`, `.avif`, `.unknown`; never traps). `GreyImageDecoder.inspect` maps a PNG or JPEG sniff with no `ImageInfo` to `.undecodable` (damaged), `.unknown` to `.undecodable` (not a picture), any other named format to `.unsupportedType`; `OtherPictureSignature` and its test are gone. One difference: a BMP is named only with a known DIB header size (12, 40, 52, 56, 64, 108, 124), so a bare `BM` prefix is `.unknown` now |
| XP-G13 | No way to set SDL's application id (Wayland app_id / X11 WM_CLASS) to match the .desktop entry's StartupWMClass | MetalUI XP-G13 (record 132, `AP-`, master `b39d68d6`) | ✅ fixed by MetalUI `b39d68d6`, adopted with no code change (branch `adopt-fh`, CI pin `1bdead8d`): `SDLPlatform.Options.applicationID` defaults to the id of `launchingSingleInstance(id:)`, and `main.swift` already launches with `AppBundleInfo.identifier` (`com.metalcreator.MetalCreator`, pinned by `AppBundleInfoTests`), which is what the planned `.desktop` `StartupWMClass` will use. The xp-2 track (packaging) and human check XP-16 confirm it on a real desktop |
| XP-G1 | App access to SDL_GPU through `GPUSurface`, a shader build path for apps, MSAA resolve, depth targets, instanced draws, storage buffers, mipmapped r8 textures, texture readback | MetalUI S5 and S6 (`MetalUISDLGPU`, master `34491ff4` and later; record §114, rulings `GA-`) | ✅ answered, and used by xp-3 (plan `2026-10-21-xp-3-sdl-gpu-viewport.md`): every item exists in the typed layer and the viewport draws with them. What it still lacked was XP-G14 to XP-G20, answered by S11 and S12 below |
| XP-G2 | Portable compute (SDL GPU compute) for 7c's implicit engine | MetalUI S5 (`SDLGPUComputePipeline`, `submitBatch`, append buffers) | ✅ answered (MetalUI S5); used by xp-c with XP-G25 |
| XP-G14 | A synchronous readback of a texture outside a draw (the ID pass the viewport picks from) | MetalUI S11 (record §137, ruling `GB-F`, master `11dca65e`) | ✅ fixed by MetalUI S11 (in the pin `5f03ab7b`): `SDLGPUFence.waitBlocking()` and `SDLGPUDevice.downloadSynchronously(_:region:) -> [UInt8]?`, legal on the main actor outside a draw. xp-3's click uses them once it can also submit its ID pass without `await` (XP-G22); meanwhile a hover answers from the latest landed buffer and a click waits for its own, asynchronously (user decision U4, hybrid) |
| XP-G15 | `setViewport` and `setScissor` on a render pass | MetalUI S11 (ruling `GB-B`, `11dca65e`) | ✅ fixed by MetalUI S11: `SDLGPURenderPass.setViewport(x:y:width:height:minDepth:maxDepth:) -> Bool` and `setScissor(x:y:width:height:) -> Bool` (`@discardableResult`, target pixels from the top left, the scissor clamped to the target); used by xp-3 task 10 (the view cube and the triad) |
| XP-G16 | A colour write mask on a graphics pipeline | MetalUI S11 (ruling `GB-C`, `11dca65e`) | ✅ fixed by MetalUI S11: `SDLGPUGraphicsPipelineDescription(…, writesColor: false)`; used by xp-3 task 11 (the ghosts' depth-only prepass) |
| XP-G17 | `SDLGPUTextureFormat.r32Float` | MetalUI S11 (ruling `GB-D`, `11dca65e`) | ✅ fixed by MetalUI S11: `.r32Float` (4 bytes a texel; linear sampling is optional hardware, so xp-3 samples it with a nearest sampler and blends in the shader); used by xp-3 task 12 (the field slice), commit see git log |
| XP-G18 | Anisotropic filtering on `SDLGPUSamplerDescription` | MetalUI S11 (ruling `GB-E`, `11dca65e`) | ✅ fixed by MetalUI S11: `SDLGPUSamplerDescription(…, maxAnisotropy:)` (1 is off, capped at 16: `effectiveMaxAnisotropy`); used by xp-3 task 10 at 8 for the cube's face names |
| XP-G19 | The reason `makeGraphicsPipeline` refused | MetalUI S11 (ruling `GB-G`, `11dca65e`) | ✅ fixed by MetalUI S11: `SDLGPUDevice.compileGraphicsPipeline(_:) throws -> SDLGPUGraphicsPipeline` throws an `SDLGPUError` naming the stage that failed with SDL's text (and `lastPipelineFailure` records what `makeGraphicsPipeline` refused); xp-3's `SDLViewportPipelines` puts it in `ViewportRenderError.deviceRefused`, so `gpuFailureMessage` says why. No raw `SDL_GetError()` |
| XP-G20 | A build-time path for an app's SDL_GPU shaders: a plugin or a documented, pinned SDL_shadercross for CI | MetalUI S12 (record §138, rulings `BS-`, master `d995f4b4`) | ✅ fixed by MetalUI S12: the executable `MetalUICompileShaders` and the command plugin `CompileShaders` (`swift package --allow-writing-to-package-directory compile-shaders`) replace `compile-app-shaders.py`, which is deleted; shadercross is found by `--shadercross`, `METALUI_SHADERCROSS`, then `PATH`; `SDLGPUShaderLibrary` opens a directory with `SOURCE.sha256` or a reflection `.json` (`BS-E`), and `init(directory:verifyingSources:)` still refuses a stale marker; the pin `1ff05bec…` is documented in `docs/packaging.md` §4a. ➖ The published shadercross (item 2) was declined (ruling `BS-H`), so xp-3 keeps its Docker stage, `scripts/shadercross.env` and `scripts/install-shadercross.ps1`; `scripts/build-shaders.sh` and `.ps1` run `MetalUICompileShaders` |
| XP-G22 | A render batch submitted without `await`, so a click can render its own ID pass and wait for it (Metal's `waitUntilCompleted` picking) | MetalUI PR #122 (`1c53976d`) | ✅ fixed by MetalUI PR #122, 1c53976d, adopted by xp-3 task 7 step 6: `SDLGPUDevice.submitBatchSynchronously(_:) throws -> SDLGPUFence` records and submits on the submit worker and returns once submitted; `SDLViewportPicker.pickWhenReady` renders the click's ID pass with it, `waitBlocking()`s and `downloadSynchronously`s, so a click is exact and immediate on SDL as on Metal (the asynchronous waiting-click path and its 250 ms retry wait are gone). `METALUI_COMMIT` was `1c53976d` (now `ff0db06e`, C14-k/l) |
| XP-G23 | The SDL_GPU adapter's name, and whether it is a software rasterizer | MetalUI (SDL GPU layer; `feat/sdl-gpu-device-info`) | ✅ fixed by MetalUI `81b57417` (PR #130), adopted by xp-c task 13 (`limits` are SDL_GPU's guaranteed floors; the edge table stays at 2^25 slots) |
| XP-G24 | SDL_GPU compute limits: largest storage buffer binding, most thread groups | MetalUI (SDL GPU layer; `feat/sdl-gpu-device-info`) | ✅ fixed by MetalUI `81b57417` (PR #130), adopted by xp-c task 13 (`limits` are SDL_GPU's guaranteed floors; the edge table stays at 2^25 slots) |
| XP-G25 | A run-time HLSL compute compiler (SDL_shadercross's library, DXC) and compute pipelines from bytes | MetalUI (SDL GPU layer; `feat/sdl-gpu-runtime-shaders`) | ✅ fixed by MetalUI `722f0cd6` (PR #131, record 151), adopted by xp-c task 11 |
| XP-G26 | The run-time compiler's lookup tries `../lib` of the executable, not `lib/` beside it | MetalUI (`RuntimeLibraryLocator`, XP-G25) | ✅ fixed by MetalUI `f1c422e5` (PR #132): the lookup also tries `<exe>/lib` (order: explicit path, `METALUI_SHADERCROSS_LIB`, `<exe>`, `<exe>/lib`, `<exe>/../lib`, `METALUI_SHADERCROSS`'s sibling `lib`, loader path) with the dependents preloaded by full path, so the tarball's and the AppImage's `lib/` needs no variable; pinned by xp-c task 11 |
| XP-G27 | Run-time HLSL compilation only under MetalUI's `SDL` trait | MetalUI (`MetalUISDLGPU`, XP-G25) | ✅ adopted 2026-10-29 (MetalUI `abc2bf46`, PR #146): `MetalUIShaderRuntime` (`RuntimeShaderCompiler`, `.msl` target) is a macOS-only dependency of `CreatorImplicitTests`; where the library loads, the Mac's tests compile the generated HLSL to MSL at run time and run it on `MSLComputeBackend`, else they keep the offline kernels |
| XP-G28 | A fragment cbuffer the compiler drops as unused silently shifts the uniform slots after it | MetalUI XP-G36 (`MetalUISDLGPU`, `compileGraphicsPipeline` / shader reflection; PR #173, rulings UB-A to UB-H, record 182) | ✅ fixed by MetalUI XP-G36 (`71e46462`, PR #173), adopted: pin moved; the zebra fragment reads every declared uniform buffer; verified on Linux that the old shader (b0 unread) now fails the build with the slot error. (MetalUI's own XP-G28 is another item.) Found 2026-11-01, zebra Task 4: SDL_GPU binds fragment uniforms by count from slot 0, so an unread `draw` (b0) put the zebra data in the wrong slots and the stripes drew as plain shading |
| BS-D | A build-tool plugin, so `swift build` compiles an app's HLSL (closes xp-3 limitation 15) | MetalUI (`CompileShadersOnBuild`, PR #147, with `MetalUICompileShaders --on-build`) | ✅ adopted 2026-10-30 (MetalUI `cc8995d3`, PR #147): the HLSL moved to `Sources/CreatorViewport/Shaders`, `CreatorViewport` applies the plugin under `#if os(Linux) \|\| os(Windows)` in `Package.swift` (a Mac build skips it and needs no shadercross), the output is the target's `MetalUIAppShaders` resource and `SDLViewportShaders` finds it with `locate(resourceBundle: .module, sourceTree:)`; `scripts/build-shaders.sh` and `.ps1` are retired; nothing compiled is checked in (U1(b)), so a build without shadercross fails with MetalUI's message |
| XP-G32 | The plugin's inputs ignored `#include`d headers (editing `common.hlsli` reran nothing), and `INCLUDES.sha256` was the app's script's job | MetalUI (`CompileShadersOnBuild`, PR #149, rulings BT-O to BT-T) | ✅ adopted 2026-10-30 (MetalUI `cc8995d3`, PR #149): every `.hlsli` and non-stage `.hlsl` below `Shaders/` is an input of the plugin's command and the tool writes `INCLUDES.sha256`, which `SDLGPUShaderLibrary(directory:verifyingSources:)` checks; the app's own `INCLUDES.sha256` code is gone. `METALUI_COMMIT` was `abc2bf46` (now `cc8995d3`) |
| XP-G33 | The Linux image's SDL had only the dummy, evdev and offscreen drivers, so the bundled `libSDL3.so.0` opened no window on a desktop | MetalUI (`Backends/SDL/linux/Dockerfile`, PR #150) | ✅ adopted 2026-10-30 (MetalUI `5b5ae68a`, PR #150): SDL 3.4.16 with X11 and Wayland (dlopen'd, libdecor); `scripts/check-bundled-sdl.sh` fails a package without them. `METALUI_COMMIT` `5b5ae68a`, then `65e300a0` (XP-G35) |
| XP-G34 | An SDL file dialog's filter was named by the raw identifier ("com.metalcreator.mcgraph") | MetalUI (`ContentType.localizedDescription`, PR #150) | ✅ adopted 2026-10-30 (MetalUI `5b5ae68a`, PR #150): every `ContentType` MetalCreator declares has a description; the filter reads "MetalCreator graph (*.mcgraph)" |
| XP-G35 | On Windows, `swift build`'s plugin step ran `MetalUICompileShaders` without `SystemRoot`, so Foundation's `Process` trapped in Winsock ("Could not create wakeup socket pair for CFSocket", "Illegal instruction"; CI 41035477343) | MetalUI (`CompileShadersOnBuild`, `MetalUICompileShaders`, PR #151, rulings BT-V to BT-X) | ✅ adopted 2026-10-30 (MetalUI `65e300a0`, PR #151): the plugin passes an explicit environment (Windows system variables included) and the tool restores `SystemRoot`/`WINDIR` from `GetWindowsDirectoryW`; pin bump only. `METALUI_COMMIT` now `65e300a0` |
| XP-G37 | Intermittent SIGSEGV in SDL's `VULKAN_Submit` (lavapipe, x86_64) while `GPUMeshAgreementTests` meshes on the HLSL engines | MetalUI (`MetalUISDLGPU`, ruling GA-S) | ✅ fixed and adopted: MetalUI PR #189, pin `df88eec4` (SDL submit and transfer-buffer map/unmap take `SDLGPUDevice`\'s lock); x86_64 CI is the fix\'s first real test |
| XP-G21 | Windows release build crashes swift-frontend (exception 0xC000001D) in `PaintPass.withRenderEffects` | MetalUI `5f03ab7b` | ✅ fixed by MetalUI `5f03ab7b`, adopted (branch `xp-2`, CI pin `5f03ab7b`): the CI release build for the zip no longer crashes the compiler |
| DIM-a | No click count on a tap's value (double-click on a dimension's text in the viewport) | MetalUI session (sent 2026-10-27) | ✅ fixed by MetalUI `cf1b4968` (PR #144, divergence 235, ruling IF-O); adopted in DIM-1 Task 11 (2026-10-27) |
| DIM-b | Runtime SIGSEGV (`initializeWithCopy` of a `ZStack`) when a `for` over a model array sits inline in a large `ZStack` builder | MetalUI session (sent 2026-10-27) | ✅ closed 2026-10-27: not reproducible on MetalUI cf1b4968 (likely a stale incremental build) |
| TB-a | No `ViewThatFits` for the sketch toolbar's overflow (a "More" menu) | MetalUI #213 (`3c7eadb9`, record 217) | ✅ fixed and adopted (branch `sketch-toolbar-more`): `SketchToolbar` is a `ViewThatFits` over fifteen rows, tools leave the row from the end into a "More" menu; human check UP-2 reworded, pending |
| CV-a | A `.help` tooltip never shows on an element that does not hit-test (the graph canvas's socket dots, drawn under `.allowsHitTesting(false)`) | MetalUI #237 (`9ffd70e8`, record 239, `MN-AJ`) | ✅ fixed by MetalUI #237 and adopted: `CanvasSurface` has `.help { location in … }` over `EditorModel.socketTip(at:)`; the layers' own `.help` is gone. Human checks TR-2, VA-3, FI-core-3 and IM-2 can be run again |
| AS-a | The traffic lights straddle the top bar's glass edge: a hidden title bar's band height (and so the buttons' vertical centre) is AppKit's, not the app's | asked 2026-11-08 | fixed by MetalUI PRs #248 (4a7a898f) and #249 (4a7815ba, the inset after a live resize), adopted |
| ICON-a | Icon buttons on Linux and Windows need bundled symbols MetalUI's `BundledSymbols` table lacks: `arrow.uturn.forward`, `square.and.arrow.up`, `plus`, `minus`, `plus.magnifyingglass`, `minus.magnifyingglass`, `sidebar.left`, `rectangle.lefthalf.inset.filled`, `rectangle.bottomhalf.inset.filled`, `house`, `camera` | MetalUI #277 (`0b5b6a87`) and #290 | fixed in MetalUI #290 (`ad09c33a`, record 288, ruling SYM-R); adopted on `toolbar-icons` |

## Reported 2026-10-07 (C7)

1. **Scroll wheel / trackpad scroll on an element.** Viewport: two-finger scroll zooms toward the
   cursor (needs the cursor position in the element's local points, plus phase and momentum).
   Graph panel: two-finger scroll pans and ⌘-scroll zooms. Stopgap: +/− keys and header zoom buttons.
2. **Magnify and rotate gestures.** Pinch zooms the viewport and graph about the pinch centre.
   Stopgap: none (keys only).
3. **Middle and other buttons, and right-drag.** Viewport: middle-drag pans, right-drag orbits.
   Stopgap: primary-drag orbits, Shift-drag pans.
4. **Click and tap location.** Viewport picking and the right-click face menu need the click point
   in local coordinates to read the ID buffer pixel. Stopgap: zero-distance `DragGesture` if allowed.
5. **Cursor from content, and modifiers during a drag.** Crosshair while picking, grab hand while
   panning, and ⌥ held mid-drag to duplicate nodes.

## C7 status and provisional API names (from the MetalUI session, 2026-10-08)

**Merged (MetalUI `c62d6ba`, record §81, rulings `CI-A`…`CI-AL`).** Every provisional name below was kept. The
refinements: `.onScrollWheel`'s closure returns `Bool` (`true` claims), the scroll's local point is
`ScrollEvent.location`, `RotateGesture.Value.rotation` is clockwise-positive, the crosshair is
`PointerStyle.rectSelection`, and the located context menu is `.contextMenu { (location: Point<Pixels>?) in … }`
(`CI-R`). **The viewport has adopted it** (plan `docs/superpowers/plans/2026-10-09-viewport-input-c7.md`): items 1–5
are closed for the viewport, and gaps 4 and 5 below with them. **The graph panel has adopted it too** (plan
`docs/superpowers/plans/2026-10-09-graph-input-c7.md`): M5-e, M5-f, the canvas's share of items 1, 2 and 5 and the
dock edge's resize cursor are closed, and GI-a and GI-b below are what it found. The viewport's and the graph's keys
still wait for key scoping (M4-a, M5-b, MetalUI C9).

The provisional names, as the MetalUI session reported them on 2026-10-08 (all kept: C7's design phase probed
SwiftUI, and where SwiftUI has a spelling MetalUI took it). No C7 stopgap is left in MetalCreator; the input stopgaps
that remain are for gaps outside C7 (keys, focus, the palette's outside press), in `GraphPanelInput` and `AppInput`.

- Tap location: `SpatialTapGesture` (`.location`), `.onTapGesture(count:coordinateSpace:perform:)`.
- Pinch/rotate: `MagnifyGesture` (`.magnification`, `.startLocation`), `RotateGesture` (`.rotation`).
- Cursor: `.pointerStyle(_:)` (`.grabIdle`, `.grabActive`, `.rectSelection`, plus a crosshair).
- Scroll wheel (MetalUI-only): something like `.onScrollWheel { event in }` exposing `ScrollEvent` (deltas, phase, momentum).
- Middle/right drags (MetalUI-only): likely `DragGesture(button: .secondary / .middle)`.
- Modifiers during a drag: a `modifiers` field on `DragGesture.Value` or an `EventModifiers` read during the gesture.

MetalCreator's concrete expectations (for C7's designer): see the M4 (viewport) and M5 (graph panel) plans —
`location` in the gesture element's local coordinate space; middle-drag pans, right-drag orbits, two-finger
scroll zooms toward the cursor in the viewport and pans the graph canvas (⌘-scroll zooms it); momentum is honoured
for canvas panning and ignored for viewport zoom.

## Hit by M4 (viewport), 2026-10-08

Gap numbers 1–5 are the C7 items above. New gaps are labelled M4-a… (M5 uses M5-a…), so later milestones never collide with the C7 numbering. Each stopgap lives behind one type of ours, named in its entry, so the swap stays local.

- ✅ **Closed by C7 (viewport, 2026-10-09):** the drags read `DragGesture.Value.modifiers` and
   `ViewportModifierTracker` is deleted; the closed hand (`.grabActive`) shows while a drag orbits or pans, and the
   crosshair (`.rectSelection`) while picking.
   **Gap 5 (C7 item 5, now concrete): modifiers during a drag.** Shift-drag pans and ⌥-drag zooms the viewport (spec §9).
   `DragGesture.Value` has no modifiers. Stopgap: `ViewportModifierTracker` follows `.modifiersChanged` through a
   chained `Window.onInput`. Wanted: `DragGesture.Value.modifiers` (the modifiers held at each change, including at the press).
   Known limit: `held` modifiers can go stale if Shift is released while the window is inactive.
- ✅ **Closed by C7 (viewport, 2026-10-09):** the face menu uses the located `.contextMenu` and picks at the right
   press (`ViewportModel.contextMenuItems(at:)`); clicks are a `SpatialTapGesture` (`ViewportModel.click(at:)`). A
   right-drag (`DragGesture(button: .secondary)`) orbits, and a right press that moves less than 5 points opens the
   menu on its release.
   **Gap 4 (C7 item 4, now concrete): context-menu location.** The face menu must know which face was under the
   secondary press: the press point in the element's local points. Stopgap: the last `onContinuousHover` point
   (`ViewportModel.contextMenuItems()` reads the hovered pick). The model re-picks at the last pointer point whenever
   the camera moves under a still pointer (drag release, key zoom, projection switch, end of a view-cube or Look At
   animation) or the scene is replaced (`refreshHover()`). It's still wrong if the pointer moved without a hover
   event since. Wanted: the opening location passed to the `.contextMenu` builder, or `SpatialTapGesture` for secondary clicks.
- ✅ **Closed by C7 (viewport, 2026-10-09), with items 2 and 3:** `.onScrollWheel` zooms toward `ScrollEvent.location`
   (a run of wheel steps settles the camera once the wheel has been still for 0.15 s, a trackpad scroll at its end,
   momentum ignored), `MagnifyGesture` zooms
   about `startLocation`, and middle-drag pans. ⌥-drag and the +/− keys stay. The viewport has no rotate gesture
   (spec §6.3 gives it none).
   **Gap 1 (C7 item 1): scroll-wheel zoom toward the cursor.** Not available. Stopgaps: ⌥-drag and the +/− keys
   (`ViewportInputMap`). The C7 shape the viewport expects is in the "C7 status" section above.
- **M4-a (new): an element's size, and keyboard focus.**
   - No `GeometryReader` or `onGeometryChange`: the viewport learns its size from `MetalDrawContext.pixelSize / scaleFactor`
     inside its draw, into untracked state (`ViewportModel.viewSize`). Input before the first draw sees a zero size and is ignored.
     Symptom: handle labels are missing on the first build of a document with a saved camera, and misplaced during a live resize, until the next rebuild (handle labels are laid out from the recorded size).
     Wanted: `onGeometryChange(for:of:action:)` or a size in the draw's `value:` round trip.
     M7 extends this stopgap for the graph canvas's culling: a recorded size that differs from the last bumps the
     observed `ViewportModel.viewSizeChanges` one task after the draw (`observedViewSize`, which
     `AppModel.panelPlacement` reads), so a resize rebuilds the canvas at the new size, one frame late. It goes with
     the stopgap.
     **Fixed by MetalUI C9 (`onGeometryChange`, KF-J) and adopted** (plan `2026-10-12-adopt-c15`, 2026-10-12): `ViewportView`
     reports its size from `onGeometryChange` into the tracked `ViewportModel.viewSize` (`recordViewSize(_:)`), so the
     draw-time record, `viewSizeChanges`, `sizeChangeTask` and `observedViewSize` are gone. The labels, the first framing
     and a resize follow the layout, in a `TestWindow` too (`AppWindowTests`). The report carries the model's identity, so
     New and Open (a fresh `ViewportModel` under the same view) are told the size again. The graph panel's placement
     (gap EP-a) is measured the same way. The focus half of this entry (below) is C9's and still only partly adopted: see
     M5-b and M5-g.
   - A click doesn't focus a `.focusable()` element (divergence 94), so the viewport's F, + and − keys are bound window-wide
     (`ViewportKeyBindings`). The app shell will collide with text fields. Wanted: focus-on-click for a focusable
     surface, or a key context an element contributes while hovered.
- **M4-b (new): builder and redraw ergonomics.**
   - A helper returning `some Element`, called inside a `for` in a container's builder, fails with "underlying type for opaque
     result type could not be inferred" (the same chain written inline compiles). The viewport writes its label
     loops inline.
   - A `.continuous` `MetalView` redraws its surface every frame, but the element tree isn't rebuilt, so overlay labels
     can't follow a camera animation. The triad's axis names and the handle values are hidden while one runs. (The
     view cube's face names no longer depend on this: they're painted on the cube in its Metal pass.) Wanted:
     `TimelineView(.animation)`, or a per-frame rebuild hook for elements above a continuous surface.

## Reported 2026-10-08 (M5 graph panel)

These are labelled M5-a… so they don't clash with the C7 items 1–5 or M4's M4-a… entries in the section above.

- **M5-a. `Slider` has no editing-ended callback** (SwiftUI's `Slider(value:in:onEditingChanged:)`). The inspector
  coalesces a slider drag into one undo step and needs to know when the drag ends. Stopgap: steps share a coalescing
  key; it ends on the next selection change, canvas press, other edit, undo or redo
  (`EditorModel.setInput(_:to:continuous:)`). Two drags of the same slider with nothing between them merge.
  **Fixed by MetalUI C10 lane 1** (2155f1e; `Slider(value:in:onEditingChanged:)`, rulings `LK-B`, `LK-Q`, `LK-U`: `true`
  before the press's write, `false` after the release's, always paired) and adopted (Adopt C10 plan Task 1): both
  inspector sliders (a node's input and a document parameter) call `EditorModel.sliderEditingChanged(_:)`, which closes
  the undo run, so a drag is one undo step and two drags with nothing between them are two. The selection, canvas-press
  and undo ends stay as a safety net.
- **M5-b. No focus-scoped or hover-scoped key binding.** Tab focus traversal claims Tab before `Window.onInput`
  whenever anything focusable is on screen (the inspector always is). The window keymap runs earlier, and a binding
  whose `onAction` returns false falls through to the later stages, traversal included, so the graph binds Tab
  there: `GraphPanelInput.keymap` maps `tab` to `GraphTab`, and `handleAction` opens the add-node palette only while
  the panel is visible, the pointer is over the canvas and no palette is open (spec §6.2). Otherwise Tab moves focus.
  While hidden, `GraphShowButton` carries `.keyboardShortcut(.tab, modifiers: [])` (the shortcut stage also precedes
  traversal). What is missing: the binding is window-wide and decides by reading the model's hover state, so with
  the pointer over the canvas Tab opens the palette even from a focused inspector field instead of moving focus.
  Wanted: a key context an element contributes while hovered (as M4-a asks for the viewport), or `onKeyPress` on a
  focus region.
  **Fixed by MetalUI C9** (`feat/key-focus`, KF-B to KF-E: `onKeyPress`, `hoverKeyRegion`; a key region's keys follow the
  pointer while nothing is focused, and a focused field keeps every key) and **adopted for the graph canvas** (Comments typing
  plan Task 4): `CanvasSurface` is a key region and its one `onKeyPress` runs the graph's keys, Tab included (it no longer opens
  the palette from a focused field; `GraphTab` and the keymap's `tab` binding are gone). The viewport's F, + and − keep
  `AppInput`'s pointer veto until the viewport adopts C9 (M4-a).
- **M5-c. No materials or blur** (`.background(.ultraThinMaterial)`, `.blur(radius:)`). Glass panels over the viewport
  need a backdrop blur (spec §6.1). Stopgap: `#21222c` at 86% opacity with the hairline (`GlassPanel`).
  **Fixed by MetalUI C10 lane 3** (2155f1e; `.blur(radius:)` and `Material`, rulings `LK-K`, `LK-L`), **adopted by
  decision, nothing swapped** (Adopt C10 plan Task 5): MetalUI's materials are a flat grey tint fitted to SwiftUI's
  (its divergences 166, 167) with no backdrop blur, and `.blur(radius:)` blurs a view's own pixels, so neither gives
  the spec's glass; and a material's grey is the same in every theme, where `GlassPanel` fills with the theme's `glass`
  role (Dracula's `#21222c` at 86%, editable in the theme editor). `GlassPanel` keeps the theme's tint and the hairline;
  `GlassFillTests` pinned it. What spec §6.1 wants, a blur of what is behind the panel, was gap C10-a: fixed by MetalUI C21 and
  adopted, so the glass is now a material under the theme's tint (the C10-a entry).
- **M5-d. No gradients.** The window background is a `#3a3d4e` → `#191a21` vertical gradient (spec §6.6). Stopgap:
  solid `#191a21`.
  **Fixed by MetalUI C10 lane 3** (2155f1e; `LinearGradient`, ruling `LK-J`) and adopted (Adopt C10 plan Task 4): the
  preview window's background is `WindowBackground`, the theme's `backgroundTop` to `backgroundBottom` top to bottom.
  The app's viewport already paints the same gradient on the GPU (`ViewportRenderer`), so the app shell has no
  background to swap.
- ✅ **Closed by C7 (graph panel, 2026-10-09):** the canvas's one `DragGesture(minimumDistance: 0)` reads
  `DragGesture.Value.modifiers` (a click those at the press, a drag those when it starts), `GraphPanelInput` no
  longer tracks `.modifiersChanged`, and `dragValueModifiers(_:)` and `spatialTapGesture()` are gone. A click's
  location is still that drag's, not a `SpatialTapGesture`'s, because a tap's value has no modifiers (GI-a).
  **M5-e. Modifiers on a press** (adds to gap 5, which M4's entry made concrete). Shift-click and ⇧/⌥-drag on the
  canvas need the modifiers at the press, in the gesture's value. Former stopgap (removed by C7):
  `GraphPanelInput.dragValueModifiers(_:)` returned the set `GraphPanelInput.handle(_:)` tracked from `.modifiersChanged`
  until C7's `DragGesture.Value.modifiers` replaced its body. A click's location was
  `GraphPanelInput.spatialTapGesture()`, a zero-distance drag (gap 4).
- ✅ **Closed by C7 (graph panel, 2026-10-09):** `.onScrollWheel` pans the canvas by the scroll's delta (momentum
  honoured) and ⌘-scroll zooms about `ScrollEvent.location` (`EditorModel.scrolled(by:at:modifiers:phase:)`; a
  trackpad scroll zooms or pans as it began, and a zoom's glide is ignored); `MagnifyGesture` zooms about
  `startLocation` (`EditorModel.pinchChanged`). The +/− keys and the header's zoom buttons stay; the keys' hover veto
  in `AppInput` stays until keys are scoped (M4-a, M5-b).
  **M5-f. Canvas scroll and pinch** (adds to items 1 and 2). Two-finger scroll should pan the graph canvas and
  ⌘-scroll or pinch should zoom about the pointer (the `location` in the canvas's local points). Former stopgap (C7
  replaced the pan; the +/− keys and the header buttons stay): a drag on empty canvas panned, and the keys and buttons
  zoomed about the pointer (`EditorModel.zoom(in:)`). With M4's viewport in the same window, M4's window-wide keymap
  takes `=`/`+`/`-` before `onInput` (gap M4-a), so M6 needed a key context.
- **M5-g. A press elsewhere never clears text focus** (focus-by-click is deliberately not MetalUI policy,
  `Window.focus(_:)` docs). After editing an inspector field, the field keeps Delete, ⌘C/⌘V/⌘Z and Space while the
  user clicks nodes, so the graph's keys stop working with no visible cause. Stopgap: the canvas gesture calls
  `GraphPanelInput.releaseTextFocus` (`window.focus(nil)`) at the start of each press. A SwiftUI-like rule (a press on
  non-focusable content resigns the field), or a `.focusable(false)`-style "clears focus" modifier, would fix it.
  **Fixed by MetalUI C9** as an opt-in, not a default (KF-G keeps SwiftUI's rule that a press elsewhere resigns nothing):
  a primary press inside a `hoverKeyRegion` clears a field's focus, unless it lands on a text field. **Adopted for the
  graph canvas** (Comments typing plan Task 4): the canvas surface is a key region, `GraphPanelInput.releaseTextFocus` is
  gone, and a canvas press ends a typed value and a canvas edit. A press outside every region resigned nothing (gap CT-a),
  so viewport presses called `AppModel.releaseTextFocus` until **MetalUI C24** (entry CT-a): the app's root now resigns on
  every primary press and that hook is gone.
- **M5-h. A focused single-line field claims ↑/↓** (mac: caret to start/end, `TextEditing.key`) before the raw key
  bubble and `onInput`. The add-node palette needs ↑/↓ to move its highlight while its search field is focused.
  Stopgap: `GraphPanelInput.keymap` binds `up`/`down` to `PaletteMove`, and `handleAction` runs it only while the
  palette is open (the keymap stage precedes field keys). SwiftUI's `onKeyPress` on the field would fix it.
  **Fixed by MetalUI C9** (`onKeyPress(keys: [.upArrow, .downArrow])` on the field runs before the field's own keys, KF-C
  item 4). **Not adopted** by the Comments typing plan, which uses no single-line field's arrows: the palette's `PaletteMove`
  keymap action stays until the palette moves onto it.
- **M5-i. No keyframe animation.** The refused-wire "brief shake" (spec §6.2) wants a back-and-forth keyframe
  animation. Stopgap: the node's offset jumps 6 pt and springs back (`.animation(.spring(duration:bounce:), value:)`).
  **Fixed by MetalUI C10 lane 2** (2155f1e; `keyframeAnimator`, `KeyframeTimeline`, rulings `LK-H`, `LK-I`) and adopted
  (Adopt C10 plan Task 3): `NodeView` runs `RefusalShake`'s keyframes (6 pt out in 0.05 s, 6 pt back across in 0.1 s,
  home in 0.05 s) each time `EditorModel.shakeCount(of:)` goes up. `isShaking` and its 300 ms timer are gone.
- **M5-j. No `ProgressView` or indeterminate spinner.** The node status badge shows a spinner while the node evaluates
  (spec §6.2). MetalUI has no activity indicator. Stopgap: a static `◌` glyph (`StatusBadge.text(for:)`). Wanted:
  `ProgressView()` (indeterminate, small control size) or a `TimelineView(.animation)` to rotate a glyph.
  **Fixed by MetalUI C10 lane 2** (2155f1e; `ProgressView`, rulings `LK-E`, `LK-F`) and adopted (Adopt C10 plan Task 2):
  `StatusBadgeView` draws `ProgressView().controlSize(.small)` while `StatusBadge.isBusy`; `StatusBadge.text` is empty
  for `.evaluating`.

## Hit by M6 (app shell), 2026-10-09

Labelled M6-a… so they don't clash with the C7 items 1–5, M4-a… or M5-a…

- ✅ **Fixed in MetalUI 70e9389 (PR #61, rulings AS-D), adopted:** `WindowChromeSync` sets `Window.title`,
  `Window.isDocumentEdited` and `Window.representedURL` from the document (`AppModel.windowChrome`), so the title bar
  reads the file's name, the close button shows the edited dot and the proxy icon names the file. The top bar keeps
  its name and "— Edited". Under the hidden title bar (M6-c, adopted) AppKit draws neither the title nor the proxy icon; the Window menu still names the document.
  **M6-a. No window title API.** The title is fixed by `App.openWindow(title:…)`. `PlatformWindow.title` is settable,
  but `Window` doesn't expose it, and there's no represented file or edited marker (AppKit's `representedURL` and
  `isDocumentEdited`). The app wants "bracket.mcgraph — Edited" in the title bar. Stopgap: the glass top bar shows the
  name and "— Edited"; the native title stays "MetalCreator". Wanted: a settable `Window.title` and an edited marker,
  or SwiftUI's `.navigationTitle` / `.navigationDocument(_:)`.
- ✅ **Fixed in MetalUI 70e9389 (PR #61, rulings AS-B, AS-C, AS-K), adopted:** `Window.onCloseRequest` is
  `AppModel.closeRequested()`, which answers `.later` with unsaved changes and shows Save / Don't Save / Cancel;
  `AppModel.answerSaveChanges(_:)` runs the save flow and calls `Window.replyToCloseRequest`. The app sets no
  `onTerminateRequest`: ⌘Q asks the one window's handler, so close and quit share one question and one reply.
  **M6-b. No close or quit interception.** Closing the window, or ⌘Q, ends the app at once, so it can't ask whether
  to save (AppKit: `windowShouldClose(_:)`, `applicationShouldTerminate(_:)`; SwiftUI document apps get it from
  `DocumentGroup`). Stopgap: none. New and Open ask before discarding unsaved changes; close and quit don't. Wanted: a
  window-close veto and an app terminate hook that can show an alert first.
- ✅ **Fixed in MetalUI 70e9389 (PR #61, rulings AS-E, AS-F, AS-J) and C22 (930db4a), adopted (plan `2026-10-12-adopt-c22`), pending
  human check AS-5:** `MetalCreatorApp` opens the window with `windowStyle: AppLayout.windowStyle` (`.hiddenTitleBar`), so the glass top
  bar is drawn under the window buttons. `TopBar` pads its content by `AppLayout.topBarClearance(titleBarInsets:)` (`AppRoot` reads
  `@Environment(\.titleBarInsets)`; zero in full screen and in a standard window; `TitleBarClearanceWindowTests` sets the insets as
  AppKit reports them). The window is dragged by the top bar (gap C8-a). AS-5 runs it live.
  **M6-c. No full-size content view.** Spec §6.1 draws the glass top bar under the traffic lights (AppKit
  `.fullSizeContentView` with a transparent title bar; SwiftUI `.windowStyle(.hiddenTitleBar)`). Stopgap: the top bar
  sits below the standard title bar.
- ✅ **Fixed in MetalUI 70e9389 (PR #61, rulings AS-G, AS-M, AS-Q), adopted:** `app.onOpenURL` is
  `AppModel.openRequested(_:)` (set before `app.run()`), and the path argument goes through `app.open(_:)`. An
  edited document asks the New and Open… question first.
  **M6-d. No open-document events.** Finder double-click, `open -a`, dropping a file on the Dock icon and Open Recent
  all need the app to receive file URLs (AppKit `application(_:open:)`, SwiftUI `.onOpenURL`). This matters once the
  app is packaged. Stopgap: a path argument (`swift run MetalCreatorApp bracket.mcgraph`). Queued in MetalUI as C8
  (app shell). The packaged app declares `.mcgraph` with no `NSDocumentClass`, so a Finder double-click may show AppKit's
  "cannot open files in this format" alert rather than nothing (human check P2 records which).
- **M6-e. No public test window or headless platform.** `Window`'s initializer is internal and `FakePlatformWindow`
  lives in MetalUI's own test target (C7's `CI-N` keeps it there), so a client can't dispatch keys and clicks through
  a real `Window` in its tests. M6's riskiest routing (the `Panel` / `!Panel` key contexts on the focus chain, the
  canvas hover veto, menu commands running before `onInput`, button shortcuts ahead of the palette) is pinned only
  as mapping (`AppInputTests`) plus human checks M6-4, M6-5 and M6-11. Stopgap: none. Wanted: a public headless
  `Window` (or `FakePlatformWindow` in a test-support product) with `simulateInput` and a rendered frame.
  **Fixed by MetalUI item 8** (master 280d706, PR #65: the `MetalUITesting` product) **and adopted** (plan
  `2026-10-12-adopt-test-harness`): `CreatorAppTests` depends on `MetalUITesting`, and `AppWindow` (test support) opens
  `AppWindowRoot` over `FakeKernel` in a `TestWindow` with the app's own `AppCommands` and `AppInput`, so clicks and
  keys go through MetalUI's real routing (`AppWindowTests`). The observable key routing is pinned by those window tests; the canvas hover veto and the `Panel` key context stay pinned only by mapping tests (`AppInputTests`). MetalCreator never wrote a `Platform` or `PlatformWindow`
  fake (its stopgap was no test at all, the mapping tests and the human checks), so there was nothing to replace or
  delete; `renderFrame` stays for the render tests that read one cold frame.
  **A limit of the harness, not a MetalUI gap, and now no limit for this app:** `MetalUITesting` records a
  `GPUSurface`/`MetalView` draw and does not run it (`../MetalUI/docs/testing.md`, "What it cannot do", ruled deferral
  `HT-Q`: there is no GPU context to hand the closure), so an app that learned its window's size from a draw had none in a
  `TestWindow`. **Adopted (decision D1, plan `2026-10-12-adopt-c15`):** the viewport and the graph panel report their size
  and frame from `onGeometryChange` (KF-J), which does run headless, so the property form of `AppModel.panelPlacement`
  is the measured panel (`PanelPlacementTests.theEditorIsToldWhereItsCanvasIs`, both docks, agreeing with `AppLayout`'s
  numbers), `canvasFrameInWindow` works (a library drop, the culling, the visible centre), and `AppWindow.canvasFrame` is
  that measured frame rather than a computation from `AppLayout`.
  **The routes this entry named are pinned through the window** (Task 5 of the plan): F, + and − go to the viewport over the
  viewport and to the graph over its canvas, and a focused inspector field keeps them until a viewport press gives them
  back (`ViewportKeyRoutingWindowTests`, M6-4); the Edit menu is titled by the step and runs Undo and Redo, ⌘Z and ⇧⌘Z
  act over the canvas and over the viewport, and ⌘C, ⌘V and ⌘D copy, paste and duplicate over the canvas only
  (`EditMenuRoutingWindowTests`, M6-5); Space over the canvas opens the palette with its search field focused, "f+" is
  typed into it and Return adds the node (`PaletteKeyRoutingWindowTests`, EP-2). The canvas hover veto and the
  `Panel` key context in `AppInput` are not what these tests depend on: with either removed they still pass, because C9's
  key region and a focused field claim the keys first. **Not driven yet** (adopted, untested): the sketch toolbar's button
  shortcuts ahead of the palette (M6-11), the window shell (close veto, title, edited dot: group AS), the viewport's
  gesture glue (group V) and the inspector box's own focus-loss commit (CM-7).
- **M6-f. No colour picker.** The Themes milestone after M6 (roadmap) edits a custom theme's colours role by role,
  which wants SwiftUI's `ColorPicker(_:selection:supportsOpacity:)`: a colour well that opens the system colour panel
  (AppKit `NSColorWell`/`NSColorPanel`), with opacity. MetalUI has none. M6 doesn't need it: its three built-in themes
  are read-only and chosen from View ▸ Theme. Stopgap, if the Themes milestone comes first: a hex `TextField` per role,
  refused plainly when it isn't a colour. Wanted: `ColorPicker` over MetalUI's `Color`.
**Fixed by MetalUI C10
  lane 1** (2155f1e; `ColorPicker(_:selection:supportsOpacity:)` and its drawn panel, rulings `LK-C`, `LK-D`, `LK-P`)
  and adopted by the Themes plan's last task: each role's row in the theme editor is a `ColorPicker`, opacity only for
  the glass and the edges. MetalUI draws its own panel on macOS too (its divergence 165: SwiftUI opens `NSColorPanel`).
- **M4-a and M5-b, used again by M6.** The viewport's F, + and − carry the `!Panel` key context, and the graph panel
  and the inspector contribute `Panel` from a MetalUI `Stack` wrapper, so a focused field types them. With nothing
  focused they are window-wide. Over the graph canvas `AppInput.handleAction` declines + and − by reading the
  canvas's hover state, so the graph's own + and − zoom it (as M5-b does for Tab); F has no graph binding and still
  frames the viewport. A key context contributed while an element
  is hovered, or `onKeyPress` on a region, would replace both vetoes. C7 (`feat/input-apis`) doesn't include it.
- ✅ **Closed by C7 (2026-10-09):** `PanelResizeHandle` shows `.columnResize` on the left dock's edge and
  `.rowResize` on the bottom dock's (`PanelResizeHandle.pointerStyle(alongWidth:)`).
  **Cursor for the dock's resize edge** (adds to C7 item 5). The graph panel's inner edge is a drag handle and should
  show a column or row resize cursor. C7's `PointerStyle` has `.columnResize` and `.rowResize` (decision `CI-H`);
  MetalCreator adopted them when C7 merged.

## Hit by the viewport's C7 adoption, 2026-10-09

Labelled VI-a… so they don't clash with the C7 items 1–5 or the M4-a…, M5-a…, M6-a… and PERF-a… entries.

- **VI-a. A gesture dropped without an end tells its owner nothing.** MetalUI drops a stale button arena or pinch
  arena silently when the next press of that button, or the next pinch, arrives (`CI-AB`: no `onEnded`), and the
  primary arena's re-formation drops a drag the same way. SwiftUI resets per-gesture state on cancellation through
  `@GestureState` / `updating(_:body:)`, which MetalUI doesn't offer (`IX-B`). The viewport holds per-gesture state
  in its model: the drag's mode (and with it the closed-hand cursor) and the camera a pinch began from. Stopgap:
  `ViewportModel` ends a drag, where it was, when a value of the same button arrives from another press, or a
  primary drag value or a click arrives while another button's drag is under way (MetalUI forms the primary arena on
  every primary press, `CI-F` item 3); and a pinch when one begins at another centre
  (`aDragThatLostItsReleaseEndsWhenItsButtonDragsAgain`, `aPrimaryDragAfterALostMiddleReleaseStillOrbits`,
  `aClickAfterALostDragEndsItAndHoversAgain`, `aClickAfterALostDragBringsBackTheArrow`,
  `aPinchThatLostItsEndDoesntPullTheNextOneBack`). What is left: nothing for primary input. A lost right or middle
  release leaves that drag, its closed hand and a still hover until the next primary press or click, or the next
  drag of the same button; until then a drag of the other of the two is ignored, as MetalUI ignores its press
  (`CI-AA` item 4). A trackpad scroll whose `.ended`/`.cancelled` never arrives (the window resigns mid-scroll) leaves
  the camera unsettled into the document and the hover un-picked until a later scroll ends; and a pinch that lost its
  end followed by one at the same centre reuses the stale start camera. Wanted: an `onEnded` (or a separate cancellation callback) for a gesture its arena drops, or
  `@GestureState`.
  **Fixed by MetalUI C16** (master a720fba, PR #67, rulings `IF-E`, `IF-F`, `IF-H`: `onCancelled` on `DragGesture`,
  `MagnifyGesture` and `RotateGesture`, once and only for a gesture that had reported; a synthesized `.cancelled` scroll
  on key loss) **and adopted** (plan `2026-10-12-adopt-c16`): `ViewportView`'s button drags call `ViewportModel.dragCancelled(button:)`
  (the drag ends where it was: mode, closed hand, handle edit and settling included) and both pinches call `pinchEnded()`,
  so the viewport's and the canvas's lost-pinch guesses (a pinch at another centre; a canvas moved since the last change,
  `CanvasPinch.applied`) are gone; the canvas's press, middle pan, library-row drag and the panel's resize edge end
  through `EditorModel.pointerCancelled()` (as Esc ends a drag, and never a click), `middleCancelled()`,
  `cancelLibraryDrag()` and `AppModel.endPanelResize()`. A lost right or middle release now ends at the next plain
  move, and a scroll or pinch the window cut short ends on its own (`ViewportCancelWindowTests`,
  `CanvasCancelWindowTests`, `PointerCancelTests`, `ScrollLatchWindowTests`). **The last piece was VI-b** (a primary drag
  whose release was lost and whose next press lands on the same element): MetalUI C26 fixed it and its three stopgaps are gone
  (entry VI-b below). Human checks C16-4 to C16-7, and C26-1.

## Hit by the graph panel's C7 adoption, 2026-10-09

Labelled GI-a… so they don't clash with the C7 items 1–5 or the M4-a…, M5-a…, M6-a…, VI-a… and PERF-a… entries.

- **GI-a. A tap's value has no modifiers.** Shift-click extends the graph's selection (spec §6.2), so a canvas click
  must know whether ⇧ was held at the press. `SpatialTapGesture.Value` carries only `location` (SwiftUI's carries no
  more; a SwiftUI app reads `NSEvent.modifierFlags` or `onModifierKeysChanged(mask:initial:_:)`, which C7 deferred,
  `CI-A`). So the canvas can't be written the viewport's way (a `SpatialTapGesture` inside a nonzero-distance drag):
  it keeps one `DragGesture(minimumDistance: 0)` for clicks and drags, whose values carry the location and the
  modifiers (`CI-G`), and `EditorModel` tells a click from a drag by its own 3-point threshold, beside MetalUI's
  5-point tap slop. Every value is C7's, so nothing here is undone later, but the canvas can't recognise a double
  click. Wanted: `modifiers` on `SpatialTapGesture.Value` (MetalUI-only, as `DragGesture.Value.modifiers` is,
  divergence 140), or `onModifierKeysChanged`.
  **Fixed by MetalUI C16** (master a720fba, `IF-B`: `SpatialTapGesture.Value.modifiers`, the last press's) **and adopted**
  (plan `2026-10-12-adopt-c16`): `ViewportView`'s `SpatialTapGesture` passes `ViewportModifiers($0.modifiers)` to
  `ViewportModel.click(at:modifiers:)`, so a ⌘-click in the sketch editor suppresses inference at its press
  (`ViewportModifiersWindowTests.aCommandClickReachesTheToolWithCommandAndAPlainOneWithout`). **The graph canvas needs
  nothing:** its one `DragGesture(minimumDistance: 0)` already carries the modifiers of the press and of each change, and
  it has to stay a drag, because a press becomes a box, a wire or a move, which a tap beside a drag can't follow; its
  3-point click threshold stays beside MetalUI's 5-point tap slop. The double-click half is S5-b.
- **GI-b. No wheel latching, met by a canvas pan's glide** (MetalUI `CI-AD`, stated, not built). A flick that pans
  the graph canvas glides on through momentum events, and MetalUI sends each to whatever is under the pointer at that
  event. If the pointer drifts off the canvas mid-glide, the canvas stops and the rest of the glide scrolls the node
  library's list or the inspector, if the pointer is over one (the viewport ignores momentum, and the graph panel's
  chrome claims every scroll). Stopgap: none. Wanted: `CI-AD`'s latch (a scroll gesture's events, momentum included,
  go to the element under its `.began`). Human check GI-1 records what happens.
  **Fixed by MetalUI C16** (master a720fba, `IF-G`, `IF-H`: a scroll latches to the element under its `.began`,
  momentum included; a synthesized `.cancelled` reaches the latched handlers on key loss) **and adopted** (plan
  `2026-10-12-adopt-c16`): nothing to remove, since this entry's stopgap was none. The canvas's pan glide stays on the canvas when the
  pointer drifts onto the viewport, the library or the inspector, a viewport zoom's glide stays off the canvas, and key loss
  mid-glide leaves no stuck "ignore the zoom's glide" state (`ScrollLatchWindowTests`). `EditorModel.scrolled`'s
  `.changed`-with-no-`.began` fallback stays for a latch whose canvas was rebuilt mid-scroll
  (`aScrollThatBeganElsewhereIsTakenUpAsItIsNow`). Human check C16-1.
- **VI-a, met again.** The canvas's pinch keeps its start in `EditorModel` too, so a pinch that changes at another
  centre while one is under way, or finds the canvas moved since that one's last change, ends it first
  (`aPinchThatLostItsEndDoesntPullTheNextOneBack`, `aPinchThatLostItsEndDoesntUndoWhatMovedTheCanvasSince`); a lost
  pinch end followed by a pinch at the same centre, with nothing moving the canvas between, zooms from the lost
  pinch's start. A canvas press that lost its release was dropped by `EditorModel.ensurePress`, its
  modifiers with it, until MetalUI C26; now MetalUI cancels it at the next press (`pointerCancelled()`), its modifiers
  with it (`aCancelledPressTakesItsModifiersWithIt`).
  **Adopted with VI-a** (plan `2026-10-12-adopt-c16`): the canvas's pinch ends through `onCancelled`, and the two guesses and
  their tests are replaced by `aCancelledPinchDoesntPullTheNextOneBack`; `ensurePress`'s drop of a press with another
  start stayed for VI-b and went with it (plan `2026-10-12-adopt-c26`).

## Found by the C16 adoption, 2026-10-12

Labelled VI-b so it stays beside VI-a.

- **VI-b. A press that continues a gesture arena fails a drag that had reported, without `onCancelled`.** MetalUI treats
  a primary press on the element the live arena belongs to as the second press of a tap sequence (`Window.dispatchGestures`
  passes `continuing: true`; `GestureArena.press(at:clickCount:continuing:modifiers:)`), and fails every undecided leaf that
  is not a tap, a drag among them, through `fail(_:)` and not through `cancel()`. A drag that had reported (the viewport's
  orbit, a handle edit, the canvas's move, wire or box) and whose release was lost (Mission Control or a native menu took
  it; C16 cancels a button arena on the next `.mouseMoved`, `IF-F` item 3, but not the primary arena) is therefore dropped
  by the next primary press on the same element with neither `onEnded` nor the `onCancelled` C16 added for this. A press on
  another element does abandon and cancel
  (`ViewportCancelWindowTests.aPrimaryPressOnAnotherElementThatReplacesALostDragEndsIt`); the same element did not until C26
  (its pin is now `aPrimaryPressOnTheSameElementCancelsTheLostDragAndTheNewDragStartsFresh`). Stopgap, kept from VI-a and removed by the C26 adoption:
  `ViewportModel.beginDragIfNeeded` ends a primary drag, where it was, when a primary value arrives from another press, and
  `click(at:)` ends any drag under way; `EditorModel.ensurePress` drops a canvas press whose start differs. Until then the
  drag's mode, closed hand and a handle edit's end linger. Wanted: `GestureArena.press(… continuing: true)` runs the leaves
  it fails through the same `cancel()` as `abandon()` (a leaf that reported owes its `onCancelled`), or the primary arena
  is cancelled on a plain `.mouseMoved` as the button arenas are. Done by the C26 adoption (below): the pin test was inverted and renamed
  `aPrimaryPressOnTheSameElementCancelsTheLostDragAndTheNewDragStartsFresh`, the matching `PressModifierTests` pin is now
  `aCancelledPressTakesItsModifiersWithIt`, and the stopgaps are removed. Sent to the MetalUI session with this entry; queued there as C26, after C22 (both edit
  the gesture arena), leaning to the first fix.
  **Fixed by MetalUI C26** (master ff8a1ea4, PR #72, rulings `GC-B` to `GC-G`, record 100; no API change): a primary press that
  finds the arena still pressing is a lost release, so that arena is abandoned through `cancel()` (a drag that had reported gets
  `onCancelled` once), a fresh arena forms for the new press (its minimum distance included) and the late release cancels
  nothing again; `press(… continuing: true)` also cancels a reported drag it fails. Real double clicks are unchanged.
  **Adopted** (plan `2026-10-12-adopt-c26`): window tests drive the lost release through the app's real window and show the
  viewport's orbit (closed hand and settling), a handle edit's end (`.ended` once, one undo step) and the canvas's node move and
  box ending at the press itself, before any value of the new press arrives
  (`ContinuingPressCancelWindowTests`, `ViewportCancelWindowTests.aPrimaryPressOnTheSameElementCancelsTheLostDragAndTheNewDragStartsFresh`).
  The pin tests were inverted (`PressModifierTests.aCancelledPressTakesItsModifiersWithIt`) and the stopgaps removed:
  `ViewportModel.beginDragIfNeeded`'s same-button branch, `click(at:)`'s ending of a primary drag and `EditorModel.ensurePress`'s
  drop. What stays: a primary value or a click still ends a *right or middle* drag under way (`CI-F` item 3; a held button, not a
  lost release; `aClickWhileAnotherButtonsDragIsUnderWayEndsItAndHoversAgain`). No model guard is kept for a direct model call that
  skips `onCancelled`: the only callers are `ViewportView` and `GraphPanelInput`, which go through MetalUI, and a skipped cancel
  only continues the press in progress, with nothing leaking and nothing crashing
  (`valuesOfAPrimaryDragUnderWayContinueItWhateverStartTheyCarry`,
  `aPressInProgressIsContinuedByLaterValuesWhateverStartTheyCarry`). Human checks C26-1 and C26-2.

## Found by the C26 adoption, 2026-10-12

Labelled VI-c so it stays beside VI-a and VI-b.

- **VI-c. A lost primary release is not cancelled by the pointer's next plain move.** MetalUI cancels a *button* arena (right,
  middle) at the next `.mouseMoved` (`IF-F` item 3), since AppKit sends a plain move only while no button is held, but it leaves
  the primary arena alone: C26's ruling `GC-C` built the next-press cancel only, and SwiftUI behaves the same (MetalUI's probe `L3`: it does not cancel on a bare move either). So this is parity with SwiftUI, and the request is for MetalUI to change a ruling, not to fix a bug. A primary drag
  (the viewport's orbit, a handle edit, the canvas's move, wire or box) whose release was lost therefore stays under way after the
  pointer moves freely again, until the next primary press: the viewport keeps the closed hand and a camera that has not settled
  (nothing is hover-picked meanwhile), a handle edit stays open, the canvas keeps its wire, ghosts or box.
  `ContinuingPressCancelWindowTests.aPlainMoveDoesntEndALostPrimaryDragOnlyTheNextPressDoes` pins it. Stopgap: none (ending a drag
  on a plain move in the models would work around MetalUI). If the ruling is ever revisited: cancel the primary arena on a plain
  `.mouseMoved` too, through the same `abandon()` (option (b) of C26's design), and invert the pin test. Not blocking. Not sent to the MetalUI session: MetalUI declined this by ruling GC-C, as SwiftUI behaves; accepted as a divergence, no stopgap.

## Node-drag performance, 2026-10-08

Labelled PERF-a… so they don't clash with the labels above. Measured on branch `perf/node-drag` (MetalUI `dc6528c`)
with headless harnesses that drive the real `AppRoot` (they need `@testable import MetalUI`, gap M6-e, so they
aren't checked in): a window-like frame loop (one `StateTable`, `ShapingCache`, `GlyphAtlas` and `AnimationStore`
kept across frames, 1440 × 900 at 2×) and a real `Window` over a headless `PlatformWindow`, a drag delivered as
`.mouseDown`/`.mouseDragged` events with one display-link tick each. No GPU work is included. The machine was
loaded, so timings are ±20%; the pixel counters are exact. MetalCreator's own share of a drag event is small and
was checked separately: the model step (`EditorModel` → `DocumentModel.perform(.batch([.move]))`, coalesced) costs
0.03–0.06 ms, the app's scene refresh it wakes 0.05–0.1 ms (nothing is re-evaluated, `ViewportModel.show` and
`showHandles` aren't called, the viewport's `renderKey` doesn't change, so the `MetalView` doesn't redraw;
`NodeDragTests` pins this), and building the views' inputs (wires, draw order, node shapes and rows, the inspector
page) 0.19 ms release / 0.55 ms debug for the 20-node §7.2 bracket. The window idles (0 frames in 30 ticks) before
and after a drag, and draws exactly one frame per drag event.

| Per drag event (input + build + paint) | Circle only, debug | Circle only, release | Bracket (20 nodes), debug | Bracket, release |
|---|---|---|---|---|
| Today (selection glow on the dragged node) | 631 ms | 17 ms | 915 ms | 39 ms |
| Glow modifier given a zero colour (measurement only) | 30 ms | 3.2 ms | 140 ms | 15 ms |
| Frame with nothing moving (cache hits) | 10.8 ms | 2.1 ms | 58 ms | 13 ms |

- **PERF-a. A shadow is re-rasterized and re-blurred on the CPU every frame its content moves.** `NodeView` draws
  the selected node's glow as `.shadow(color: accent.opacity(0.7), radius: 10)` over the whole node. Per SH5 every
  leaf gets its own shadow: 9 for a Circle node, 21 for an Extrude. Each goes through `Frame.shadowImage` →
  `shadowCoverage` (`silhouette` per primitive, then `BoxBlur.blur`) → `RasterCache.tint`. The coverage `RasterKey`
  holds `full` (the composed affine, translation included), the leaf primitives' absolute bounds and the clip from
  `RasterPlacement`, so moving the node by one point misses every entry, and so does panning the canvas or resizing
  the panel. Evidence, from the frame loop and `AnimationStore.rasters`:
  - The node still: 0 px blurred and 0 px rasterized per frame. The node moving 2 pt per frame: 500,904 px blurred,
    231,177 px rasterized and 9 new tinted textures per frame (Circle); 584,000–797,000 px blurred (bracket node).
  - `NodeView` alone, selected: 637 ms per frame moving against 1.8 ms still (debug); 13.7 ms against 0.43 ms
    (release). Unselected (the glow's colour is clear, so `shadowImage` returns early): 1.6–1.8 ms either way.
  - Release `sample` of the moving loop: `BoxBlur.blur` about 70% of the frame, `RasterCache.tint` about 14%.
  - The silhouettes alone cost too: radius 0 with the 0.7 colour (no blur) still takes 94 ms debug / 5.6 ms release
    per drag event for the Circle node, against 30 / 3.2 ms with a clear colour.
  - Each miss also makes new `ImageTexture` identities, so the renderer uploads 9–21 new textures per frame (not
    measured headless).
  The debug build is about 45× slower than release here, and `swift run` builds MetalUI in debug, so the user saw
  about 1.5 frames per second.
  Proposed fix: key the coverage translation-free. Split `full` into its linear part and its device-pixel
  translation, key on the linear part, the fractional translation (quantized to 1/4 px if needed) and the leaf's
  geometry relative to its own origin, rasterize unclipped (or clipped to a translation-relative rect), and crop to
  `placement.clip` after the lookup. Place the cached mask at the new integer offset. Whole-pixel moves and pans then
  hit the cache, and so does the tinted texture, so no re-upload either. Separately, `BoxBlur` and the silhouette loops
  could use unchecked buffer access or vImage (`vImageBoxConvolve_Planar8`) on Apple platforms. MetalCreator's
  selection glow is being removed on another branch, but any shadow over moving content hits this.
- **PERF-b. Every observed change rebuilds, lays out and paints the whole window.** With nothing moving and every
  raster cached, a frame of the bracket graph (20 nodes, one selected) costs 54–58 ms debug / 12–13 ms release,
  about 0.5 ms per node in release and 2.5–3 ms in debug. A Circle-only graph costs 10.8 / 2.1 ms. Of that,
  MetalCreator's view inputs are 0.55 / 0.19 ms (above). A release `sample` puts about 43% in `requestLayout`
  (the `NodeView` subtrees alone about 33%) and the rest in paint, spread over dictionary lookups, retain/release
  and generic-metadata lookups inside MetalUI. A drag invalidates `Graph`, which every node view reads, so this
  repeats on every pointer move: 15 ms per drag event for the bracket in release, with no glow, is over a 120 Hz
  frame (8.3 ms) and close to 60 Hz. Wanted: rebuild only what changed. SwiftUI re-runs only bodies whose
  dependencies changed and reuses unchanged subtrees. For MetalUI that could be per-`Component` observation scopes
  that skip an unchanged subtree and reuse its last layout and paint, or `EquatableView`-style skipping for a
  component whose stored inputs compare equal. MetalCreator can then pass each `NodeView` value inputs, as it already
  does.
  **Measured by M7 (2026-10-09, release; the numbers are in docs/verification/performance.md, "Results" and "Why
  the open verdicts are MetalUI's to fix").** Spec §7.3's targets meet this gap twice. Orbiting the bracket changes only the
  camera, yet the window's CPU frame with the graph panel shown is several times the frame with it hidden, close to
  the 60 fps budget: every orbit step rebuilds the panel's nodes. Zooming the 50-node graph out until every node is in
  view costs about the budget, so canvas culling (which brought panning well inside the budget) can't help there;
  MetalCreator's level of detail (no rows below half zoom) takes a share off such a frame (its figure is in
  performance.md, from a probe at another load), and what is left is MetalUI's rebuild of nodes that didn't change.
  Both verdicts are not judged yet (the recorded run was not idle); a miss on an idle run waits for C14.
  **Fixed by MetalUI C13** (merged to MetalUI master ebcf3c7, PR #63, rulings PF-A…PF-N): shadow, blur, path and gradient
  rasters are cached apart from position, so a node dragged by whole device pixels reuses its texture (MetalUI measured
  20 shadowed nodes at 2×: 9 new textures a frame before, 0 after). MetalCreator adopts it with no code change; the
  node-drag and pan numbers in `docs/verification/performance.md` wait for the idle benchmark re-run.
  **Partly fixed by MetalUI C14 slice 1** (merged to MetalUI master e85cb07a, PR #82, record §104, rulings IV-A…IV-Q;
  adopted by plan `2026-10-13-adopt-c14`). Two parts landed. The layout memo is automatic (a frame whose layout inputs are
  structurally unchanged restores the layout instead of measuring again) and needed no code here. `Component.equatable()`
  is opt-in: a component that is `Equatable` skips its `content` getter while its value and its `@State` are unchanged, and
  re-evaluates when an `@Observable` property its last evaluation read changes. Only the getter is saved: the build
  recursion, prepaint and paint of the content still run (spec §2 of the MetalUI design; C14-b will retain subtrees), so
  nothing is claimed about time. A component that declares `@Environment` is refused (it evaluates every frame and is
  counted in `FrameWork.contentRefusals`; divergence 346, carried as C14-c). So the canvas's views stopped reading the
  `ThemeStore` environment: `CanvasLayers` (the one canvas view that still reads it) makes the `Palette` and passes it down
  as a value, and `NodeView`, `NodeHeaderView`, `NodeRowView`, `StatusBadgeView`, `SocketLayer`, `WireView`,
  `CommentFrameView`, `StickyView` and `CommentHandleView` are `Equatable` with every input a stored property (the
  synthesized `==` covers them; `expectEqualityCovers` fails when one gains a property its test has no variant for).
  `CanvasLayers` applies `.equatable()` to each node, wire, note and frame, and the node applies it to its header, rows,
  badge and socket layer. Counted in the app's real window (`CanvasContentSkipWindowTests`, `FrameWork.contentEvaluations`
  / `contentSkips` / `contentRefusals`): a node drag move evaluates the dragged node's view and its wires' views and
  skips every other node, wire and comment; a theme change evaluates every view (they all carry the palette) and draws the
  colours a window that started in the theme draws; a selection change evaluates the node that lost it and the one that
  gained it; a node's badge follows its evaluation state; each incremental frame draws the picture a full re-evaluation
  draws. **Not measured:** the drag bench's milliseconds. A timing re-take needs an idle Mac (the machine was loaded); it is
  owed, and nothing here is recorded as measured. **C14b-2 adopted (MetalUI b50a1902, record §110, 2026-10-14):** an unchanged outermost
  `.equatable()` occurrence skips its build recursion, its layout rows are grafted and its prepaint and paint replay, so a
  steady frame counts 11 `contentSkips` (one per outermost node, wire and comment, no longer the views inside the nodes),
  11 `retainedGrafts` and 0 evaluations. **C14-c adopted (MetalUI 41a2180f, PR #96, record §120):** an `.equatable()` component that reads `@Environment` is skipped and retained (replay and graft) while the values it read are unchanged (a `Type.self` object by instance plus the observation session over the properties read; an Equatable key by `==`; a reference by identity); closures and `@FocusState` are still refused (divergence 346 narrows to those). `BoxSelectionView`, the one canvas view that read the environment, is now `.equatable()` (`theSelectionBoxIsSkippedWhileItsRectAndTheThemeAreUnchanged`); the other canvas views keep taking the `Palette` by value. **F3 (MetalUI fa6464ba, PR #101):** on SDL (Linux, Windows) a skipped `BoxSelectionView` kept the old theme's colours after a theme change, because the memo invalidation was ordered by `Thread.isMainThread`; fixed, pinned by the strict `theSelectionBoxIsSkippedWhileItsRectAndTheThemeAreUnchanged` (compares the box with a fresh window in the new theme). **Still open:** the timing; the rest of PERF-b (M7's orbit-with-the-panel-shown and zoom-out-50-nodes verdicts wait for it and for an idle run),
  and `CanvasLayers` itself still evaluates on every graph change because it reads the model (it builds each visible
  node's `NodeRowModel`s and every wire's geometry each time).

## Hit by editor polish (floating palette, node library), 2026-10-08

Labelled EP-a… so they don't clash with the labels above. Checked against MetalUI `c62d6ba` (C7 merged). Two
things the design expected to be gaps are not. Tooltips: `.help(_:)` (ruling `MN-P`, after the pointer rests 1 s)
shows a library type's inputs → outputs. The library's drag: each row's one `DragGesture(minimumDistance: 0,
coordinateSpace: .global)` reports window points (C7), so the release is mapped onto the canvas with the host's
placement, no row frame needed, and the model tells a click (under 10 pt) from a drag. MetalUI's drag and drop
(`draggable(_:)`, `dropDestination(for:action:isTargeted:)`, rulings `DN-*`) is deliberately not used: a draggable
that leaves the window becomes a system drag (`NSDraggingSession`, divergence 101), which the design ruled out, and
it starts on any move with no slop, ahead of a click (`DN-D`).

- **EP-a. No element frame in window coordinates, no hover coordinate space, and no window size** (adds to M4-a).
  The add-node palette floats over the window with its top-left corner at the pointer and flips at the window's right
  and bottom edges, so it needs the pointer in window points and the window's size; a click on a library type adds it
  at the visible canvas's centre, so it needs the canvas's size. Gesture values can be in window points
  (`DragGesture(coordinateSpace: .global)`, `SpatialTapGesture`, C7), which the library's drag uses, but the palette
  opens from the hover pointer: `HoverPhase.active` is element-local only, nothing reports an element's frame
  (no `onGeometryChange`), and nothing reports the window's size. Stopgap: the panel's insides
  are computed (`GraphPanelLayout`; the header and the library are framed to it), and the host reports the panel's
  frame and the window's size through `EditorModel.placement`: the app from `AppLayout.graphPanelFrame` and the
  viewport's recorded draw size (the viewport fills the window, M4-a), `GraphPanelPreview` from a window kept at one
  size (`PreviewLayout`). Known limits: before the viewport's first draw the palette opens at the canvas-local point
  unflipped; resizing the window while the palette is open leaves it where it opened; a refusal line under the
  canvas makes the "visible centre" half a line low. Wanted: `onGeometryChange(for:of:action:)` with a global or
  named coordinate space (SwiftUI's `.global`, `coordinateSpace(_:)`), a coordinate space for `onContinuousHover`'s
  location, and the window's size in the environment.
  **Fixed by MetalUI C15** (master 0abce86, PR #66) **and adopted** (plan `2026-10-12-adopt-c15`): `GraphPanel` reports
  `PanelPlacement(window:, panel:)` from `onGeometryChange` (`proxy.frame(in: .global)`) and `@Environment(\.windowSize)`
  into `EditorModel.panelPlacement`, so `EditorModel.placement`, `AppLayout.graphPanelFrame`, `AppModel.panelPlacement(inWindowOf:)`
  and `GraphPanelPreview`'s `PreviewLayout.placement` are gone, and the viewport's recorded draw size is not involved (gap
  M4-a). The palette opens at `EditorModel.pointerWindowLocation`, the canvas container's
  `onContinuousHover(coordinateSpace: .global)`. The known limits are gone: the palette opens correctly before any draw
  (`itOpensWithItsTopLeftCornerAtThePointerWhateverTheViewportHasDrawn`: this window never draws one), the visible centre
  reads the measured canvas, which the refusal line shortens, and a resize while it is open re-places it
  (`resizingTheWindowWhileOpenKeepsItInside`). The panel's frame is the panel's own, so it is right in any host.
  `PanelPlacement.window` is kept (a headless window pins that `\.windowSize` arrives: `theEditorIsToldWhereItsCanvasIs`),
  but nothing in `Sources` reads it now: MetalUI flips the palette itself (gap EP-b).
- **EP-b. No plain anchored overlay that dismisses on an outside press.** `.popover` is placed against its anchor
  and dismissed by an outside press or Escape (`MN-N`), but it draws its own chrome (the `.surface` panel, border and
  default shadow, a per-frame cost over moving content, PERF-a) and anchors to an element's edge, not to a point.
  The palette wants glass chrome, its top-left corner at the pointer, no shadow. Stopgap: the host draws
  `SearchPaletteOverlay` last in its root `ZStack` (in the app inside `PaletteDock`, which contributes the `Panel`
  key context so F, + and − type into the search field); a transparent backdrop with an empty `DragGesture` and a
  claiming `.onScrollWheel` keeps a press or a scroll on the palette's padding from reaching the canvas, the
  inspector or the viewport beneath; a press of any button outside is read from `Window.onInput`'s `.mouseDown`,
  `.rightMouseDown` and `.otherMouseDown` (`GraphPanelInput.handle(_:)` → `EditorModel.windowPressed(at:)`). Known
  limits: a press into a text field or onto a slider, and a right-click that opens the viewport's context menu, are
  claimed before `onInput`, so they don't close the palette (Escape, a canvas press, or any other press does); a
  pinch over the palette does nothing: the palette is the pinch's target (`CI-D`) and nothing on its chain takes a
  pinch (`PaletteDock` is drawn beside the graph panel and the viewport, not inside them), so it stays open. Wanted: a chrome-less popover style (SwiftUI's
  `.presentationBackground(.clear)` / a plain `popoverStyle`) with a point anchor (`attachmentAnchor: .point(_:)`),
  or an outside-press callback for an overlay.
  **Fixed by MetalUI C15** (master 0abce86, PR #66) **and adopted** (plan `2026-10-12-adopt-c15`). The call is
  `.anchoredOverlay(isPresented:at:in:anchor:content:)` (the summary row first spelled it with `attachmentAnchor:`, which
  is `.popover`'s): `SearchPaletteOverlay` puts `SearchPaletteView` (its own glass, no shadow) at the palette's window point
  (`in: .global`, `anchor: .topLeading`, the pointer). `EditorModel.windowPressed`, `paletteFrame`, `PalettePlacement`,
  `PaletteLayout.windowMargin`, the palette's backdrop (the empty `DragGesture`, the claiming `.onScrollWheel`) and the
  `.mouseDown`/`.rightMouseDown`/`.otherMouseDown` cases of `GraphPanelInput.handle(_:)` are gone. The known limits are
  fixed, each pinned through the window (`PaletteOverlayWindowTests`): a press into a text field closes it and the field
  gets the focus, a right-click that opens a context menu closes it and the menu opens, any outside press (primary,
  right, middle, on the canvas, the viewport) closes it, Escape closes it with its field focused and leaves the selection alone
  (`PaletteOverlayWindowTests.escapeClosesItAndLeavesTheSelectionAlone`), a press, a scroll or a pinch on it reaches nothing
  beneath, and F, + and − still type into its field. Behaviour that differs from the stopgap: MetalUI clamps with no
  margin, so a palette at the window's edge is flush with it (the stopgap kept `PaletteLayout.windowMargin`, 8 points);
  a pinch over it still does nothing and it stays open (C15 swallows presses, wheel and drops, not pinches, and the
  stopgap's note held too: GI-7).

## Hit by packaging, 2026-10-09

Labelled P-a… so they don't clash with the C7 items, M4-a…, M5-a…, M6-a… or PERF-a….

- **P-a. No list of the third-party code a MetalUI app links.** A packaged app has to carry the notices of the code
  compiled into it. MetalCreator's release binary contains MetalUI's vendored stb_image (`CStbImage`, MIT or public
  domain; `nm` finds 92 `stbi_` symbols), and other products or traits could add FreeType, HarfBuzz, SheenBidi or
  libunibreak. Which vendored code each MetalUI product links on macOS isn't written down, so
  `scripts/package-app.sh` bundles the licences of the Homebrew libraries only. Wanted: in MetalUI's
  `docs/packaging.md`, or a `THIRD-PARTY-NOTICES` file, a list per platform and trait of the vendored code each
  product links and where its licence file is. **Fixed in MetalUI 67a579e** (`THIRD-PARTY-NOTICES.md`, "Third-party
  notices" in its `docs/packaging.md`): on macOS with the default text system only stb_image is linked, and
  `scripts/package-app.sh` copies `THIRD-PARTY-NOTICES.md` and `Sources/CStbImage/LICENSE` into
  `Contents/Resources/Licenses/MetalUI/` (checked by `scripts/verify-app.sh`).
- ✅ **M6-d, now fixed (adopted, plan `2026-10-09-adopt-c8`; human checks AS-6 and AS-7).** **M6-d, now visible.** The packaged app declares `.mcgraph` (owner, exported type), so a double-click in Finder
  opens MetalCreator, but not the file: no open-document event reaches the app (human check P2).

## Hit by the node library's overlap fix, 2026-10-09

Labelled LF-a… so they don't clash with the labels above. Checked against MetalUI `67a579e`.

- ✅ **Fixed in MetalUI 0b400b4 (PR #58, ruling GX-X; the known issue in `aNodeAboveTheCanvasNeverCoversTheHeader` is
  gone).** **LF-a. A clip pushed inside an `offset` or a uniform `scaleEffect` forgets the clip outside it.** A node on the
  graph canvas is `NodeView` (`.clipShape(RoundedRectangle)` then `.offset` to its place), inside the canvas's
  `ZStack { … }.scaleEffect(zoom).offset(pan)`, inside the canvas's `.clipped()`. Panned past the canvas's top edge,
  the node's body and header paint outside the canvas: over the node library (docked left, the strip across the
  canvas's top; docked at the bottom, the column at its left) and over the panel's header. Its sockets and border,
  which have no clip of their own, are cut at the canvas's edge as they should be. Cause, read from the source: a
  translation or uniform positive scale is a *flattening* render effect (`Frame.paintWithRenderEffect`), which leaves
  `clipBase` alone, so a clip pushed inside it is intersected with the outer clip in the content's **pre-effect**
  space (`pushClip`); `RenderEffect.apply(to:flattens:outer:)` then maps that `contentMask` (it is `innerMask`) by
  the effect and never cuts it by the clip in force at the scope's entry. The outer clip moves with the content.
  Non-flattening effects (rotation) split the clip at entry and keep an outer mask, so they're right. Minimal
  reproduction (`renderFrame`, 200 × 200, scale factor 1):
  ```swift
  ZStack(alignment: .topLeading) {
      Color.red.frame(width: Pixels(40), height: Pixels(40)).clipped().offset(x: Pixels(0), y: Pixels(-60))
  }
  .frame(width: Pixels(100), height: Pixels(100)).clipped().padding(Pixels(50))
  ```
  The red rect is at (80, 20) 40 × 40 with `contentMask` (80, 20) 40 × 40, so it paints 30 px above the clip at
  y = 50; without the inner `.clipped()` its mask is (50, 50) 100 × 100, as it should be. `.scaleEffect(4)` in place of
  the offset gives the same: bounds and mask (20, 20) 160 × 160 against the clip (50, 50) 100 × 100. Wanted: a clip
  pushed inside a flattening effect is cut by the clip in force at the effect's entry after it is mapped (as an
  `innerMask` primitive's mask is mapped), in paint and in prepaint (hitboxes). Meanwhile: the graph panel draws the
  node library after the canvas (`GraphPanelBody`), over the room the canvas is inset from, so a node goes under the
  library's opaque background; that order is right regardless and stays. Still broken until the fix: a node panned
  past the canvas's top shows over the panel's header (which has no opaque fill), and one panned past the panel's
  edge shows over the glass padding and beyond it. Pinned: `aNodeAboveTheCanvasNeverCoversTheHeader` (a known
  issue; it starts failing as "Known issue was not recorded" once MetalUI fixes this, and the `withKnownIssue` goes).
- ✅ **Fixed in MetalUI 9ad2254 (PR #60, ruling GX-Y; the known issue in `aNodeAtANegativeCanvasPositionDrawsWhole`
  is gone).** **LF-b. A clip inside nested flattening effects is cut by the outer clip in the wrong space (regression in MetalUI
  0b400b4, the LF-a fix).** A node whose canvas position is negative (left of or above the canvas's origin before the
  pan and zoom), panned wholly into the canvas, paints only the slice of its header and body right of (and below) the
  canvas's edge moved by the pan: the rest shows the canvas background, while its border and sockets (no clip of their
  own) draw whole. A node laid out past the canvas's right or bottom edge (beyond the canvas's size, before the pan)
  and panned in loses its right or bottom part the same way, or vanishes. On MetalUI 67a579e the same nodes drew whole
  (their masks were the node's own clip, uncut: LF-a's leak). Cause, read from the source: each flattening scope cuts
  the masks pushed inside it by its `outer`, the clip in force at its entry, right after its own map
  (`Frame.insertThroughScopes` → `cutToEntryClip`). For the node's `.offset`, nested in the canvas's
  `.scaleEffect(zoom).offset(pan)`, that entry clip is the canvas's `.clipped()`, pushed **outside** the enclosing
  scopes, so in window space; it is applied in the enclosing scopes' content space (before zoom and pan) and then
  moved by them. Effective mask: the node's clip ∩ the canvas clip mapped by the zoom and pan, so the cut sits at the
  canvas's edge + pan. LF-a's nested test (`aClipInsideNestedFlatteningEffectsIsCutByTheClipOutsideBoth`) keeps its
  bar inside the outer clip in every space, so it can't see this. Wanted: a nested flattening scope cuts only by the
  clips pushed inside the enclosing flattening scope (when none has been pushed since that scope's entry, by nothing:
  the enclosing scope's own cut covers it). Minimal reproduction (MetalUI's `RenderEffectTests` harness:
  `effectFrame`, 200 × 200, scale factor 1; `fxBar(40, 40)` is `Color(.accent).frame(width: 40, height: 40)`; the
  LF-a stage is `ZStack(alignment: .topLeading) { inner }.frame(width: 100, height: 100).clipped().padding(50)`):
  ```swift
  lfaStage(fxBar(40, 40).clipped().offset(x: px(-60), y: px(0)).offset(x: px(60), y: px(0)))
  ```
  The bar is at (80, 80) 40 × 40, wholly inside the clip (50, 50) 100 × 100, but its `contentMask` is (110, 80)
  10 × 40, so only its right 10 px paint; wanted (80, 80) 40 × 40. Without the inner `.clipped()` the mask is
  (50, 50) 100 × 100, as it should be; on 67a579e this tree gives (80, 80) 40 × 40. The canvas's shape gives the same:
  `lfaStage(ZStack(alignment: .topLeading) { fxBar(40, 40).clipped().offset(x: px(-60), y: px(0)) }
  .scaleEffect(1, anchor: .topLeading).offset(x: px(60), y: px(0)))` → mask (110, 80) 10 × 40; with
  `.scaleEffect(0.5, anchor: .topLeading)` the bar is at (110, 80) 20 × 20 and its mask (125, 80) 5 × 20 (wanted the
  bar's bounds). In MetalCreator (`CanvasClipRenderTests`, panel 900 × 600, scale 2, canvas at (10, 46)): a Rectangle
  node at canvas (−100, 0), pan (150, 0), zoom 1, paints at (60, 46) 168 × 136 pt with its body's mask (160, 46)
  68 × 136 pt (device (320, 92) 136 × 272); at zoom 1.5 at (10, 46) 252 × 204 pt, mask (160, 46) 102 × 204 pt. Not a
  window-position effect: the panel's offset in the window, the dock and the selection don't matter. Pinned:
  `aNodeAtANegativeCanvasPositionDrawsWhole` (a known issue; it starts failing as "Known issue was not recorded" once
  MetalUI fixes this, and the `withKnownIssue` goes).

## Hit by the Themes milestone, 2026-10-09

Labelled TH-a… so they don't clash with the labels above. Checked against MetalUI `67a579e`.

- **TH-a. Menu content can't be evaluated outside MetalUI.** View ▸ Theme is built from the store each time it
  opens (the built-ins, a divider, the custom themes, a divider, Edit Themes…), and a test should check what it lists,
  which item is checked, and that choosing one runs its action. `MenuContent`'s only requirement is SPI and
  `MenuNode` is internal (`MN-D` item 1), so a client test can't read a `CommandMenu`'s or a `Menu`'s items. Stopgap:
  `ThemeMenu.sections(_:)` returns the themes it lists, which `ThemeMenuTests` checks; the builder only turns them into
  items. Wanted: a public read-only evaluation of menu content (titles, enabled, `isOn`, shortcut, and a way to run an
  item), or one in a test-support product (with M6-e's headless window).
  **Fixed by MetalUI item 8** (master 280d706: `MenuEvaluation`, `TestApp.menuBar`, `performMenuBarItem`) **and adopted**
  (plan `2026-10-12-adopt-test-harness`): `ThemeMenuEvaluationTests` evaluates `ThemeMenu.items` as a window does at the
  menu's open and checks what it lists (built-ins, divider, custom themes, divider, Edit Themes…), which item is checked,
  and that choosing one shows the theme and Edit Themes… opens the editor; it also reads View ▸ Theme from the app's
  menu bar (`AppCommands`) and runs an item through `performMenuBarItem`, which restyles the window. `ThemeMenu.sections(_:)`
  stays: it is the list the menu is built from, and `ThemeMenuTests` keeps pinning it.

## Hit by the sketch editor (S5a), 2026-10-09

Labelled S5-a… so they don't clash with the labels above.

- **S5-a. No modifiers on a hover (and, as GI-a, on a tap).** Sketcher spec §8: holding ⌘ suppresses constraint
  inference while drawing (a line's end snapping horizontal or vertical), and the rubber band previews what a click
  would infer, so both the click and the hover need the modifiers held. The tap half is the graph-input track's
  **GI-a** (`SpatialTapGesture.Value` has only `location`), one request with this one. What S5-a adds is the hover:
  `onContinuousHover`'s phase carries no modifiers, and nothing reports a modifier change while the pointer is still
  (SwiftUI apps on macOS read `NSEvent.modifierFlags` or `onModifierKeysChanged(mask:initial:_:)`).
  `DragGesture.Value.modifiers` (C7's `CI-G`) covers drags only. Stopgap: none. `ViewportModel.click(at:modifiers:)`
  and the editor take modifiers, and `ViewportView` passes `[]`, so ⌘ doesn't suppress inference yet (human check
  S5-3 records it). The Select tool's clicks toggle membership instead of needing ⇧. Wanted, as one request with GI-a:
  tap modifiers (GI-a), and modifiers on hover or SwiftUI's `onModifierKeysChanged(mask:initial:_:)`.
  **Fixed by MetalUI C16** (master a720fba, `IF-B`, `IF-D`: `SpatialTapGesture.Value.modifiers` and
  `onModifierKeysChanged(mask:initial:_:)`, which also fires while the pointer is still and reports the keys released when
  the window stops being key) **and adopted** (plan `2026-10-12-adopt-c16`): `ViewportView` watches ⌘ only
  (`ViewportModifiers.hoverMask`, so ⇧ and ⌥ wake nothing) and calls `ViewportModel.modifiersChanged(_:)`, which replays
  the tool's last hover with the modifiers held (`ViewportTool.pointerMoved(to:modifiers:projector:)`); the sketch editor's
  rubber band and inference glyphs drop the snap while ⌘ is held, with no mouse move, and a click carries ⌘ from its tap
  (GI-a). The Select tool keeps toggling membership (user decision U2). Human check C16-2 answers S5-3's "known".

## Hit by the sketch editor (S5b), 2026-10-09

- **S5-b. A drag's value has no click count, so the graph canvas can't see a double click.** Sketcher spec §8: a
  double click on a Sketch node opens its sketch. The canvas's clicks come from its one
  `DragGesture(minimumDistance: 0)` (GI-a: a tap's value has no modifiers), whose `Value` has no click count, though
  MetalUI's platform event has one (`MouseEvent.clickCount`, AppKit's, which honours the user's double-click speed).
  `SpatialTapGesture(count: 2)` recognises a double tap, but beside the zero-distance drag the two compete in the
  gesture arena (whether `.simultaneousGesture` lets both recognise can't be checked from a client without a headless
  window, M6-e), and its sequence waits MetalUI's fixed 0.33 s (`tapSequenceDeferral`), not the user's setting.
  Stopgap: `EditorModel+DoubleClick` pairs two plain clicks on one node itself, at most 0.4 s
  (`doubleClickInterval`) and 4 points (`doubleClickSlop`) apart, with an injectable clock. The values are the groups
  spec's (`2026-10-09-selection-groups-comments-design.md` §6: "two primary clicks within 0.4 s and 4 pt with no
  modifiers"), not macOS's 500 ms default, so the groups editor shares this one recogniser. **The same request as the
  groups spec's "Canvas double-click (GI-a, MetalUI C16)" (§8)**: one MetalUI request, C16, covers both; S5-b is this
  file's record of it. Wanted: `clickCount` on `DragGesture.Value` (the press's `MouseEvent.clickCount`), as
  SwiftUI-on-AppKit apps read `NSEvent.clickCount`; then the model reads the count, the user's double-click speed is
  honoured, and the stopgap goes. Human check S5b-7 records it. Sent to the MetalUI session with this entry.
  **Fixed by MetalUI C16** (master a720fba, `IF-C`: `DragGesture.Value.clickCount`, the press's, the same in every value of
  one press) **and adopted** (plan `2026-10-12-adopt-c16`, user decision U1): `GraphPanelInput` passes the press's count and
  `EditorModel` pairs a click counted 1 with one counted 2 on the same target (a node's body, a note, a frame's title bar,
  no modifiers on either); `RecentClick`, `EditorModel.now`, `doubleClickInterval` (0.4 s), `doubleClickSlop` (4 pt) and
  the tests' `TestClock` are gone, so the user's double-click speed decides. Human check C16-3.

## Hit by M7 (measure and record), 2026-10-09

Labelled M7-a… so they don't clash with the labels above. Checked against MetalUI `2155f1e`.

- **M7-a. `ForEach` names an element by its id's description, so ids that print alike drop elements.** The graph
  canvas draws its nodes with `ForEach(nodes, id: …)`. A `NodeID` is a UUID that prints only its first 8 hex digits
  (short, for messages), so two nodes whose UUIDs began alike drew as one: MetalUI produces only the first element
  whose id is equal **in value or in description** (`DD-L`, divergence 79, pinned on purpose by
  `aForEachWhoseIDsCollideInDescriptionProducesOnlyTheFirst`), where SwiftUI tells `Hashable` ids apart. Real nodes
  collide rarely (random UUIDs), but tests that number their nodes (`00000000-…-000000000001`) lost every node after
  the first. Fixed in MetalCreator without a stopgap: the canvas keys nodes and ⌥-drag ghosts by the whole UUID
  (`id: \.id.rawValue`, `CanvasIdentityRenderTests`), which stays right if MetalUI changes. Wanted: identity by
  `Hashable` equality alone, as SwiftUI; or, failing that, a debug-build warning when a `ForEach` drops an element,
  since today it drops it silently.
  **Fixed by MetalUI C20** (master 5f35df6, PR #68): `ForEach` tells ids apart by `Hashable` equality, as SwiftUI does;
  ids equal as values still produce only the first. Nothing to adopt: keying by the whole UUID stays correct.
- **M7-b. No warm headless frame to measure.** Spec §7.3's targets are measured headless
  (`Tests/CreatorAppTests/Bench`, docs/verification/performance.md). The only public way to draw the app's window
  without a screen is `renderFrame`, which draws a fresh window's first frame each call: no state table, text
  shaping cache or raster cache survives to the next, so every number is a cold-frame upper bound. PERF-a and PERF-b
  were measured with a warm frame loop and a headless `Window`, but those need `@testable import MetalUI` and aren't
  checked in. Stopgap: cold frames, labelled as an upper bound. Wanted, as one request with M6-e: a public headless
  window (or a frame renderer that keeps its caches across frames) that a client can drive with input and time,
  including the display link's pacing.
  **Fixed by MetalUI item 8** (master 280d706: a `TestWindow` is one `Window` for its life, `lastFrameWork`/`frameWork`
  count the work of each frame) **and adopted for counts** (plan `2026-10-12-adopt-test-harness`): `WarmFrameTests` opens
  the editor with `recordsLayout: false` and pins what is stable on any machine, never a time: an idle window draws no
  frame at all, a warm redraw uploads no atlas pixels, rasterizes and blurs no pixels and makes no texture, and a second
  unchanged frame does exactly the work of the first. It does **not** pin zero layout work: a forced redraw of the
  whole window re-measures it (hundreds of layout cache misses at 1440 × 900), which is PERF-b (C14 slice 1 adopted, C14-b
  queued), so the test leaves that number to PERF-b's own adoption. Not done: moving `Tests/CreatorAppTests/Bench`
  onto the warm
  window (the release benchmark is never run in this plan); `docs/verification/performance.md` still says cold frames.

## Used again by the C10 adoption, 2026-10-09

- **M6-e and M7-b, used again.** The C10 adoption's two animations can be seen only at rest from a test: `renderFrame`
  draws one frame at time zero with a fresh animation store, and a `Frame`'s timestamp and `AnimationStore` are
  internal. The refusal shake's motion is tested through the public `KeyframeTimeline` at injected times, the
  spinner's through its still frame, and what a real window does (the shake running on a new refusal, the spinner
  turning, a slider's `onEditingChanged` pairing) is human checks C10-2 to C10-4. Stopgap: none beyond that. Wanted,
  with M6-e: a public headless window, or `renderFrame` taking a timestamp and returning its animation store, so a
  test can tick a `keyframeAnimator` and a `ProgressView` and press a `Slider`.
  **Fixed by MetalUI item 8, partly adopted** (plan `2026-10-12-adopt-test-harness`): `RefusalShakeWindowTests` moves the
  window's clock by hand and reads the frames (a refused node is 6 points out at 0.05 s, 6 across at 0.15 s and home at
  0.25 s, only that node moves, and a second refusal shakes again) and `InspectorSliderWindowTests` drags the inspector's
  real slider (one drag is one "Change Width" step, two drags are two). Not adopted: the spinner turning, because a
  node can be held mid-evaluation only by a kernel that waits, which no test kernel does; human check C10-3 stays.

## Hit by the C10 adoption, 2026-10-09

Labelled C10-a… so they don't clash with the labels above. Checked against MetalUI `2155f1e`.

- **C10-a. No backdrop blur behind a material.** Spec §6.1 wants the floating panels (graph panel, inspector, top bar)
  to blur the 3D viewport behind them. MetalUI's `Material` is a flat tint fitted to SwiftUI's (divergence 166) and
  `.blur(radius:)` blurs a view's own pixels, leaving a `MetalView` unblurred (divergence 167), so nothing blurs what is
  behind a panel, and the viewport behind MetalCreator's panels is a GPU surface a CPU blur could not read
  (`LK-L` item 4, deferred as C10-c in `LK-A`). Stopgap, and the look we ship: `GlassPanel` fills with the theme's
  translucent `glass` tint and a 1-pt hairline. Wanted: a backdrop blur that sees a `MetalView` beneath it (a pass split
  at each material on both renderers), usable as `.background(.ultraThinMaterial)`; until then the theme's own tint stays.
  Sent to the MetalUI session by the controller, 2026-10-09.
  **Fixed by MetalUI C21** (master d6a815c, item C21, record §94, rulings `BB-A` to `BB-T`): `.background(.ultraThinMaterial)`
  and the other five materials on a rounded rectangle, capsule or ellipse blur what MetalUI drew beneath them, a
  `MetalView` viewport included, with the material's tint composited on top. **Adopted** (plan `2026-10-12-adopt-c21.md`):
  every glass panel (`GlassPanel`: the graph panel, inspector, top bar, pick banner, Show graph button, palette and theme
  editor, and the sketch chrome through it) and the sketch editor's chips draw `GlassStyle` through
  `glassBackground(_:in:)`: the surface's material (`GlassSurface.thickness`), then the theme's `glass` role over it at an
  opacity lowered so that the pair hides what the role's opacity says (the role's colour, so a theme editor edit and
  Alucard's light glass still apply), then the hairline. `GlassFillTests`, `GlassBackgroundTests`, `ChipGlassTests` and
  `GlassBlursViewportTests` pin it (one backdrop record per panel, painted after the viewport's surface); the look over a
  moving viewport is human check group C21. What C21 leaves, MetalUI's divergences: 245 the blur sees only the window's own
  content (the viewport is that, the desktop is not); 246 no saturation lift (a blurred backdrop is plainer than SwiftUI's);
  247 the blur region is the shape's bounding box (a small panel, a chip, blurs only what is in its own box, edge-clamped);
  248 a material inside `.shadow`, `.blur` or `.compositingGroup()` draws flat (no panel here uses them,
  `aPanelHasNoImagesSoNothingIsRasterised`); Reduce Transparency is honoured since C27 (C21-b: MetalUI draws an opaque grey, the tint goes opaque). MetalUI's own human checks
  BB1 to BB6 are unrun; C21-1 and C21-3 are the first real-window sight of the blur over a viewport, and a result that
  looks like a MetalUI fault should be run against BB1 and BB2 in MetalUI's demo before it is logged here.

## Hit by adopting C8 (app shell), 2026-10-09

Labelled C8-a… so they don't clash with the labels above. Checked against MetalUI `70e9389`.

- ✅ **Fixed in MetalUI 930db4a (C22, PR #70: SwiftUI's `WindowDragGesture`), adopted (plan `2026-10-12-adopt-c22`), pending human
  check AS-5:** `WindowDragHandle` (CreatorStyle) is `Color.clear.contentShape(Rectangle()).gesture(WindowDragGesture())`. It fills the
  top bar's empty space (the label and the gap beside the controls; the sketch toolbar's too) and `AppRoot` lays one across the window's
  top for `AppLayout.windowDragStripHeight`. It wins the press over the viewport's gestures, which are cancelled when the drag starts
  (divergence 275); a click in it moves nothing and doesn't reach the viewport; a double click doesn't zoom. This entry
  predicted the failure below (the viewport's gestures form an arena over the band, so MetalUI's unclaimed-press drag never
  fired); C22 gives the band a gesture of its own that joins that arena and wins it. AppKit's real move is MetalUI's WD1–WD7
  and our AS-5.
  **C8-a. No window-drag region for a hidden title bar under a gesture-carrying view.** With
  `windowStyle: .hiddenTitleBar` MetalUI drags the window from a press in the title-bar band only when nothing claims
  the press: no opaque hitbox and no gesture arena (ruling AS-J, `Window.answerUnclaimedTitleBarPress`).
  MetalCreator's viewport fills the whole window (spec §6.1) and carries gestures over all of it
  (`ViewportView+Parts`: a `SpatialTapGesture`, three `DragGesture`s and a `MagnifyGesture`), so every press in the
  band, including one on the empty glass of the top bar (glass only paints, divergence 141), forms an arena, and the
  window can't be dragged by its top bar. Found by reading MetalUI 70e9389; human check AS-5 confirms or refutes it.
  Stopgap: none (a claiming view over the band would not drag the window either, and the viewport stays full-bleed).
  (Superseded: the hidden title bar is on, with C22's `WindowDragGesture`; see the first lines of this entry.)
  Wanted: a way to mark a region as the window's drag handle that wins over the gestures beneath it, as SwiftUI's
  `WindowDragGesture` / `.windowBackgroundDragBehavior(.enabled)` (macOS 15) or a `.windowDragArea()` modifier; the
  top bar's glass would carry it.

## Canvas comments (sub-project B)

- **CM-a. `TextEditor` has no commit key.** Canvas comments spec §7: a note's text commits on focus loss or ⌘↩.
  MetalUI's `TextField` has `onSubmit` (Return), but `TextEditor` has none: Return inserts a line break (ruling
  TI-H), and whether a ⌘↩ reaches the window's `onInput` fallback while a `TextEditor` is focused can't be checked
  without a headless window (M6-e). Originally (before C9): no stopgap, since a global ⌘↩ chord would work around the gap, so MetalCreator commits
  a note's text on focus loss only (a canvas press clears focus, M5-g; the model also commits on a selection change
  and on saving), and ⌘↩ is unbound. Wanted: C9 lets MetalCreator bind it with SwiftUI's own
  `.onKeyPress(.return) { press in guard press.modifiers.contains(.command) else { return .ignored }; commit();
  return .handled }` on the `TextEditor` (no MetalUI-only hook is needed). Status: answered: lands with C9. The gap
  was already sent to the MetalUI session by the controller. Logged with C9 (key and focus scoping), which owns the key
  handling.
  **Pinned through a real window (2026-10-12):** `CanvasTypingFocusWindowTests` types into the inspector's `TextEditor`
  and sends the primary-modifier Return (commits, one "Edit Note" step) and a plain Return (breaks the line).
  **Fixed by MetalUI C9** (KF-Z/KF-AA, merged to MetalUI master 0a9eb36): a Return with the commit modifier (⌘ on macOS, ⌃ elsewhere: `CommentKeys.commitModifier`) is not an editing key of a
  `TextEditor`, and an `onKeyPress(keys: [.return])` handler runs before the editor's keys, so
  `press.modifiers.contains(commitModifier) ? commit() : .ignored` commits on ⌘↩ (⌃↩ off macOS) while plain Return still breaks the line (no
  MetalUI-only hook was needed). **Adopted** (Comments typing plan Task 3): `CommentKeys.commitsNote` is that test, used by
  the inspector's note box (`CommentTextEntry`) and the canvas editor (`CommentEditorField`). The spec's CM Errata line
  "not on ⌘↩" is superseded (Errata (B: typing on the canvas)).

## Hit by the sketch editor (S5c), 2026-10-09

- **S5-c. A `MetalView` draw can't draw text, so labels anchored in the 3D scene are element-tree text, rebuilt on every
  camera change, and a text's size could not be asked.** Sketcher spec §8: a sketch's dimension values are shown in the view, at the dimension
  (`ViewportOverlay.labels`, drawn from `ViewportModel.overlayLabels(measuring:)`). They follow the camera (a pan, a zoom, the Look
  At onto the plane) and a sketch has dozens. MetalUI draws text only as elements in the tree, never inside a `MetalView`'s
  draw (`MetalDrawContext` offers the target, the command buffer, `clear(…)` and the scale factor, and no text), so
  `ViewportView` places one `ProposalText` per label from a function that reads the pose: the tree is rebuilt on every
  camera change (PERF-b's cost), and a camera animation doesn't rebuild it (M4-b), so the labels are hidden for the 250 ms
  Look At that opens a sketch. A text box's size couldn't be asked either, so the box was computed from the text (7 points a
  character, `PlacedLabel.size(of:)`, as the S5a readout chip's was), which clips a wide string and wastes room on a narrow one.
  **Measuring: fixed by MetalUI C23 and adopted** (merged to MetalUI master 7f891629, PR #73, record §99, rulings
  GT-A…GT-I, divergences 295 and 296; plan `2026-10-12-adopt-c23`): `@Environment(\.textMeasurer)` is a get-only `TextMeasurer`,
  and `measurer.resolve(Text or ProposalText).measure(in: proposal)` is the unrounded size layout gives the text. `ViewportView` and
  `PointerReadoutView` read it, wrap it as a `TextMeasure` (`TextMeasure+MetalUI.swift`: `ProposalText` in `.caption`, no wrapping) and
  hand it to the models as a parameter, so the placement stays in the models and a unit test passes a deterministic measure
  (`ViewportModel.overlayLabels(measuring:)`, `handleLabels(measuring:)`, `SketchEditorModel.readoutChip(measuring:)`,
  `inferenceChip(measuring:)`). A box is the measured width rounded up plus padding at each side; no fallback estimate is left
  (`PlacedLabel.size(of:)`, `PlacedLabel.characterWidth` and `ReadoutChip.characterWidth` are gone). The triad's axis names keep
  their fixed 16-point box: one capital letter, centred on a fixed spot, not an estimate from a length. Pinned:
  `TextMeasureWindowTests` (MetalUI's own `docs/testing.md` pattern: the real measurer equals the laid-out frame, and ten
  capital Ws get a wider box than the old estimate), `OverlayLabelTests`, `HandleLabelTests`, `ChipMeasureTests`.
  **Drawing text in a `MetalView` pass: deferred by MetalUI, and not needed.** MetalUI measured the element path first (GT-A:
  20 and 100 `Text` overlays over a `GPUSurface` cost linear in their number, with no raster or upload after the first frame)
  and deferred `MetalDrawContext.drawText` to C14's close-out (GT-F; the trigger is that after C14 a 100-label overlay still scales
  with N through anything but the labels' own paint and human check S5c-6 reports a missing frame budget). It recommends keeping
  labels as views over the surface, which is what MetalCreator does: that is the design, not a workaround. What is left of this
  gap's first complaint is not S5-c's: the tree rebuild on every camera change is PERF-b's (C14 slice 1 adopted, C14-b
  queued), and the hiding of the labels
  during the 250 ms Look At that opens a sketch is M4-b's (`TimelineView(.animation)` is on MetalUI master since C9 and is not
  adopted here: labels still hide while the camera animates, `ViewportModel.overlayLabels` and its test say so). Human checks S5c-6
  (the camera, and the trigger's frame budget) and C23 (the sizes). Not measured: a sketch with 20 or more labels pays the rebuild
  for each on every camera change; S5c-6 is where that is looked at, and the labels are not capped or culled by count (a silent cap
  would hide dimensions). Reported and answered by MetalUI (C23, GT-F); nothing outstanding from MetalCreator.

## Typing on the canvas (Comments typing plan), 2026-10-10

Labelled CT-a… so they don't clash with the C7 items 1–5 or the M4-a…, M5-a…, M6-a…, CM-a… entries.

- **CT-a. A press outside every key region resigns no focus, and nothing asks it to without taking over key routing.**
  Typing a note or a title on the canvas should end when the user presses anywhere else (spec §8: "on a press elsewhere").
  C9 gives a key region (`hoverKeyRegion`): a primary press inside it clears a field's focus, but a region also routes keys
  by hover, and a press outside every region resigns nothing (KF-G, SwiftUI's rule). MetalCreator uses what exists and works
  around nothing: the canvas is a region (a canvas press ends the edit), viewport presses still call `window.focus(nil)`
  (M4-a's hook), and every model commit ends it (a selection or level change, hiding the panel, undo, save, export, another
  field being typed into). A press on inert chrome (the glass padding, the header's gaps, the inspector's empty areas)
  leaves the editor open and focused; the next press on the canvas, the viewport or a control ends it. Wanted: an opt-in
  that makes a container resign focus on a primary press inside it without routing keys, for example
  `.resignsFocusOnPress()` (or `hoverKeyRegion(routesKeys: false)`), which MetalCreator would put on the app's root. Human
  check CT-11 records what a press on inert chrome does. Status: queued as MetalUI C24 (after C9, which merged to MetalUI master 0a9eb36; the spelling is still open) (the
  standing rule: every MetalUI gap goes to that session to implement); the repository is never edited from here.
  **Adopted (2026-10-13, plan `2026-10-13-adopt-c24.md`):** C24 is on MetalUI master 0fb2ea6e (PR #74, record §98, rulings
  RF-A…RF-I; it adds no divergence). The spelling is `.resignsFocusOnPress(_ isEnabled: Bool = true)`, on any element group
  (MetalUI-only: SwiftUI has no such modifier, RF-A). `AppWindowRoot` carries it (and `GraphPanelPreview`'s `PreviewRoot`;
  `ViewportHarness` hosts no field and does not). MetalUI's rules, which the code relies on: a primary press inside the region
  clears focus and routes no key by hover (unlike `hoverKeyRegion`, so `CanvasSurface` is unchanged); a press on a text field or
  a click-focusable element moves focus straight to it (A→B, no nil in between); a press on inert chrome resigns;
  `allowsHitTesting(false)`, `.disabled` and `.hidden()` withdraw the region; a `Deferred` presentation's press does not resign
  through a region below it; a secondary or other press resigns nothing; `@FocusState` observes the resign. What changed
  here: a press on the graph panel's glass or its header gaps now ends a canvas edit (one
  "Edit Note" or "Edit Frame" step) and commits a typed inspector value (one step) (a press on the inspector's empty glass
  already ended it, through the viewport beneath, so the tests do not count it as a root-modifier spot); `AppModel.releaseTextFocus` and its install
  in `AppInput` are gone (the viewport's press still commits a pending entry, which is a model commit); the inspector's accent
  swatch is a button, so a press on it now ends the edit too (the text commits a frame after the accent changes: two undo
  steps). Model-driven ends are untouched (selection or level change, hiding the panel, undo, save, export, another field
  typed into). Pinned: `CanvasResignOnPressWindowTests`, `InspectorFieldResignWindowTests`, `CanvasTypingFocusWindowTests`.
  Human checks CT-11 (rewritten) and C24-1 to C24-5.
- **CT-b. No way to set a text field's selection or caret, so an editor opened from code cannot open with its text
  selected or its caret at the end.** A double click that starts editing a note or a title in place wants the title's
  whole text selected (as a rename does) and a note's caret at the end of its text. `TextField` and `TextEditor` have no
  selection binding (SwiftUI's `TextField(text:selection:)` with `TextSelection`, macOS 15), and a field focused from code
  (`FocusState` written in `onAppear`) opens with its caret at the start of its text and nothing selected (measured in the
  C9 probe: a `.textInput("X")` into a freshly focused field gives `Xhello`). Before C25, MetalCreator worked around nothing: the editor
  opened as MetalUI opened it, and the user pressed ⌘A or ⌘→ (or clicks) to select or move the caret. Wanted: a selection
  binding on both fields, or `FocusState`-style `selectAll()` / caret-position on focus. Human check CT-1 records what the
  user sees. Status: queued as MetalUI C25 (after C9, merged to MetalUI master 0a9eb36; a `selection` binding or a selectAll/caret-on-focus hook); the repository is never edited from here.
  **Adopted (2026-10-12, plan `2026-10-12-adopt-c25.md`):** C25 is on MetalUI master 3fce05f. The canvas editor binds the selection
  (the controlled spellings `TextField(_:text:selection:onChange:onSelectionChange:)` and the `TextEditor` one, over
  `CommentEdit.selection`): `beginEditing` sets it, a frame's title opens with its whole text selected (typing replaces it,
  as a rename does) and a note opens with the caret at the end of its text (typing appends), and the field's own
  selections (typing, a click, a double click, shift-arrows, ⌘A, Delete) are stored back with
  `EditorModel.commentSelectionChanged`. MetalUI's rules, which the code relies on: a write applies before the next frame
  and wins over the focus in the same turn (divergence 265), nothing is written at focus or resign (divergence 266), the
  field's own echo is ignored, a write while an input method composes is held back (the model writes only when the edit
  begins, so a composition is never raced), a stale index reads safely (`CommentEdit.selectedOffsets` clamps it), a
  multi-selection acts on its first range, and the undo history is untouched except that the open typing group ends.
  Pinned: `CommentEditSelectionTests`, `CanvasTypingSelectionWindowTests`; the typing tests that assumed a caret at the
  start (gap CT-b's old measurement) now expect typing to append to a note. Other fields focused from code (the palette's
  search, which opens empty) and the click-focused fields (inspector names, the theme name, dimension fields) are not
  changed: a click puts the caret where it lands, and there is nothing to select in an empty field (user decision U3 of
  the plan). Composing had no automated test (new gap CT-d, adopted by C28 below). Human checks CT-1 (updated) and C25-1 to C25-7.
- **CT-c. The comment editor's C9-dependent behaviour has no automated test.** The field's Return, Esc and ⌘↩ handlers,
  the focus-loss commit, `onAppear` focus, a canvas press clearing focus (M5-g), the hovered key region and a focused field
  winning over hover are `onKeyPress` / `FocusState` / key-region behaviour that exists only inside a real `Window`.
  MetalUI exposes no public key or mouse injection (`simulateInput` lives on `FakePlatformWindow` in MetalUI's own test
  target: M6-e), so MetalCreator tests only the pure `KeyPress` to `KeyEvent` mapping, the model and render geometry. If
  MetalUI changes, or the sibling-not-child arrangement regresses, only the manual checks CT-1..CT-9 notice. MetalCreator
  works around nothing (no private-API or `@testable` reach into MetalUI). Wanted: M6-e's public headless `Window` with
  `simulateInput` and a rendered frame, then a test that types into the field, sends ⌘↩ and Esc, presses the canvas, and
  asserts `commentEdit` and the graph. Status: rides with M6-e (queued); forward to the MetalUI session per the standing
  rule; the repository is never edited from here.
  **Adopted (2026-10-12, plan `2026-10-12-adopt-test-harness`):** the tests type through the app's real window
  (`AppWindow`, MetalUI 280d706). `CanvasNoteTypingWindowTests`: a double click opens a focused editor exactly over the
  note (both docks, and at 0.5× and 2× zoom), Return breaks the line, `CommentKeys.commitModifier` (primary-modifier)
  Return commits as one "Edit Note" step, Esc cancels with nothing to undo, a press on empty canvas commits and clears
  focus (M5-g). `CanvasTitleTypingWindowTests`: the same for a frame's title (Return commits through `onSubmit`, a blank
  title is refused; dragging the title bar moves the frame and its nodes as one "Move" step). `CanvasTypingKeysWindowTests`: while a field is focused the graph's keys edit its text (Delete,
  arrows, Space, F, the ⌘ chords, ⌘A, Tab) and afterwards act again over the canvas but not over the viewport (M5-b).
  `CanvasTypingFocusWindowTests`: a double click on another comment commits the first and focuses the next; the
  inspector's note box breaks lines on Return and commits on the primary-modifier Return (CM-a); clicking into it commits
  a canvas edit first; a press on the panel's glass ends the edit (CT-a, adopted from MetalUI C24: `CanvasResignOnPressWindowTests`);
  a press on the 3D viewport commits at once; the inspector's accent swatch changes the accent and ends the edit (C24). `CanvasTypingUndoWindowTests`: ⌘Z and ⇧⌘Z undo and redo a committed note edit in one
  step each, and ⌘Z while an editor is focused undoes the typing in the field and leaves the document alone (KF-C).
  A field's focus-loss commit (`onChange(of:)`) runs in the frame after the click, so that test runs `runUntilIdle()`.
  Human checks CT-1..CT-11 keep what a person must judge (CT-1's look, CT-6's softness, CT-7, CT-12), a physical
  keyboard, the paste and the swatch.

## Hit by the C21 adoption, 2026-10-12

Labelled C21-a… so they don't clash with the labels above. Checked against MetalUI `d6a815c` and again at `930db4a` (`d6a815c` or later works).

- **C21-a (adopted by C27). A `Material`'s tint opacity can't be read, so a theme's tint can't be sized against it.** A glass panel is
  the theme's `glass` role (a colour and the opacity the person chose) over a material, and the pair should hide as much
  of the backdrop as the role says: `(1 - tint) * (1 - material) = 1 - glass`. That needs the material's own opacity
  (0.4706 for `.ultraThinMaterial` in light, 0.5059 in dark, and so on), which is `Material.fill(for:)`, internal. Nor can a
  material be given our colour (`.ultraThinMaterial.tint(color)`) or an opacity. Stopgap: `GlassThickness.materialOpacity(isDark:)`
  copied MetalUI's `LK-L` table, and `GlassMaterialTableTests` rendered each material in both schemes and failed when MetalUI's
  record differed from the copy. Wanted: a public read of a material's tint (`Material.tint(in:) -> Color`, or its opacity),
  or a material that takes a tint colour. Found by the C21 adoption; sent to the MetalUI session 2026-10-12.
  Note: MetalUI's `Material.swift` doc comment still says "a fitted flat tint, with no backdrop blur (divergence 166)"; divergences.md says 166 was amended, so the source comment is stale (seen at `930db4a`).
  **Adopted (2026-10-13, plan `2026-10-13-adopt-c27.md`; MetalUI C27, master 848ee029, PR #76, record §101, ruling `MT-B`):**
  `Material.tint(in: ColorScheme) -> Color` is public (MetalUI-only; SwiftUI has no such read), and the opacity is
  `tint(in: scheme).resolve(in: EnvironmentValues()).opacity`. `GlassThickness.materialOpacity(isDark:)` is now that read, so the
  copied `LK-L` table is deleted and a retune of MetalUI's fitted table moves every tint with it. `GlassMaterialTableTests`, which
  guarded the copy, is replaced by `GlassMaterialOpacityTests` (per thickness and scheme, the opacity read equals the opacity of
  the backdrop record MetalUI draws) and `GlassThicknessTests` (what any table must satisfy: a thicker material is more opaque,
  every opacity is a fraction, light and dark differ). The solve `t = 1 - (1 - g) / (1 - m)` is unchanged, in
  `GlassStyle.tint` and `tintOpacity(glass:materialOpacity:)`; that the pair really hides `g` of the backdrop is MetalUI's human
  check MT-3 and ours C21-1. The stale source comment in the note is fixed in MetalUI (it now says there is no saturation lift,
  divergence 166).
- **C21-b (adopted by C27). Reduce Transparency is neither readable by an app nor honoured by materials.** MetalUI's divergence 249: a
  material blurs whatever the accessibility setting says, and nothing in `EnvironmentValues` carries the setting (SwiftUI's
  `\.accessibilityReduceTransparency`). The HIG asks for it. Sent to the MetalUI session 2026-10-12. No stopgap: MetalUI gaps
  are fixed in MetalUI, so the panels blur whatever the setting says until MetalUI provides it. Wanted:
  `\.accessibilityReduceTransparency` (the reduce-motion pattern: two `PlatformWindow` requirements), and materials that fall
  back to an opaque tint when it is on. Human check C21-5 waits on it.
  **Adopted (2026-10-13, plan `2026-10-13-adopt-c27.md`; MetalUI C27, master 848ee029, PR #76, record §101, rulings `MT-D`,
  `MT-E`, `MT-F`, `MT-G`, `MT-I`):** `EnvironmentValues.accessibilityReduceTransparency` (SwiftUI's key, read-only outside
  MetalUI) is stamped from two defaultless `PlatformWindow` requirements: AppKit reads
  `NSWorkspace.accessibilityDisplayShouldReduceTransparency` live, SDL answers `false` and never fires (`MT-E`). With it on every
  material draws the scheme's fitted grey at alpha 1 as an ordinary rect and never a backdrop record, so no blur pass and no
  frame-target copy (`MT-F`, divergence 315: a ruling, not a measurement of SwiftUI). MetalCreator owns no `PlatformWindow`
  conformer (`grep PlatformWindow Sources` finds nothing: the app runs on MetalUI's platforms and the tests on
  `HeadlessPlatformWindow`), so the two new requirements need no change here. `GlassPanel`, `ReadoutChipView` and
  `InferenceChipView` read the value and pass it to `GlassStyle(reducesTransparency:)`, which makes the theme's tint fully opaque
  (plan user decision U-C27-1); the material layer is still drawn and MetalUI turns it into the grey under the tint. The
  stopgap-shaped `GlassStyle.blursBackdrop` is removed: MetalUI owns the blur. `GlassReduceTransparencyWindowTests` (real
  headless windows, `HeadlessPlatformWindow.Options` and `TestWindow.setReduceTransparency(_:)`) pin: with it on no panel, palette
  or chip draws a backdrop record, each is the theme's glass colour at full opacity, every label is still drawn, and switching it
  on and off while the app runs returns the original frame; `reducingTransparencyKeepsEveryThemesTextLegible` pins the contrast
  of every built-in theme's text on its opaque glass (primary 7:1, dim 3:1). Still open: the grey against a real SwiftUI window
  is MetalUI's human check MT-1, and the real system toggle is ours, C21-5.

## Found by the C25 adoption, 2026-10-12

Labelled CT-d so it stays beside CT-b and CT-c. Checked against MetalUI `3fce05f`.

- **CT-d (adopted by C28). `MetalUITesting` cannot drive an input method, so how the canvas editor behaves while text is composing has no
  automated test.** MetalUI holds a selection write back while an input method composes (marked text; divergence 266 and
  ruling `SL-H`) and publishes the selection after the composition commits, but `TestWindow` types only committed text
  (`typeText`) and keys (`typeKey`): no public call starts, updates or commits marked text. The canvas editor opens a
  title with all of it selected and a note with its caret at the end, and it writes the selection only when an edit begins,
  so nothing in MetalCreator can race a composition; but a regression in how the field takes a composition into the
  model's draft, or a model that later writes the selection mid-edit, would pass every test. MetalCreator works around
  nothing: human check C25-3 (an input source such as Japanese Hiragana) is the only cover. Likewise the undo granularity around a selection write (MetalUI ends the open typing group when a selection is written) has no automated test, because what MetalUI restores after ⌘Z in the field is not documented and a test would pin a guess: human check C25-7 is its only cover. Wanted: a `TestWindow`
  composition driver, for example `setMarkedText(_:selectedRange:)` and `commitMarkedText()` beside `typeText`, with the
  field's accessibility value or `focusedElement` reading the marked text. Sent to the MetalUI session 2026-10-12.
  **Adopted (2026-10-13, plan `2026-10-13-adopt-c28.md`; MetalUI C28, master f6f865c1, PR #75, record §102, rulings
  `IM-A`…`IM-J`):** `TestWindow` has `setMarkedText(_:selectedRange:)`, `commitMarkedText()`, `commitMarkedText(_:)`,
  `cancelMarkedText()`, `markedText` and `markedSelection`, which send the platforms' own composition events through the
  window. `CanvasTypingCompositionWindowTests` composes in a frame's title and a note, and `InspectorFieldCompositionWindowTests`
  in an inspector number field: marked text is in the field and not in the model's draft (the selection the edit opened
  with is untouched); committing a candidate is one write and one undo step, with the caret published after it; cancelling
  changes nothing and the opening selection still applies; and a press on inert chrome or the viewport while composing, which
  resigns the focus (C24), **drops the composition uncommitted** (`IM-I`: a field that loses focus while an input method
  composes loses the composition) and ends the edit with the text typed before it, so the marked text is lost, not
  committed. While composing, the field's accessibility value is the committed text only (MetalUI divergence 325;
  AppKit's field editor includes the marked text); a selection written to the `selection:` binding is held back and
  superseded by the commit (divergence 326, `SL-H`), which MetalCreator cannot trigger, since it writes the selection
  only when an edit begins. The second half of the gap is answered too: MetalUI's `docs/testing.md` ("Undo after a
  selection write", `SL-O`) says a written selection ends the open typing group, so ⌘Z removes only the text typed after
  it and restores the written selection; `commandZInTheFieldAfterTheOpeningSelectionRestoresTheTitleAndItsSelection` pins
  it for a title (typing replaces it, ⌘Z brings the old title back all selected, nothing reaches the document).
  Human check C25-7 is now that pin plus a look; C25-3 keeps what only a real input method shows. No MetalCreator
  production code changed.

## Hit by the cross-platform port (xp-1), 2026-10-13

Labelled XP-G3 to XP-G8, plus XP-G9 added by this plan and XP-G10 by the S2 adoption, after the spec's table (`docs/superpowers/specs/2026-10-13-cross-platform-design.md` §5); XP-G1 and XP-G2
(SDL GPU for the viewport, portable compute) belong to xp-3 and are logged there. Checked against MetalUI `fb9a7e42` (the pin in `.github/workflows/xp.yml` is now `ceca59f6`, which has S1 and S2), the commit
`.github/workflows/xp.yml` pins. None of these is worked around in a way MetalUI will have to undo: each stopgap is one switch
(`#if`) or one sentence.

- **XP-G3. A hidden title bar or custom chrome on SDL.** The window opens with `windowStyle: AppLayout.windowStyle`
  (`.hiddenTitleBar`, gap M6-c). SDL ignores it and keeps its system title bar (divergence 276), `titleBarInsets` reads zero and
  `WindowDragHandle` is a no-op there, so `TopBar` sits under the system bar with no clearance to make and nothing to drag.
  Needed: a borderless window with MetalUI-drawn controls and a drag region. **Fixed by MetalUI S1** (record §112, `CW-`, master
  `ceca59f6`) and adopted on branch `xp-adopt-s1`: `.hiddenTitleBar` is a borderless window on SDL, `titleBarInsets` reads a 32-point
  band plus MetalUI's drawn cluster (right 138 on Linux and Windows), `AppLayout.topBarClearance` and `topBarTrailingClearance` pad
  the top bar's content by `.left` and `.right`, and `drawsWindowControls` stays at its default so MetalUI draws the buttons; Close
  goes through `onCloseRequest` (`AppModel.installCloseHandling`). macOS is unchanged (`SDLChromeWindowTests.macLayoutIsWhatItWas`).
  Human checks XP-11..XP-14. The drag works with the real viewport behind the bar since MetalUI S1b (gap XP-G11, fixed).
- **XP-G11. A drag handle above a full-window pointer-taking view gets no SDL drag region.** Fixed by MetalUI S1b (PR #87, master
  `a4ebe288`, ruling CW-V) and adopted on branch `xp-adopt-s1b`. S1's `ChromeRegions.compute` carved the band and each
  `WindowDragGesture` handle by every opaque pointer-taking hitbox in the window with no regard for depth, and MetalCreator's viewport
  fills the window behind the glass bar, so `windowDragRegions` was empty on an SDL-shaped headless window on macOS. Now a hitbox carves a
  handle only if it ranks strictly above the handle's own hitbox (layer, registration index); the title band has no element of its own and
  every blocker carves it except a backdrop (a blocker as wide as the window reaching below the band, which the viewport is). Buttons,
  fields and taps in the bar still carve (divergence 426). Cost, divergence 425 amended: a window-wide pointer-taking view behind the bar
  loses its presses inside the 32-point band to the drag. Nothing in MetalCreator relies on a viewport press there (only the 12-point
  strip above the bar and the side margins show the viewport; the strip was already a window handle by design). The known-issue pins in
  `SDLChromeWindowTests` are removed.
- **XP-G4. Grey pixels and the EXIF orientation of a PNG or JPEG without ImageIO.** Fixed by MetalUI S2 (record §113, `IB-`,
  PR #84, master `dea698ca`) and adopted on branch `adopt-s2`. `GreyImageDecoder` now decodes through `DecodedImage(data:format: .rgba)` on
  every platform (stb_image, the same bytes in as out on macOS, Linux and Windows), then does its own grey conversion and orientation:
  Rec. 709 luminance of the straight-alpha colour composited against black (not S2's `.grey`, which is Rec. 601 with alpha dropped), and
  the EXIF tag from `DecodedImage.orientation` applied while the grey grid is built (no oriented copy of the RGBA). The Image Field works
  off macOS; "Images need a newer MetalUI on this platform.", `ImageProblem.platformUnsupported` and the macOS-only fence are gone, and no
  file in `Sources` imports ImageIO. Measured against ImageIO on every existing fixture before it was removed: PNG grids agree within
  128 of 65,535 (the only moves are 16-bit samples, which S2 rounds to 8 bits); JPEG grids within 441 (under two levels, a colour JPEG:
  stb's IDCT and chroma upsampling are not ImageIO's). Differences to know: MetalUI refuses a PNG with a bad CRC on any chunk (libpng
  tolerated an ancillary one), a side over 16,384 px, and a truncated JPEG, which is stricter than ImageIO and never looser; a 16-bit PNG
  is read to the nearest 1/255 (`aGrey16BitPictureIsReadToTheNearest8BitLevel` replaces the exact-precision test). Peak memory for a legal
  8,192 × 8,192 picture: the 16 MB file, MetalUI's decode (up to 256 MB of RGBA, plus whatever it holds while decoding) and the 128 MB result.
  The 32 MB band survives only as the unit of cancellation checks.
- **XP-G5. Open-document events on SDL.** Answered: `Platform.onOpenURLs` (an SDL drop with window 0) routes to `.onOpenURL`;
  command-line files go through `app.open(…)` after the first window (MetalUI `docs/packaging.md`, "Launch arguments"); the
  `.desktop` file carries `Exec=… %F` and `MimeType=`. Linux and Windows packaging is xp-2, so xp-1 adopts nothing; the
  command-line path already reaches the app the same way (`MetalCreatorApp [file.mcgraph]`). **Adopted by xp-2:** the desktop entry
  (`packaging/linux/com.metalcreator.MetalCreator.desktop`, `Exec=MetalCreator %F`, `MimeType=application/x-metalcreator-graph;`) and
  its MIME type XML ship in the Linux tarball with `install.sh` and, with the icon, in the AppImage, `register-mcgraph.ps1` registers the Windows file type, and
  `LaunchCommand` takes several documents (`%F` passes all the selected files). `Platform.onOpenURLs` needed no code: `App.onOpenURL`
  is already set before `app.run()`. Pinned by `DesktopEntryTests` and `LaunchCommandTests`; human checks XP-16, XP-17 and XP-19.
- **XP-G6. `ContentType` filtering by extension.** Answered (`ContentType("…", conformingTo: [.json], filenameExtensions: ["mcgraph"])`
  in `allowedContentTypes`), and MetalCreator had it already: `mcgraph`, `step`, `stl`, `png`, `jpeg` and `mctheme` declare their
  extensions, because macOS's panels matched them by extension too. `ContentTypeTests` pins each.
- **XP-G7. Clipboard types beyond text.** MetalCreator's graph-fragment clipboard (`NodeClipboard`, ⌘C ⌘V ⌘D on the canvas) is held
  in memory and never reaches the system pasteboard on any platform, so there is nothing to port and nothing lost off macOS. A
  system clipboard is a feature of its own: it would write the fragment as marked JSON text (MetalUI's interim pattern) and move to
  MetalUI S3's custom types when they land. Not an xp-1 task.
- **XP-G8. Hand and zoom cursors.** SDL has no hand or zoom cursor. MetalUI maps the hand to the link cursor, grab to move and zoom
  to the default arrow; the viewport's `ViewportCursor` and the canvas's `CanvasCursor` already go through `PointerStyle`, so they
  take the fallback with no change. MetalUI S4 adds image cursors. Human check XP-8.
  **Fixed by MetalUI S4** (record §116, master `565abe67`), adopted on branch `adopt-s9-s8-s4`. S4's `PointerStyle.image(_:hotSpot:)` shows a
  bitmap as the pointer on every platform, but "no art is bundled" and SDL's `.grabIdle` and `.zoomIn` still show its move cursor and
  arrow (`docs/guides/input.md`), so nothing maps automatically. The app only ever names `.grabActive` (the closed hand while a
  middle or Space drag pans: `CanvasCursor.grabbing`, `ViewportCursor.grabbing`) plus the crosshair and the resize cursors, which SDL
  has. So `GrabCursor.pointerStyle()` (`CreatorStyle`) answers `.grabActive` on macOS, unchanged, and on Linux and Windows an
  `.image` of a 48-pixel closed hand at scale 2 (24 points, hot spot at the centre) drawn in code by `HandArt` (signed distances, no
  asset file). The bitmap is built once, so the cursor's identity is stable. The look is for a human (XP-8); `GrabCursorTests` pins the
  choice, the size and the bitmap's outline.
- **XP-G9. The headless launch used by CI is SPI.** `SDLPlatform(hiddenWindows:offscreenRenderers:)` is `@_spi(Checks) public`
  (`Backends/SDL/Sources/MetalUISDL/SDLPlatform.swift`), meant for MetalUI's own checks. `MetalCreatorApp --smoke-test` (Task 7)
  opens the real window on hidden windows and offscreen renderers (Direct3D 12 on WARP on Windows, Mesa software on Linux) and
  exits 0 only after a `.task` ran inside the first frame, which is how CI proves a launch with no display. It uses the SPI because
  MetalUI offers no public way to do that. Needed: a public headless-launch initializer or flag on `SDLPlatform`, so CI does not
  depend on a symbol MetalUI may rename without notice. Until then a MetalUI bump can break `main.swift` at compile time, loudly,
  and the fix is one line. The smoke test passes in CI on Linux and Windows (run 38535917146) (human
  check XP-9).
  **Fixed by MetalUI S8** (record §116, `IC-J`…`IC-M`, master `565abe67`), adopted on branch `adopt-s9-s8-s4`: `SDLPlatform.Options`
  (`hidesWindows`, `rendersOffscreen`; `.headless`) and the public `SDLPlatform(options:)`. `makeApp(offscreen: true)` opens
  `SDLPlatform(options: .headless)`, which is the old `hiddenWindows: true, offscreenRenderers: true`, and `main.swift` no longer says
  `@_spi(Checks)`. The `--smoke-test` and `--self-test` code paths are otherwise unchanged. (S8 also offers
  `Options.headlessIfRequested()` for the `METALUI_SDL_HEADLESS=1` environment; the app keeps its explicit `--smoke-test` flag.)
- **XP-G10. A header-only read of a picture's size and orientation.** `DecodedImage` reports the stored size and the orientation after the
  whole picture is decoded (`IB-C`), but `ImageLimits` (16 MB, 8,192 px a side, PNG and JPEG only) must refuse an oversize picture before
  a pixel is decoded, and the limit is on the oriented size. So `ImageHeader` (`Sources/CreatorNodes/Fields`) reads the PNG IHDR and
  `eXIf` chunk and the JPEG SOF and APP1 segment itself, the one EXIF reader xp-1 hoped not to write; `decode` refuses a picture whose
  decoded size disagrees with it. Needed from MetalUI: a public `ImageInfo(data:)` (format, stored size, orientation) that does no pixel
  work, after which `ImageHeader` goes. To be forwarded to the MetalUI session.
  **Fixed by MetalUI S9** (record §117, `IH-A`…`IH-P`, master `d3ebfa18`) and adopted on branch `adopt-s9-s8-s4`: `GreyImageDecoder.inspect`
  reads the format, stored size and orientation with `ImageInfo(data:)` and applies `orientedSize`; `ImageHeader` is deleted. Every limit
  and sentence is as it was (`ImageLimits`, `PNGStructure.isWhole`); `ImageInfoHeaderTests` pins the orientation on the JPEG fixtures and
  the PNG `eXIf` placements. One part stayed (XP-G12): `OtherPictureSignature`.
- **XP-G12. `ImageInfo` cannot tell a recognised but unsupported picture format from a non-picture.** Fixed by MetalUI `05bb9a31`
  (record 130, `IS-A`…`IS-J`) and adopted on branch `adopt-fh`. `ImageInfo(data:)` is `nil` for a GIF, TIFF, BMP, WebP, HEIF or AVIF file
  and for bytes that are no picture at all (`IH-B`); `ImageInfo.sniffedFormat(of:)` (and `ofFile:`) now names the format from the first
  18 bytes, header-only, never trapping. `GreyImageDecoder.inspect` refuses with "damaged" (`.undecodable`) a PNG or JPEG sniff that has
  no `ImageInfo`, and the `.unknown` sniff (not a picture) the same way as before; any other named format is "not a PNG or JPEG"
  (`.unsupportedType`). The switch has a `default` because cases may be added. `OtherPictureSignature` is deleted; `ImageInfoHeaderTests`
  pins GIF, TIFF, BMP, WebP, HEIF and AVIF. A BMP needs a known DIB header size to be named, so `BM` followed by zeros is `.unknown`;
  the old fixture in `GreyImageDecoderTests` gained a real DIB size for that reason.
- **XP-G13. No way to set SDL's application id (Wayland app_id / X11 WM_CLASS) to match the .desktop entry's StartupWMClass.** Fixed by
  MetalUI `b39d68d6` (record 132, `AP-`): `SDLPlatform.Options.applicationID`, set as SDL's hint before `SDL_Init`, defaults to the id
  passed to `launchingSingleInstance(id:)`. MetalCreator launches that way with `AppBundleInfo.identifier` (`Sources/MetalCreatorApp/main.swift`),
  so there is no code change; a test pins the id as `com.metalcreator.MetalCreator`, the value the planned `.desktop` `StartupWMClass`
  uses. The xp-2 track (packaging) and human check XP-16 confirm it on a real desktop.

## Found by the preview sweep, 2026-10-14

- **PERF-c. A memoized component's observed objects outlive their window.** ✅ Fixed in MetalUI L1 (PR #95, 01631221). `PreviewSweepBench` (Errata D15) saw `phys_footprint` climb
  by about 1.2 GB per 4M-triangle rung after each rung's `AppModel` and renderer were released. Weak references to the `AppModel`, the
  `ViewportModel`, the renderer and the mesh's `DisplayMeshStorage` were all nil after every rung (`PreviewSweepReleaseTests` pins it
  for the app, the viewport and the mesh), `leaks` reported 0 leaks, and `MTLDevice.currentAllocatedSize` was 1 MB, so MetalCreator
  holds no mesh. Two things were left. One is malloc keeping freed large blocks resident for some seconds (the footprint of a rung
  fell from 2.2 GB to 1.0 GB within 15 s with nothing running; `heap` showed "Malloc Large (empty)" 934 MB resident): not a leak, and
  the benchmark now waits for it (`PreviewSweepFixtures.settledFootprint`). The other is real, small and unrelated to the mesh's size:
  `heap` after a rung lists tens of thousands of live `MetalUI.ContentMemoStore`, `RetainedHandle`, `RetainedRecord`,
  `PrepaintLedger` and `ObservationRegistrar` objects, about 100 MB for every 140 frames of the node graph's window, still reachable
  after the app is gone. The cause, from `ContentMemoStore.materialize` (`ContentMemo.swift`): the getter runs in
  `withObservationTracking { … } onChange: { handle.fire() }`, and the `ContentMemoHandle` holds the store strongly. The observed
  object's registrar holds that closure until the object changes, and the store's `Entry.pristine` holds the component's content,
  which holds the object (any view that keeps its model). So object → registrar → `onChange` → handle → store → entry → content →
  object is a cycle that nothing breaks while the object never changes again, and the window's end does not break it.
  MetalUI-only repro (no MetalCreator type; a temporary test, not checked in):

  ```swift
  @MainActor @Observable final class ProbeModel { var title = "x" }
  private struct ProbeCard: Component, @MainActor Equatable {
      let model: ProbeModel
      var content: some ElementGroup { Text(model.title).frame(width: Pixels(80), height: Pixels(14)) }
      static func == (l: ProbeCard, r: ProbeCard) -> Bool { l.model === r.model }
  }
  weak var weak: ProbeModel?
  do {
      let model = ProbeModel(); weak = model
      _ = renderFrame({ ZStack { ProbeCard(model: model).equatable() } }, size: Size(width: Pixels(200), height: Pixels(100)),
                      scaleFactor: 1, textSystem: testTextSystem(), atlas: GlyphAtlas(width: 512, height: 512))
  }
  // weak == nil is false. The same with `ProbeCard(model: model)` (no `.equatable()`) frees the model, and so does
  // `TestWindow(size:) { ZStack { ProbeCard(model: model).equatable() } }` released after three ticks: it does not.
  ```

  What it costs MetalCreator: `NodeView`, `NodeRowView`, `StatusBadgeView` and `SocketLayer` are `.equatable()` (divergence 346), so the
  models their content reads are kept after a document window closes, as the benchmark's per-frame `renderFrame` makes visible
  (`renderFrame` starts a fresh `ContentMemoStore` every call, so every frame leaves one). In the app proper the retired session of a
  re-evaluated entry is fired by its token write (`IV-L`), so only the last frame's sessions remain per window: bounded, but a closed
  document's models and what they hold (a graph's nodes, a mesh) could stay in memory. Not yet measured in the running app (it needs
  a window opened and closed in a release run; human check). Needed from MetalUI: break the cycle when the store is torn down (the
  window's end or `renderFrame`'s return clears the entries and spends the armed sessions) or make the `onChange` closure hold the
  store weakly. No stopgap in MetalCreator. To be forwarded to the MetalUI session.

## Hit by the 3D viewport on SDL GPU (xp-3), 2026-10-21 (answered the same day; XP-G22 added 2026-10-22)

Plan `docs/superpowers/plans/2026-10-21-xp-3-sdl-gpu-viewport.md`, checked against MetalUI `5f03ab7b` (master's `METALUI_COMMIT`, which has MetalUI S11 `11dca65e` and S12 `d995f4b4`). The viewport's SDL renderer draws every pass of the Metal one and uses no raw `SDL_` call and no shader-side imitation of a missing verb.

- **XP-G1. App access to SDL_GPU for the viewport.** Answered by MetalUI S5 and S6 (`MetalUISDLGPU`; record §114, `GA-`): `ctx.view` is the
  surface draw's frame (its own command buffer and target as an `SDLGPUTexture`), `SDLGPUShaderLibrary` loads the compiled HLSL, textures take a
  sample count (4× MSAA resolved into the surface's target by `storeOp: .resolve`), `d32Float` depth, `r32Uint` and a mip chain (`levelCount`,
  `generateMipmaps`), pipelines take a blend, a cull mode and a depth test, a pass draws instanced (`draw(vertexCount:instanceCount:)`) over
  vertex-stage storage buffers, and `SDLGPUDevice.download(_:)` reads a texture back. Nothing was worked around.
- **XP-G14 to XP-G19.** Asked on 2026-10-21 (a synchronous readback; `setViewport` and `setScissor`; a colour write mask; `r32Float`; anisotropy; a refused
  pipeline's reason) and answered the same day by MetalUI S11 (record §137, rulings `GB-B` to `GB-G`, master `11dca65e`) with the verbs the summary rows
  name. xp-3 uses every one: tasks 10 (`setViewport`, `maxAnisotropy`), 11 (`writesColor`), 12 (`r32Float`), 5 (`compileGraphicsPipeline`) and 7
  (`waitBlocking`, `downloadSynchronously`, with XP-G22's `submitBatchSynchronously`, answered by MetalUI PR #122).
- **XP-G20. A build-time path for an app's SDL_GPU shaders.** Asked on 2026-10-21 (xp-3's user decision U1(b): no compiled file in the repository,
  SDL_shadercross a build dependency of Linux and Windows) and answered by MetalUI S12 (record §138, rulings `BS-A` to `BS-I`, master `d995f4b4`):
  `MetalUICompileShaders` and the `CompileShaders` command plugin, a marker-free build product accepted by `SDLGPUShaderLibrary`, and the
  shadercross pin documented in `docs/packaging.md` §4a. MetalUI publishes no shadercross (ruling `BS-H`), so MetalCreator builds it: the
  `shadercross` stage of `scripts/linux/Dockerfile` (MetalUI's recipe, natively on x86_64 and aarch64) and `scripts/install-shadercross.ps1` on Windows.
- **XP-G22. A render batch submitted without `await`, so a click can render its own ID pass and wait for it.** `ViewportModel.click(at:modifiers:)` runs
  on the main actor and must deliver the face or edge under the press. On Metal `ViewportPicker` renders the ID buffer for the view as it is and waits
  (`waitUntilCompleted`), so a click is exact and immediate. On SDL xp-3 renders the ID buffer ahead, after the draw that follows a change of camera or
  scene, and a click whose view has a landed buffer is answered at once from it; but a click within the few milliseconds before that buffer lands (right
  after an orbit, a zoom, an edit or a camera animation) has no buffer for its view, and the typed layer cannot render one synchronously:
  `SDLGPUDevice.submitBatch(_:)` is `async`, and `SDLGPUCommandBuffer` exists only inside a batch. `downloadSynchronously` and `waitBlocking`
  (XP-G14) cover the read and the wait, not the render. Needed: `SDLGPUDevice.submitBatchSynchronously(_ record: @escaping @Sendable
  (SDLGPUCommandBuffer) -> Void) throws -> SDLGPUFence`, which records and submits on the submit worker as `submitBatch` does and returns once the buffer is
  submitted (the caller then `waitBlocking()`s the fence or calls `downloadSynchronously`, which the worker orders after it), with `GB-F`'s rules: legal on the
  main actor outside a surface draw, a debug trap inside one (`GA-I`), a precondition on the device's own worker threads. `downloadSynchronously` already
  submits this way inside MetalUI. **✅ Fixed by MetalUI PR #122 (`1c53976d`), adopted by xp-3 task 7 step 6.** `SDLViewportPicker.pickWhenReady` answers from the
  landed buffer for the click's view or renders the ID pass with `submitBatchSynchronously`, `waitBlocking()`s and `downloadSynchronously`s it; the click is
  delivered at once, to the tool of its press (`ViewportModel.pickWhenReady`); a hover never waits. A synchronous pass that fails (no meshes uploaded yet)
  answers empty space at once and the next draw or click tries again. Not worked around: no raw `SDL_` call, no thread blocked on a task.

What the viewport does not need, and so does not ask for: fragment-stage storage buffers (a face's flags are read in the vertex stage and reach
the fragment stage as a flat interpolant), a vertex format of `uint` (every vertex stream is a storage buffer), a sampled `r8Unorm` mip chain
(`generateMipmaps` does it) and a depth readback.

## Hit by implicit evaluation and meshing on SDL GPU (xp-c), 2026-10-22

Plan `docs/superpowers/plans/2026-10-22-xp-c-sdl-gpu-meshing.md`, MetalUI pin `ff0db06e` (its SDL_GPU layer equals master `63feea05`). XP-G2 (portable
compute, MetalUI S5) is what the engine dispatches on. The user ruled that Linux and Windows follow macOS: one generated source per solid shape, compiled
while the app runs, pipelines cached by source.

- **XP-G23. Adapter name, software rasterizer.** The inspector names the device that meshed (Metal: `MTLDevice.name`), and may say "(software)" for lavapipe
  or WARP (xp-c X-C5: the GPU is always used). `SDLGPUDevice` gives `driver` only; SDL 3.4 has `SDL_GetGPUDeviceProperties`
  (`SDL_PROP_GPU_DEVICE_NAME_STRING`, `…_DRIVER_NAME_STRING`, `…_DRIVER_INFO_STRING`). Asked: `adapterName: String?`, `isSoftwareRasterizer: Bool`.
- **XP-G24. Compute limits.** Metal's engine sizes its edge table by `maxBufferLength`; SDL_GPU reports nothing, so xp-c assumes Vulkan's guaranteed
  2^27-byte storage range and 65,535 groups (an edge table of at most 2^25 slots against Metal's 2^27). Asked: `SDLGPUDevice.limits`, or MetalUI's
  statement of the minimums every SDL_GPU backend guarantees.
- **XP-G25. Run-time HLSL compute compilation.** `MetalImplicitEngine` compiles each shape's MSL with `MTLDevice.makeLibrary(source:)` while the app runs;
  on SDL_GPU `SDLGPUShaderBlob` has no public initializer and loads only from a directory compiled at build time, so a generated source cannot become a
  pipeline. Asked (the coordinator's message to MetalUI, 2026-10-22): (1) a nonisolated API turning HLSL compute source (an entry point, defines) into
  the device's format (SPIR-V on Vulkan, DXIL on Direct3D 12, MSL on Metal) with compute reflection, over SDL_shadercross's library API and DXC; (2) a
  compute pipeline from those bytes; (3) compile errors thrown with DXC's text; (4) packaging notes for the shadercross, DXC, SPIRV-Cross and
  SPIRV-Tools shared libraries in a tarball, an AppImage and a zip, their licences, and a self-test hook; (5) compile times. MetalUI's planned shape
  (`feat/sdl-gpu-runtime-shaders`, names provisional): the library is loaded at run time (`dlopen`/`LoadLibrary`), an app without it builds and runs and
  a missing one throws a named error listing the paths tried; failures never trap; `packaging.md` §4a lists what to ship and adds `selfTest()`; compile
  times measured at about 200, 1,000 and 2,000 lines; nothing is published, apps build shadercross and DXC themselves; thread safety documented, calls
  serialized if needed. Meanwhile xp-c compiles the generated sources offline in tests only, and the app evaluates on the CPU off macOS.
- **XP-G25, answered.** MetalUI `722f0cd6` (PR #131): `SDLGPUShaderCompiler` (`shared(libraryPath:)`, `compileCompute(name:hlsl:…:for:)`, `selfTest(for:)`),
  `SDLGPUShaderCompileError` (`compilerUnavailable(tried:)`, `compileFailed(stage:diagnostics:)`), `SDLGPUShaderBlob`'s bytes initializer, `packaging.md` §4b.
  Adopted by xp-c task 11 (`SDLRuntimeKernels`, `SDLCompileWorker`) and task 12 (the packages, `--self-test`).
- **XP-G26. The lookup missed `lib/` beside the executable. Fixed.** `RuntimeLibraryLocator.attempts` tried the executable's directory and its `../lib`
  (a `bin/` + `lib/` layout), while MetalCreator's tarball has `MetalCreator` and `lib/` side by side (RUNPATH `$ORIGIN/lib`, xp-2), as has the AppImage's
  `usr/metalcreator`. MetalUI `f1c422e5` (PR #132) tries `<executable dir>/lib` after the executable's directory and preloads the dependents by full path,
  so no `METALUI_SHADERCROSS_LIB` stopgap is needed in a package. xp-c pins `f1c422e5` (task 11).
- **XP-G27. The compiler needs the SDL trait. Fixed.** `SDLGPUShaderCompiler` is compiled only under `SDL`; MetalCreator's macOS build asks for no SDL, so the
  Mac's tests cannot compile the generated HLSL at run time (they run the offline MSL). Asked, low priority: the compile to bytes and reflection
  (SPIR-V, MSL) in a product without the SDL trait.

  Closed by MetalUI `abc2bf46` (PR #146): the `MetalUIShaderRuntime` product (`RuntimeShaderCompiler.shared(libraryPath:)`, `compileCompute(...target: .spirv/.msl/.dxil)`)
  loads shadercross without the SDL trait (on a Mac `libSDL3.0.dylib` must sit beside it). Adopted 2026-10-29: a test-only dependency of `CreatorImplicitTests` on
  macOS; `RuntimeCompileUnderTest` makes an `MSLComputeBackend` that compiles each kernel's HLSL to MSL at run time (entry point `main0`), `.absent` naming the
  compiler error when the library does not load. The shipping Mac app stays on native Metal and does not link it.
- **XP-G28. SDL cannot tell a trackpad scroll from a wheel. Fixed.** The SDL backend sets `isPrecise` false and every scroll phase to `.none`
  (`ScrollEvent` docs, ruling `CI-I` item 6), so on Linux and Windows a trackpad's two-finger scroll arrives as wheel steps. The viewport pans on a trackpad
  scroll and zooms on a wheel (user, 2026-10-24), so off macOS a two-finger scroll still zooms. Asked: report `isPrecise` (SDL 3 wheel events carry
  `SDL_MouseWheelEvent` with a precise float delta and `direction`; a touchpad is a touch device) and, where the OS gives them, gesture phases.

  Closed by MetalUI `bc747b6b` (PR #135): the SDL backend sets `ScrollEvent.isPrecise` for a fractional delta or while a precise stream is open (0.15 s after its
  last event) and synthesizes `.began`/`.changed` phases and one zero-delta `.ended` ~0.15 s later; `momentumPhase` is always `.none`; a notched wheel stays
  imprecise with no phase. Caveat 845: a high-resolution wheel reads as precise (`SDLPlatform.Options(scrollPrecision: .disabled)` turns it off). Caveat 846: no
  momentum on SDL. Adopted by xp-g28 (no code change: the `.moving` to `.ended` path and `wheelSettleDelay` settle once; pinned by
  `anSDLTrackpadStreamPansAndSettlesOnceAfterTheEnd`); human check VC9.

- **XP-G29. A `Menu`'s pop-up opened far from its button. Fixed.** The viewport's View menu (`cubeControls`, under `.offset` in the split's right pane)
  opened at the window's top-left (user, 2026-10-26, screenshot): the presentation anchor took the label's layout bounds moved by scroll only, missing the
  render effects (`.offset`, `.scaleEffect`, `.rotationEffect`). Closed by MetalUI `aad9faf4` (PR #136, rulings MA-A..MA-I): `presentationWindowBounds` gives the
  drawn bounds for every anchor (`Menu`, menu pickers, `.popover`, `anchoredOverlay`, `.contextMenu`) on AppKit and SDL. Adopted as a pin bump; human checks MA1-MA3.

- **XP-G30. An `.equatable()` occurrence whose layout moved and whose outer effect changed in the same frame was rebuilt. Fixed.** Closed by MetalUI `cba84841`
  (PR #137, FS-O): such a combined move is now replayed from cache; the refusal name `effectAndLayoutMoved` is retired (a combined move that cannot be carried
  reports `effectAndLayoutInner`, `geometryNamedSpace`, `presentationAnchor` or `contextMenus`). No MetalCreator code referenced the retired name. Adopted as a pin bump.

- **XP-G31. `SDLGPUDevice.make` could deadlock, and the SDL test-process guard did not run on Windows. Fixed.** Closed by MetalUI `ccef9c11` (PR #139, WG-H):
  video initialisation now runs before `makeLock`, so a main-thread `make` no longer waits on the lock of a thread waiting for the main queue; the test-process guard
  now also runs on Windows. Adopted as a pin bump.

## Hit by the shader build (BS-D, XP-G32), 2026-10-30

- **BS-D. `swift build` alone compiled no shader. Fixed.** Closed by MetalUI `cc8995d3` (PR #147, ruling BS-D, BT-A to BT-M): the build-tool plugin `CompileShadersOnBuild`
  runs `MetalUICompileShaders --on-build` over a target's `Shaders/NAME.<vert|frag|comp>.hlsl` and writes `MetalUIAppShaders` into the target's resource bundle. Adopted
  2026-10-30 (closes xp-3 limitation 15): `CreatorViewport` opts in under `#if os(Linux) || os(Windows)` (evaluated on the host, so a Mac build runs nothing and needs no
  shadercross), the HLSL lives in `Sources/CreatorViewport/Shaders`, `SDLViewportShaders` calls `SDLGPUShaderLibrary.locate(resourceBundle: .module, sourceTree:)`, and
  `scripts/linux-test.sh` and the CI Windows job hand the plugin shadercross by `METALUI_SHADERCROSS`. User decision U1(b) stands: no compiled blob is checked in, so a
  Linux or Windows build without shadercross fails with MetalUI's `error:` lines naming the pin `1ff05bec`. The packages copy `MetalCreator_CreatorViewport.bundle/MetalUIAppShaders`
  from the release build's folder to `MetalUIAppShaders` beside the executable.
- **XP-G32. Header edits reran nothing. Fixed.** Closed by MetalUI `cc8995d3` (PR #149, rulings BT-O to BT-T): the plugin lists every `.hlsli` (and non-stage `.hlsl`) below
  `Shaders/` among the command's inputs and the tool writes `INCLUDES.sha256`; `SDLGPUShaderLibrary(directory:verifyingSources:)` checks it. Adopted 2026-10-30: the
  `INCLUDES.sha256` the old script wrote is gone; `ShaderSourceTests` reads MetalUI's.

## Hit by BS-D's first Windows CI run (XP-G35), 2026-10-30

- **XP-G35. The shader plugin crashed on Windows. Fixed.** CI 41035477343, the first Windows run after BS-D: `MetalUICompileShaders.exe` died in `ShaderCompiler.processRunner` at
  `process.run()` with "Could not create wakeup socket pair for CFSocket" then "Illegal instruction". swift-build ran the plugin's command without `SystemRoot`, and Winsock needs it.
  Closed by MetalUI `65e300a0` (PR #151): BT-V, the plugin passes `METALUI_SHADERCROSS`, `METALUI_SHADERCROSS_LIB` and `PATH` everywhere, and on Windows `SystemRoot`, `WINDIR`, `TEMP`,
  `TMP`, `USERPROFILE`, `LOCALAPPDATA`, `ProgramData`, `ComSpec` and `PATHEXT`; BT-W, the tool sets `SystemRoot`/`WINDIR` from `GetWindowsDirectoryW` when missing; BT-X, MetalUI's CI builds
  a plugin consumer with `swift build` on Windows and Linux. No API change; adopted as a pin bump. Caveat from MetalUI: changing only `METALUI_SHADERCROSS_LIB` or a Windows system
  variable does not rerun the compile step; changing `METALUI_SHADERCROSS` or `PATH` does.

## Hit by CI's Linux x86_64 job (XP-G37), 2026-11-03

- **XP-G37. SIGSEGV in SDL's `VULKAN_Submit` while meshing on lavapipe. Fixed by MetalUI PR #189, pin `df88eec4`.** Intermittent: CI's Linux x86_64 job after #8 (no frames: the backtracer
  crashed in its DWARF reader) and run 41559476527 (job 125666332271, MetalCreator PR #12, which enables `SWIFT_BACKTRACE=enable=yes,symbolicate=fast`);
  never in 18 aarch64 runs or any Mac run. `CreatorImplicitTests`' last test, `GPUMeshAgreementTests.theGPUMeshAgreesWithTheCPUMesh`, runs the HLSL engines
  in parallel. "Bad pointer dereference at 0x0000000000000008" on a DispatchWorker thread at `VULKAN_Submit + 2248` in `libSDL3.so.0.4.16` (the frames
  under it don't unwind), while another thread waits in `VULKAN_WaitForFences` from `SDLGPUFence.blockingWait()` (`SDLGPUFence.swift:95`, through
  `startWaiting(gate:)` on an `SDLGPUWorker`), two more `SDLGPUWorker`s idle in `run()` (`SDLGPUWorker.swift:45`), and lavapipe threads are busy. The only
  MetalCreator frame is a thread decoding an earlier batch's downloaded bytes (`HLSLMeshRun.mesh(from:triangles:)`). Nothing in MetalCreator calls SDL
  directly. Asked: whether a submit can race a fence wait or a release on the same device (or on another device in the same process) under SDL 3.4.16's
  Vulkan backend, and a fix in MetalUISDLGPU or a pin of SDL. MetalUI's stress runs were aarch64 only, so CI's x86_64 job is the fix's first real test; a recurrence goes back to MetalUI.
  MetalUI's answer (2026-11-03): an SDL bug. On a headless device `VULKAN_Submit` defragments memory and re-points every live buffer's container while
  `SDL_ReleaseGPUBuffer` on another thread sets a container to NULL under `disposeLock` only; offset 2248 is `newBuffer->container->buffers[...]` in a
  3.4.16 rebuild (NULL+8). Fences are not involved, and SDL's `main` still has the race, so no pin helps. The fix is MetalUI's (branch
  `fix/sdl-gpu-submit-lock`, ruling GA-S amending GA-E): every submit and every transfer-buffer map and unmap takes `SDLGPUDevice`'s lock, which already
  serialises create and release; fence waits stay outside it. Adopted as a pin bump once merged.

## Hit by the Linux VM human checks (XP-G33, XP-G34), 2026-10-30

- **XP-G33. The bundled SDL could not open a window on a desktop. Fixed.** Found by the 2026-10-30 Linux VM checks of XP-16 and XP-19: the tarball's and the AppImage's
  `lib/libSDL3.so.0` came from an image whose SDL was built with only the dummy, evdev and offscreen drivers (`strings -a lib/libSDL3.so.0 | grep -E '^(x11|wayland|offscreen|dummy)$'`).
  Closed by MetalUI `5b5ae68a` (PR #150): the base image builds SDL 3.4.16 with X11 and Wayland (loaded at run time) plus offscreen and dummy, and asserts all four; the image
  still sets `SDL_VIDEO_DRIVER=offscreen`. Adopted 2026-10-30: `scripts/linux-test.sh` tags the base image by a hash of MetalUI's recipe, so an older local image is never reused;
  `scripts/package-linux.sh` runs `scripts/check-bundled-sdl.sh` on the lib it ships (the four drivers present, no X11/xcb/Wayland/libdecor in DT_NEEDED); the clean-Ubuntu package
  checks set `SDL_VIDEO_DRIVER=offscreen` themselves, since without a display SDL otherwise fails "No available video device". Windows is unaffected.
- **XP-G34. File dialogs named their filters by identifier. Fixed.** The same checks showed "com.metalcreator.mcgraph" and "public.standard-tesselated-geometry-format" in the
  dialogs. Closed by MetalUI `5b5ae68a` (PR #150): `ContentType.init(_:conformingTo:filenameExtensions:localizedDescription:)`, and SDL names a filter "<description> (*.a;*.b)", or
  "*.a;*.b" without one. Adopted 2026-10-30: MetalCreator graph/theme, STEP model, STL mesh, 3MF model, PNG image, JPEG image; `ContentTypeDescriptionTests` pins them.

## Hit by driving dimensions (DIM-1), 2026-10-27

- **DIM-a. `SpatialTapGesture.Value` has no click count. Fixed.** Closed by MetalUI `cf1b4968` (PR #144, divergence 235, ruling IF-O, MetalUI-only like `modifiers`):
  `SpatialTapGesture.Value.clickCount`. Adopted in DIM-1 Task 11 (2026-10-27): `ViewportView.surface` passes it to `ViewportModel.click(at:modifiers:clickCount:)`, pinned by
  `DimensionDoubleClickWindowTests.aDoubleClickOnADimensionsTextOpensItsBox`. The entry below is the original report. Use case: double-clicking a dimension's text in the viewport opens its value box.
  `ViewportView.surface`'s `SpatialTapGesture` feeds `ViewportModel.click(at:modifiers:clickCount:)`, which cannot tell the second click of a
  double-click from a new click. `DragGesture.Value.clickCount` exists (S5-b), but the viewport's primary drag has a non-zero minimum distance and
  never reports a click. Neither alternative works: a `count: 2` tap on the surface would hold every single click for the double-click interval, and a
  tap gesture on the dimension's text view would make that view the press's target, swallowing the right and middle drags, scroll, pinch and hover that
  start on it (the arena is the target and its ancestors only, `Gesture.swift` `IX-D`).
  Wanted: `SpatialTapGesture.Value.clickCount`, the platform's count of the press that ended the tap (`NSEvent.clickCount` / SDL's `clicks`),
  MetalUI-only like `modifiers` (GI-a).
  (Until the fix the box opened in tests through `openValueBox(for:)` and a double-click did nothing in the running app.)

- **DIM-b. A `for` loop inline in `ViewportView.stack`'s `ZStack` builder crashes at run time.** Observed in DIM-1 Task 8: with the dimensions loop
  (`for placed in model.placedDimensions(measuring:) { DimensionView(...) }`) written inline in `stack`'s `ZStack`, the first `ViewportView.content` build dies
  with SIGSEGV in the value-witness `initializeWithCopy` for `ZStack`. It happens with zero dimensions, with a trivial shape as the loop body, and with a
  nested `ZStack` as the body. It compiles without warnings. Moving the whole loop into its own `static func dimensions(model:measure:) -> some Element` and
  calling it once from `stack` works. Suspected: the builder's result type (a very large nested tuple/conditional generic) or the `for` result's size makes a
  value-witness copy go wrong. Minimal repro to try: `stack`'s `ZStack { ...existing children...; for p in model.placedDimensions(measuring: measure) { DimensionView(placed: p, ...) } }`.
  Wanted: a fix, or a diagnostic at compile time. Meanwhile: the helper `ViewportView.dimensions(model:measure:)` holds the loop; do not inline it.
  **Closed 2026-10-27, not reproducible on cf1b4968.** With the loop inlined again, the viewport tests, the debug and release app and the harness all run
  clean (Swift 6.4.2), and the MetalUI session cannot reproduce it either. Likely cause, not proven: a stale incremental build. MetalUI master moved ~10
  commits under Task 8, and a value-witness SIGSEGV that compiles clean is the symptom of objects built against an old layout of a public generic type.
  If `initializeWithCopy` or a field-offset crash appears after MetalUI moves, run `swift package clean` and rebuild before filing. The helper stays as structure.

- **AL-a. The macOS alert's destructive button is red text on a red fill (found driving the packaged app, 2026-11-03; cause not yet confirmed, evidence below).**
  `AppRoot` shows New or Open with unsaved changes as `.alert(…)` with `Button("Discard Changes", role: .destructive)` and `Button("Cancel", role: .cancel)`.
  On macOS the sheet is an `NSAlert` that MetalUI builds, not anything of ours: `MetalUIAppKit/AppKitPresentations.swift`, `presentAlert`, adds each button
  and sets `hasDestructiveAction = button.isDestructive`, then, after the sheet has begun, overwrites every button's `keyEquivalent` (`"\r"` on the default
  one, `"\u{1b}"` on the cancel one, `""` on the rest). With a destructive button declared `AlertButtons.resolve` gives no default, so nothing is `"\r"`.
  The drawn result is the destructive button in red text on a red fill, hard to read in both light and dark themes. Our side passes nothing about colour
  (the `role` is the whole call), so we cannot change the look, and we do not work around it (no custom alert). Wanted: MetalUI checks what
  `hasDestructiveAction` produces on this macOS when the button is not the default (the red fill is usually the default-button treatment: the
  first button added to an `NSAlert` is its default until `keyEquivalent` is cleared, and the order of the clear may leave AppKit's default look on a
  button that no longer has Return), and draws a readable destructive button. Repro: edit a document, then File ▸ New. Not verified by a screenshot here.

- **TB-a. No `ViewThatFits` for the sketch toolbar's overflow (found by human check UP-2 and `SketchToolbarFitTests` on Linux CI, 2026-11-04). ✅ Fixed by MetalUI #213 (`3c7eadb9`, record 217, rulings VF-A to VF-J) and adopted on branch `sketch-toolbar-more`.**
  The sketch row in the top bar (`SketchToolbar`) holds fourteen tools, Construction, Delete and Finish. It fits only in the default 1440 pt window on macOS. In a narrower window (the minimum is 1000 pt), and on Linux and Windows even at 1440 pt, labels are cut short ("Dimensi…"). The chosen fix is a "More" menu that takes tools from the end of the list, with Construction, Delete and Finish always in the row. Choosing how many tools stay needs each candidate row's real width, which depends on the fonts and on marks such as "Mirror ✓". MetalUI has neither `ViewThatFits` nor a custom layout, so we would have to estimate button widths, and we do not work around it.
  Wanted: `ViewThatFits(in: .horizontal) { row(0 in More); row(1 in More); … }`, which picks the first child whose ideal width fits and the last child if none does. An unchosen candidate's shortcuts, hit regions and accessibility nodes do not register. A row holding a greedy `WindowDragHandle` measures at its ideal width. It follows a width change and works on SDL with `PortableTextSystem`. The MetalUI session treats these as hypotheses until probed against real SwiftUI.
  In the meantime: nothing; labels stay cut short where the row doesn't fit. An item of a closed `Menu` only displays its `.keyboardShortcut` (`MenuContent.swift:119`, ruling `MN-D` item 3), so a tool in More keeps its key through an invisible button, as `EscapeKey` does. The MetalUI session read that from the code for pull-down `Menu` (its pin test covers `.contextMenu`) and did not test a key press while the menu is open, so the toolbar's tests must.
  **Adopted.** `SketchToolbar` is one `ViewThatFits(in: .horizontal)` beside the "Sketch" label: candidate k shows the first 14 - k tools as buttons and puts the last k in a "More" `Menu` (titled "More", or "More ✓" when the active tool is in it; its items are the tools' own labels with the same ✓), and Construction, Delete, the drag gap and Finish are in every row. The first row that fits is chosen, the last is the fallback. Every key is an invisible, accessibility-hidden button in `SketchToolbarKeys`, in a `.background` of the toolbar's stack (so it takes no slot and the `ViewThatFits` gets all the width but the label's), outside the `ViewThatFits`: an unchosen row registers no shortcut and a closed `Menu` item's is display only (ruling MN-D), so the visible buttons and menu items register none and each key fires once at every width. `SketchToolbarFitTests` pins the fit at 1440 to 1000 pt (the 1440 pt candidate 0 on Macs only, since the portable fonts are wider), the More contents, every key, and the menu.
  Found while testing: a key pressed with the More menu open reaches the invisible button (the tool is selected once) and the menu stays open (headless platform, `TestWindow.presentedMenu`; the native pull-down on a real Mac is human check UP-2). A pull-down `Menu` draws one extra glyph, its arrow.

## Found by the human checks (CV-a), 2026-11-07

- **CV-a. A `.help` tooltip never shows on the graph canvas's socket dots, because they do not hit-test (ruling `MN-U`). Asked of MetalUI 2026-11-07.**
  `CanvasSurface` draws its layers (nodes, wires, `SocketLayer`) under `.allowsHitTesting(false)`: the model hit-tests (`EditorModel.hitTest`) because a press
  must be able to become a box, a wire or a move over any of them (M5, GI-a). `SocketLayer` attaches `.help(text)` to a socket's dot when `EditorModel.socketHelp(of:)`
  has a sentence for it (a data tree's "Tree 3 × 8", a field's recipe cut to 80 characters, an implicit's or mesh's summary). MetalUI's `.help` publishes its tooltip
  only for an element the pointer hit-tests (ruling `MN-U`, `swiftui-menus-popovers.swift`), so over these dots the window finds nothing under the pointer to ask and
  shows no tooltip: the sentences are built, pinned by the model tests and never seen. Hovering a socket carrying a tree, a field, an implicit solid or a mesh shows
  nothing in the running app. Affects human checks TR-2, VA-3, FI-core-3 and IM-2.
  Wanted, either: (a) a tooltip lookup that ignores hit-testing, so `.help` on an element under `.allowsHitTesting(false)` still shows after the usual delay while the pointer
  is inside its frame; or (b) a model-driven tooltip API, such as `.helpOverlay(isPresented:at:text:)` or an `anchoredOverlay`-like presentation that the host opens from
  `onContinuousHover` with a string and a window point, which we would drive from `EditorModel` (it already knows the hovered socket, `pointerLocation`).
  Meanwhile: nothing. We do not make the dots hit-test (the canvas's pointer model would have to give up the press), and we do not draw a tooltip of our own.
  Status: fixed by MetalUI #237 (option b: `.help { (location: Point<Pixels>) -> String? in … }`, the location in the surface's local points, nil for no tip). `CanvasSurface` maps the location through `EditorModel.socketTip(at:)` (the model's `hitTest`, so the pan and zoom are the model's) and `SocketLayer`'s dead `.help` is removed. Known MetalUI limit (HL5): leaving the window does not hide a shown tooltip.

## Found by the user on screen (AS-a), 2026-11-08

- **AS-a. Under `.hiddenTitleBar` the close, minimise and zoom buttons sit on the top bar's glass edge. Asked of MetalUI 2026-11-08.**
  The top bar is a `GlassPanel` from y = `AppLayout.margin` (12) to 56 (`topBarHeight` 44), so its centre is y = 34. AppKit centres the standard window buttons in the
  hidden title bar's band (`titleBarInsets.top`, about 28 to 32 points), which puts their centre near y = 14 to 16: the lower half of each button overlaps the glass's
  rounded top edge (the user's screenshot, 2026-11-08). `TopBar` already clears them horizontally (`topBarClearance`, `titleBarInsets.left`); vertically it can't, because
  the band's height is AppKit's.
  Wanted: a way for the app to set the hidden title bar band's height (AppKit centres the buttons in it, as a unified `NSToolbar` does: Finder's and Xcode's buttons are
  centred on their toolbars), for example `windowStyle(.hiddenTitleBar(height:))` or a `windowTitleBarHeight` scene modifier, with `titleBarInsets.top` reporting the new band.
  We would ask for `2 × margin + topBarHeight` = 68 points, so the buttons' centre is the bar's centre (y = 34); or, equivalently, a vertical offset for the buttons.
  Design (the user, 2026-11-08): the buttons stay left-aligned but sit inside the bar's glass as part of it. Centred at y = 34 they have about 15 pt of glass above and
  below, so they get the same 15 pt to their left: the close button's left edge at x = 27 (AppKit puts it near 20). Also asked: a leading inset for the buttons, with
  `titleBarInsets.left` still the zoom button's (moved) right edge, so `topBarClearance` keeps clearing them.
  Status: fixed by MetalUI PR #248 (4a7a898f), and PR #249 (4a7815ba) re-reports the inset after a live resize moves the buttons: `.windowTitleBarMetrics(height:controlsLeading:)`, applied on `AppWindowRoot` with `AppLayout.titleBarHeight` (68) and
  `AppLayout.titleBarControlsLeading` (27); `titleBarInsets.top` then reads 68 and `.left` 87 (the zoom button's right edge), so `topBarClearance` still clears the lights and the bar
  stays at the 12-point margin with the lights inside its glass. Only macOS changes; SDL keeps its drawn controls. Accepted caveats: full screen keeps the system layout (insets
  zero), and the metrics depend on AppKit's private title-bar view nesting. Human check AS-a on screen.
  MetalUI PR #250 (c4cbbc08, ruling AS-S): a disabled control in the title band no longer drags the window, matching macOS (the user's decision, 2026-11-08).

## Icon buttons need more bundled symbols (ICON-a), 2026-11-13

- **ICON-a. `Image(systemName:)` off Apple platforms draws only the names in `BundledSymbols` (a Lucide subset); MetalCreator's icon buttons need eleven more. Asked of MetalUI 2026-11-13 (the MetalUI session).**
  The table has `arrow.uturn.backward` (Undo) but not the rest. Wanted: `arrow.uturn.forward` (Redo), `square.and.arrow.up` (Export), `plus` (Add node), `minus`, `plus.magnifyingglass` and
  `minus.magnifyingglass` (zoom in and out), `sidebar.left` (the node library), `rectangle.lefthalf.inset.filled` and `rectangle.bottomhalf.inset.filled` (the dock, Left and Bottom), `house` (Home view)
  and `camera` (the view options menu). `eye.slash` (Hide the graph) was named in the header brief too.
  Meanwhile: the top bar's Undo, Redo and Export, the graph panel header (`GraphPanelHeader`) and the view cube's Home button and View menu stay text. We do not draw icons by hand.
  Status: fixed. MetalUI #277 (`0b5b6a87`, record 279, ruling SYM-Q) bundled the glyphs but not `plus` and `minus`; MetalUI #290 (`ad09c33a`, record 288, ruling SYM-R) bundles them. Adopted on the
  `toolbar-icons` branch with the CI pin bump (`ad09c33a`): the graph header's Add is `Image(systemName: "plus")`. The bundled glyphs carry no accessibility label, so each icon button passes its own.

## Sheet text under a zoom (drawings zoom-text), 2026-11-27

- **DZ-a. Text under a uniform `scaleEffect` that encloses a `rotationEffect` keeps its device-scale raster and is resampled (divergence 106 (1)). Found by the drawings zoom investigation, 2026-11-27. Logged 2026-11-27; fixed by MetalUI #465 (`f74c8081`, TZ-G), adopted at pin `889d9ea3` (2026-11-29).**
  A similarity (uniform scale with rotation) should re-key on the 2^(1/8) ladder like a bare scale. Meanwhile `SheetTexts` lays rotated text (a vertical dimension) out at the true zoom, so it is rebuilt on every zoom step: this keeps it sharp but costs the per-glyph rebuild that upright text no longer pays (upright text on drawing-5-warm: zoom 18.8 ms to 13.7 ms, about 5 ms, in the prototype; 17.97 ms to 13.38 ms, about 4.6 ms, measured on an idle Mac with the shipped change).
  Status: fixed and adopted. MetalUI re-keys text under a uniform scale around a rotation, in either order, on the same ladder as a bare scale, so rotated text (a vertical dimension) rides the canvas's shared `scaleEffect` with the upright text and the sibling stack of rotated text is gone.
- **DZ-b. A CPU path raster is redone in full on every scale change; paths have no rung ladder like text. Logged 2026-11-27; fixed by MetalUI #468 (`889d9ea3`, PZ-A to PZ-F), adopted at pin `889d9ea3` (2026-11-29).** Sheet strokes are paths whose widths and dashes are screen units, so each zoom step rebuilds and re-rasters them (drawings speed R6). Not measured alone: drawing-5-warm zoom with every text removed was 11.0 ms, which holds this and DZ-c.
  Status: fixed and adopted. A path or stroke under an off-rung uniform `scaleEffect` is rasterized at the 2^(1/8) ladder's rung and resampled by at most 4.4 % (between rungs an edge is about 1.65 times as soft as an exact raster: accepted), and `.minimumScreenLineWidth(_:)` floors a stroke in device pixels. `SheetCanvas` builds every sheet layer at the octave-band reference zoom under one `scaleEffect(zoom / reference)` with `minimumScreenLineWidth(1)`: a zoom step within a band evaluates no layer (`SheetCanvasSkipTests.aZoomWithinABandEvaluatesNoSheetLayer`).
- **DZ-c. The idle-frame build and layout floor: about 6.2 ms for 1166 unchanged elements on drawing-5-warm. Logged 2026-11-27; not yet asked of MetalUI.** A frame in which nothing changed still builds and lays out every element; a zoom or pan step pays it on top of its own work.
- **DZ-d. Re-keyed text stops at a 256 px em and is upscaled beyond it: MetalUI's own limit, SwiftUI shows none (divergence 106 (2)). Logged 2026-11-27; not yet asked of MetalUI.**
  `TextZoom.maximumEmPixels` (`Sources/MetalUI/TextZoom.swift:20`) caps the rung a re-keyed glyph is rasterised at, so a text whose base em already exceeds 256 device pixels cannot be enlarged crisply: it is upscaled from its reference raster. Measured edge softness (grey pixels per edge) 2.0 against 1.0 at zoom 40 with 3.5 mm text, and the same at zoom 20 with 7 mm text. MetalCreator routes any text whose em at the top of its octave band (at backing scale 2) exceeds 256 px to `SheetOverCapTexts`, drawn at the true zoom outside the shared scale (`SheetTextZoom.isScaled(_:reference:)`), which keeps it sharp but rebuilds it per zoom step.
- **DZ-e. `firstTextBaseline` aligns on `round(ascent)` in points while glyphs draw at the device-pixel ascent. Logged 2026-11-27; fixed by MetalUI #466 (`e791d719`), adopted at pin `889d9ea3` (2026-11-29).**
  Layout aligns baselines on `round(ascent)` in points (`TextStyleResolution.swift:187`), but glyphs are placed at the ascent rounded to a device pixel (`MetalUIText/PlacedGlyph.swift:213-214`; the portable system does the same in `LineEmission.swift:83-84`). Text therefore sits up to ±0.5 pt plus device rounding off its baseline. Measured against the sheet's true baseline: up to 0.98 pt on the old per-step path, 0.72 pt on the scaled one. Not worked around here.
  Status: fixed and adopted. Glyphs are placed at `round(ascent)` and the baseline layout reports it (MetalUI TE-AW), so the scaled and the direct text agree on the baseline (`SheetTextZoomTests.textUnderTheSharedScaleLandsWhereItDidBefore`).

## A dimension drag's first frames (drawings drag hitch), 2026-11-29

- **DH-a. One refused graft redoes the frame and quarantines every involved occurrence for eight builds, however small the cause. Found by the `drawing-drag-warm` hitch investigation, 2026-11-29. Logged 2026-11-29; ✅ fixed by MetalUI #470 (`ff694a9f`, FS-AB), adopted at pin `ff694a9f` (2026-11-29).** A press that grows or moves a canvas's effect clip no longer redoes the frame or quarantines grafts; one case still refuses: a layout move and an outer-clip change in the same frame.
  Pressing a dimension on the ten-part assembly sheet (`drawing-drag-warm`) had the first frame refuse 41 grafted occurrences (the sheet's view layers, `<viewID>.profile`, `.solid`, `.target`, `.tools`) with `translationRefused: effectClipChanged` (`RetainedSubtree.swift:633`, `effectScopeDiff`; `Frame.swift` `PrepaintExtras.change`). The cause was MetalCreator's: the dimension's inspector page was 20 points too tall for a 1440 × 900 window and grew the root layout to 920, which moved the sheet canvas's clip (fixed here: `DrawingInspector` scrolls; `DimensionPressWarmTests`). The refusal asks for a scoped redo (`RetainedPrepaint.swift:669`, `requestRedo`), the frame is built twice (84 ms against 14 ms), and `noteRedo` (`RetainedPrepaint.swift:701`) quarantines each entry for `8 << redoExponent` = 8 builds ("until build 13 exponent 0 scoped=true"), during which each refuses to graft ("retained graft refused ... because scopedRedo"). Measured with `FrameWork`: the quarantined frames build 4302 elements and prepaint 4012 against 1400 and 632 once the grafts return (grafts 0 against 41), 21 to 28 ms against 14 ms, for exactly 8 frames, then the frame cost falls. With the press settled for twelve frames first, the 60 drag steps measured median 14.50 ms, p95 14.97 ms, max 17.70 ms.
  A real clip change does happen (a window resize, a panel opening, an inspector that grows the layout), so the refusal is right; the cost is what follows it. Options: a first redo quarantines for 1 or 2 builds and the length grows with `redoExponent` only on a repeat (today the first is already 8); the redo's own rebuilt frame records its grafts so the next frame grafts at once instead of waiting out the quarantine; or a translated graft whose clip changed but still contains the occurrence's bounds replays instead of refusing (`effectClipChanged` with a clip that does not cut the occurrence).
  MetalUI fixed it as option (c), ruling FS-AB (#470): a translated graft whose clip grew re-derives the cut instead of redoing the frame. Adopted at pin `ff694a9f`.
- **DH-b. No way to scroll a page only when it overflows without leaving MetalUI's retained replay. Found by the DH-a fix, 2026-11-29. Logged 2026-11-29; ✅ closed 2026-11-29: the fix is ours, `HuggingScroll`; also answered by MetalUI #471 (`ff694a9f`, SA-V): `ScrollView { page }.frame(maxHeight: H).fixedSize(horizontal: false, vertical: true)` caps at H and scrolls past it, as SwiftUI does. `HuggingScroll` stays: it takes the offered height itself, where that spelling needs H up front.**
  `DrawingInspector` wrapped its page in a `ScrollView` so a dimension's page, 20 points taller than a 1440 × 900 window's room, scrolls instead of growing the root layout (DH-a). A `ScrollView` fills the height it is offered, so the drawing inspector's glass was full height even for a short page. `InspectorPanel` had dodged this with a height estimate (`InspectorPage.estimatedHeight`, scroll at 60 % of the room) because `ViewThatFits(in: .vertical) { page; ScrollView { page } }` picks exactly but is ineligible for retained replay (`CanvasContentSkipWindowTests` holds the inspector to it). MetalUI's answer: `ViewThatFits` is graft-ineligible by design (ruling VF-H), and the spelling for "hug up to the offered height, then scroll" is a small `ProposalLayout` around `ScrollView { page }`: it measures the child at the proposal's width and no height (a `ScrollView` then reports its content's height), answers `min(ideal height, proposal height)` and places the child at that size. Adopted as `HuggingScroll` in `CreatorStyle` (`HuggingScroll.swift`), used by `DrawingInspector` and `InspectorPanel`; `estimatedHeight`, `InspectorPanel.reservedHeight` and `AppLayout.inspectorReservedHeight` are deleted. It builds once, hugs a short page, scrolls a tall one and refuses no graft (`HuggingScrollTests`, `DrawingInspectorHeightTests`, `DimensionPressWarmTests`). No MetalUI change needed.

## The WARP shader compiler under two devices (WARP compile crash), 2026-11-29

- **WC-a. MetalUISDLGPU serialises submission per device, not across the devices of a process; on Direct3D 12 with WARP every device shares one underlying `ID3D12Device` and one shader JIT cache, so two devices compiling at once crashed WARP. Found by the Windows CI crash investigation (PR #94 and PR #50), 2026-11-29. Logged 2026-11-29; asked of MetalUI 2026-11-29; ✅ fixed by MetalUI #475 (`a71cf2c7`, GA-T: process-wide lock on direct3d12 with two or more live devices), adopted at pin `ee18106e`.** WARP compiles a compute pipeline lazily, at the first dispatch inside `ExecuteCommandLists`, and fans the work out to its thread pool, so a pipeline created or released on one device while another device's queue is compiling meets the same JIT. Evidence (WARP's public PDB, the same `d3d10warp.dll` build in both crashes): PR #94 (CreatorAppTests, thread-pool worker) faulted in `PixelJitProgram::ClassifyVars` at `FeCleanup::Pass1`, `Task_CompileShader`, indexing its variable table with -1, while four `SelfTestTests` each made, dispatched and destroyed a device beside the engine's; PR #50 (CreatorImplicitTests, `SDLGPUWorker.run` -> `SDLGPUDevice.submitWithFence` -> `D3D12_Submit` -> `UMContext::Dispatch` -> `CompileComputePipeline`) faulted in `JITBaseVariable::OptimizeCopy` (null) under `UAVShaderJIT`'s destructor, with two devices compiling the same sphere kernel and two just dropped. Rerunning the same inputs passes, so it is a race.
  What we did: MetalCreator uses one compute device per process (`SDLComputeBackend.sharedDevice`, made once and never destroyed; `--self-test` and the tests share it), which makes its own compiles and dispatches serial. Gated stress: `METALCREATOR_GPU_STRESS=1` runs `GPUStressTests`.
  The ask: a process-wide lock in MetalUISDLGPU around device creation, pipeline create and release, submit and `SDL_DestroyGPUDevice` (taken outside the per-device lock; possibly WARP-only: `driver == "direct3d12" && isSoftwareRasterizer`), which the window's frame submit (`SDLBridge`) also takes. The app still runs two devices, the window's and the engine's, so on a WARP machine a frame's lazy graphics compile can race the engine's compute compiles.
