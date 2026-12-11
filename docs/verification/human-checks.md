# Human checks

Checks an agent can't perform: each needs a person at an unlocked Mac with a real pointer. Tick the box and write
one line under **Observed** ("as expected", or what you saw). Each item names the test that pins the behaviour
headless, so a "looks wrong" report can become a failing test.

## Group V — the 3D viewport (M4)

**Status: IN PROGRESS** (2026-10-07: V7, V9 pass; V5 labels confirmed). Following MetalUI's convention (`../MetalUI/docs/verification/human-checks.md`).

Run `swift run ViewportHarness` (variants: `HARNESS_GHOST=1`, `HARNESS_SELECT=1`). Clicks, menu choices and handle
drags print to the terminal.

- [ ] **V1 Looks.** You should see:
  - the bracket shaded in lavender greys (spec §6.6, #c5c8de → #6f739a) on a vertical gradient (#3a3d4e → #191a21)
  - white B-rep edges sitting exactly on the surface: no gaps, no flicker along faces, and no triangle wireframe
  - the ground grid under the part, the X/Y/Z triad at the bottom-left, and "mm · grid 10 mm" at the bottom-right

  The edges and the MSAA are smooth on a Retina display. Pinned: `edgePolylinesLieOnTheMesh`, `theShadedPassEncodesEveryLayerCleanly`.
  Observed:
- [ ] **V2 Orbit.** Dragging on the part rotates about the point under the pointer: that point stays put. Dragging on empty
  space rotates about the part's centre. Dragging far up or down stops at straight-down or straight-up, with no flip
  and no spin. Pinned: `orbitKeepsThePivotWhereItWasOnScreen`, `orbitClampsPitchAtThePoles`. Observed:
- [ ] **V3 Pan, zoom and frame.**
  - Shift-drag pans with the pointer (Shift held when the drag starts; the drag reads it from MetalUI, C7).
  - ⌥-drag up zooms in toward where the drag began.
  - + and − zoom toward the pointer.
  - F frames the part (with `HARNESS_SELECT=1`, the selected top face).

  Pinned: `shiftDragPansAndOptionDragZooms`, `keyZoomGoesTowardTheLastHoverPoint`, `fFramesTheSelectionBeforeEverything`. Observed:
- [ ] **V4 Hover.** The face under the pointer gets a faint cyan tint that follows the pointer without flicker or lag.
  After an orbit drag, a +/− zoom or a view-cube click with the pointer left still, the tint is on the face under
  the pointer now, not the one before the move.
  Pinned: `hoverAsksThePickerOrTheCube`, `movingTheCameraUnderAStillPointerRepicks`,
  `idPassReportsTheFaceAndEdgeUnderChosenPixels`. Observed:
- [ ] **V5 View cube.**
  - TOP, FRONT, RIGHT and the other names are painted on the faces: they tilt and turn with the cube, and a face
    turned away hides its name. Each reads upright and unmirrored seen from outside (side faces with +Z up, TOP
    with +Y up as the TOP view shows it, BOTTOM with −Y up so it reads upright after rolling under from FRONT;
    TOP seen from the back is upside down, as in Fusion). They stay visible through the 250 ms animation, and are
    crisp on a Retina screen and smooth at steep angles (no shimmer or jaggies while orbiting). The text runs
    across the face's edge tiles; hovering an edge or corner tints the tile under the text, and the name stays
    on top. Pinned: `CubeLabelTests`, `theFrontLabelIsPaintedOnTheFrontFace`.
  - The region under the pointer turns cyan, and so does the region the camera looks straight from (FRONT after
    clicking FRONT). Pinned: `theCubeTintsTheRegionTheCameraLooksFrom`.
  - Clicking FRONT animates (about 250 ms, smooth) to a straight-on orthographic view.
  - Clicking an edge or corner gives a 45° or isometric view in the current projection.
  - Dragging the cube orbits.
  - The house icon goes home (the cube's arrow buttons are gone, 2026-11-13: click a face, edge or corner instead).
  - The View menu switches Perspective and Orthographic, Shaded and Shaded + Edges, and Set Home View makes the house icon return there.

  Pinned: `ViewCubeTests`, `clickingTheCubeLooksAtTheRegionUnderThePointer`, `arrowsAndHomeAnimate`. Observed: 2026-10-07: the painted face labels sit on the faces, turn with the cube and read well (user). Animation, edge/corner views, cube drag, the house icon and the camera menu not yet confirmed.
- [ ] **V6 Face menu.** Right-click a face: Look At, Select Edges of Face and Show Producing Node, for the face under
  the right press (VC5 checks that after the camera moves).
  - Look At animates to face that face, orthographic, framed on it.
  - The other two print the face's edges and the producing node.
  - Right-click empty space: no menu.

  Pinned: `ContextMenuTests`. Observed:
- [x] **V7 Ghost.** `HARNESS_GHOST=1` draws the part desaturated at about 40% opacity, with the grid visible through it.
  It's one even layer: the far side, the hole walls and the back faces don't show through or darken it (the depth
  prepass). Speckles on the ghost would mean the prepass and colour pass disagree on depth: add `[[invariant]]` to
  the vertex position in `ViewportShaders` and compile with `MTLCompileOptions.preserveInvariance = true`.
  Pinned: ghost flags in `ghostsSelectionAndHoverReachTheFrame`. Observed: 2026-10-07 PASS: desaturated, see-through and even; grid visible through it; no speckles (user screenshot).
- [ ] **V8 Selection.** `HARNESS_SELECT=1` shows the flange's top face and its edges glowing pink (#ff79c6). Edges stay
  pink in Shaded mode. In any mode, clicking a face selects it and its edges, clicking an edge selects that edge,
  and clicking empty space clears (the harness applies clicks itself; in the app, selection belongs to the shell). Pinned: `edgeInstancesAreOnePerSegmentWithTheirPickID`. Observed:
- [x] **V9 Handles.** A purple arrow handle at the plate top labelled "6 mm", and an orange radial handle at a fillet
  labelled "R 3 mm". Dragging a knob moves it along its axis, the label follows, and the terminal prints `changed`
  values and one `ended`. The camera doesn't move. Handle labels are there from the first layout of a document with a saved camera and follow a live resize (the viewport's size is `onGeometryChange`'s, gap M4-a, adopted). Pinned: `draggingAHandleEditsItsValueAndNotTheCamera`, `handleLabelsAreRebuiltWhenTheLayoutReportsTheFirstSize`. Observed: 2026-10-07 PASS: both handles dragged (plate 5→10.7 mm, fillet 4.4 mm); each drag printed `changed` values and exactly one `ended` (harness log).
- [ ] **V10 Resize and displays.** Resizing the window live shows no stretched or blank frames, and picking stays
  accurate after a resize (handle labels follow the resize at once: the viewport's size is `onGeometryChange`'s, gap M4-a, adopted; pinned `aResizedWindowResizesTheViewport`). Moving between a Retina and a 1× display keeps lines crisp. Starting the harness in a
  narrow window (drag it narrow, quit, relaunch) frames the whole bracket, not clipped at the sides. Pinned:
  `aSceneShownBeforeTheFirstDrawIsFramedOnceTheViewHasASize`. Observed:
- [ ] **V11 Grid steps.** Zooming in and out switches the grid between 1, 10 and 100 mm, and the label follows. Pinned:
  `gridSpacingStepsWithZoom`. Observed:

## Group VC — viewport input on MetalUI C7

**Status: PASS** (2026-10-09: VC1–VC8 pass, user). Following MetalUI's convention (`../MetalUI/docs/verification/human-checks.md`); MetalUI's own
group Y covers the platform side (trackpad phases, real mouse buttons, every cursor).

The `viewport-input` branch merges before this group is run: the tests pin the model only, and the view glue in
`ViewportView+Parts.swift` `surface(model:)` has no test through a window yet (gap M6-e is adopted: a `MetalUITesting`
window can drive it, and a press on the viewport already runs through it in `CanvasTypingFocusWindowTests`). That
glue is the tap declared inside the primary drag, the secondary drag deferring the face menu to release, the scroll
delta's sign, `.pointerStyle(model.cursor?.pointerStyle)`, the located `.contextMenu` overload, and `pressed()`
(the text-focus release) firing on release rather than on press. Run this group first after the merge, in this
order: VC3, VC4, VC5, then VC1's scroll sign, then the rest. A failure there is a bug in that glue (or in MetalUI
C7), not in the model.

Run `swift run ViewportHarness` (VC7 also with `HARNESS_PICK=1`) with a trackpad and a three-button mouse; VC8 runs
`swift run MetalCreatorApp` on a saved bracket. Clicks and menu choices print to the terminal.

- [ ] **VC1 Wheel zoom.** (Amended 2026-10-24: a two-finger trackpad scroll now pans, see VC9.) A wheel mouse zooms toward the point under the pointer: that point
  stays put. It zooms in steps of about 10%;
  spinning it fast stays smooth, and the hover tint catches up just after the wheel stops.
  Scrolling one way zooms in and the other way out; note which way feels wrong, if one does (the sign is
  `ViewportModel.scrolled(dx:dy:at:phase:)`). Pinned: `ScrollZoomTests` (`aRunOfWheelStepsSettlesOnce`),
  `scrollEventsMapToScrollPhases`. Observed: 2026-10-09 PASS (user, release ViewportHarness).
- [ ] **VC2 Pinch.** Pinching out zooms in about the point where the pinch began, and pinching in zooms out; a hard
  pinch-in holds instead of springing back. A twist does nothing. Pinned: `PinchZoomTests`. Observed: 2026-10-09 PASS (user, release ViewportHarness).
- [ ] **VC3 Right and middle drags.** Middle-drag pans with the pointer, whatever is held. Right-drag orbits about the
  point under the pointer (on the view cube, it orbits like a cube drag) and opens no menu. A right click that
  doesn't move opens the face menu on release. Right-drag on a handle's knob orbits and leaves the value alone.
  Middle-drag, ⌘-Tab away before releasing, release, come back: a primary drag orbits at once and the closed hand
  goes. Pinned: `ButtonDragTests`, `theRightButtonOrbitsAndTheMiddleButtonPans`. Observed: 2026-10-09 PASS (user, release ViewportHarness); the stationary right-click opened the face menu (Show producing node chosen, harness log).
- [ ] **VC4 Clicks.** A click on a face or an edge prints `clicked` with it; on empty space `clicked: nil`. A press
  dragged more than a few points and brought back prints no click (the camera keeps the orbit). A click on a view-cube
  face still animates to it, and a click on a handle's knob prints nothing. Pinned: `aClickReportsThePickAtItsLocationAndLeavesTheCameraAlone`,
  `aDragThatComesBackToItsStartIsNotAClick`, `aClickOnAHandleKnobOrTheCubeReportsNoPick`. Observed: 2026-10-09 PASS (user, release ViewportHarness): face clicks printed their faces, empty space `clicked: nil` (harness log).
- [ ] **VC5 The menu is for the face under the press.** Hover a face, scroll-zoom so another face comes under the
  still pointer, and right-click without moving: the menu is for the face under the pointer now (Look At turns to
  it). Right-click the view cube: no face menu. Pinned: `theMenuIsForTheFaceUnderThePressNotTheLastHover`,
  `noFaceMenuOverTheViewCubeOrWithoutAPointer`. Observed: 2026-10-09 PASS (user, release ViewportHarness).
- [ ] **VC6 Modifiers mid-drag.** Hold Shift, then drag: it pans. Hold ⌥, then drag up: it zooms in. Switch to another
  app with Shift held, release Shift there, come back and drag: it orbits (no stale Shift). Pinned:
  `aPrimaryDragTakesItsModeFromItsOwnModifiers`. Observed: 2026-10-09 PASS (user, release ViewportHarness).
- [ ] **VC7 Cursors.** A closed hand while a primary, right or middle drag orbits or pans, and while dragging the view
  cube; the arrow for a ⌥-drag zoom, a handle drag and over the cube's buttons. With `HARNESS_PICK=1` the pointer is a
  crosshair over the viewport, and a hand while a drag navigates. In the app, "Pick edges in view…" shows the
  crosshair; Done or Cancel brings the arrow back. Pinned: `CursorTests`, `theViewportShowsACrosshairOnlyWhilePicking`.
  Observed: 2026-10-09 PASS (user, release ViewportHarness).
- [ ] **VC8 Framing in the model area (app).** Open a saved bracket with no saved camera (or press F): the part sits
  in the middle of the area right of the graph panel and left of the inspector, not under either. Dock the panel at
  the bottom and press F: the part is centred above the panel. Right-click a face ▸ Look At: the face is centred in
  the same area. With either dock, after F click a cube face and a cube corner, then drag the cube:
  the part turns in place, centred in the area, never swinging under the inspector or the bottom panel. With the
  pointer off the window (over the menu bar), press + and −: the part stays centred. Pinned:
  `ModelAreaFramingTests`. Observed: 2026-10-09 PASS (user, release MetalCreatorApp).
- [ ] **VC9 Trackpad scroll pans, wheel zooms.** Two-finger drag over the part (and in sketch mode) pans: the part
  follows your fingers, left and right as well as up and down (if it goes the wrong way, the sign is
  `ViewportModel.scrolled(dx:dy:at:phase:)`'s `panScrolling`). Flick and lift: it keeps gliding, then stops; the hover
  tint catches up after. Pinch still zooms about its centre. A wheel mouse step still zooms toward the pointer.
  Pinned: `ScrollZoomTests`, `scrollEventsMapToScrollPhases`. Observed: pending (2026-10-24 decision).
  On Linux and Windows (MetalUI XP-G28, bc747b6b): a two-finger trackpad drag pans, a notched wheel zooms toward the pointer, and the camera settles
  once after the gesture. There is no glide on SDL. A high-resolution wheel may read as a trackpad (caveat 845). Observed: pending.

## Group GI — graph panel and app input on MetalUI C7

**Status: IN PROGRESS** (2026-10-09: GI-1 and GI-3 pass, user). Following MetalUI's convention (`../MetalUI/docs/verification/human-checks.md`); MetalUI's own
group Y covers the platform side (trackpad phases, momentum, every cursor).

The tests pin the model and the conversions from MetalUI values only. The view glue has no test through a window yet
(gap M6-e is adopted: a `MetalUITesting` window can drive it; the canvas typing and the graph's keys already do, group CT):
`GraphCanvas`'s `.gesture`, `.onScrollWheel` and `.pointerStyle` lines,
`GraphPanel`'s opaque backdrop and `PanelResizeHandle`'s `.pointerStyle`. Run GI-4, GI-1 and GI-6 first: a
failure there is a bug in that glue (or in MetalUI C7), not in the model.

Run `swift run MetalCreatorApp` on a saved bracket, with a trackpad and a wheel mouse; GI-8 also runs
`swift run GraphPanelPreview`.

- [ ] **GI-1 Scroll pans.** Two-finger scroll over the graph canvas pans it in every direction, the nodes following
  the fingers; a flick glides to a stop. A wheel mouse pans up and down a step at a time. Nothing else moves: the
  viewport doesn't zoom and the inspector doesn't scroll. Flick, then move the pointer off the canvas mid-glide, onto
  the viewport and then onto the node library: record whether the glide stops and whether the library scrolls
  (gap GI-b, answered by C16-1). Pinned: `aWheelStepPansTheCanvasByItsDelta`, `aTrackpadScrollPansAndItsGlideKeepsPanning`,
  `scrollEventsMapToCanvasPhases`. **Observed:** 2026-10-09 PASS (user: "pan and pinch both work well").
- [ ] **GI-2 ⌘-scroll zooms about the pointer.** Hold ⌘ and scroll over a node: the node stays under the pointer as
  the canvas zooms. One way zooms in, the other out; note which way feels wrong, if one does (the sign is
  `EditorModel.scrolled(by:at:modifiers:phase:)`'s, the viewport's too). Flick with ⌘ held: the zoom stops when the
  fingers lift, with no glide, and the canvas doesn't pan either, even if ⌘ is let go during the glide. Start a plain
  scroll, then press ⌘ part-way: it keeps panning until the fingers lift. The zoom stops at 25% and 300%. Pinned:
  `commandScrollZoomsAboutThePointer`, `aZoomScrollsGlideIsIgnored`, `aZoomsGlideIsIgnoredOnlyUntilItsMomentumEnds`,
  `aTrackpadScrollZoomsOrPansAsItBegan`, `aScrollThatBeganElsewhereIsTakenUpAsItIsNow`, `theScrollZoomStaysInRange`,
  `aScrollEventZoomsAboutItsLocalPoint`. **Observed:**
- [ ] **GI-3 Pinch.** Pinch out over a node: the canvas zooms in about the point where the pinch began; pinching in
  zooms out, and a hard pinch-in holds at 25% instead of springing back. A pinch over the viewport still zooms the
  viewport, not the canvas. Pinned: `CanvasPinchTests`. **Observed:** 2026-10-09 PASS (user: "pan and pinch both work well").
- [ ] **GI-4 The panel's chrome takes the pointer.** Over the graph panel's header (between its buttons), its padding
  and, while one shows, the refusal line under the canvas: scroll, ⌘-scroll and pinch, and nothing moves (before this
  plan the viewport beneath zoomed); click there, and no face is picked or highlighted in the viewport and the
  selection doesn't change; hover there after hovering a face, and the viewport's hover highlight goes. The header's
  buttons still work. Scroll over the node library: its list scrolls and the canvas doesn't. Pinned: none (view
  glue). **Observed:**
- [ ] **GI-5 Modifiers come from the press.** Shift-click two nodes: both are selected. Press on a third with ⇧ held,
  let go of ⇧, then release: it is added too. Click a node without ⇧ right after: only it is selected. ⇧-drag on
  empty canvas box-selects; ⌥-drag a node duplicates it; press on a node, then hold ⌥ before moving: it duplicates.
  Hold ⇧, ⌘-Tab to another app, let go of ⇧ there, come back and click a node: a plain click. Pinned:
  `PressModifierTests`, `modifierChangesAreNeitherClaimedNorTracked`,
  `theCanvasGestureReadsThePressModifiersFromItsValues`, `anOptionDragThroughTheGestureDuplicates`. **Observed:**
- [ ] **GI-6 Cursors.** Middle-drag the canvas: a closed hand from the press until the release, also when the pointer
  leaves the panel mid-drag (since multi-select a plain drag on empty canvas box-selects, MS-3); a click shows none.
  Moving nodes, dragging a wire and box selection keep the arrow. Hover the dock's inner edge: a left-right resize
  cursor docked left, an up-down one docked at the bottom, kept while dragging it. Pinned: `CanvasCursorTests`,
  `theLeftDocksEdgeIsAColumnResizeAndTheBottomDocksARowResize`. **Observed:**
- [ ] **GI-7 The palette.** Open the palette (Space) over the canvas, then scroll or pinch over the canvas outside
  it: it closes. Open it again and scroll over the palette itself: the canvas doesn't move and the palette stays.
  Pinch over the palette: nothing moves (neither the canvas nor the viewport) and it stays open.
  Pinned: `aScrollThatMovesTheCanvasClosesThePalette`, `aPinchClosesThePalette`, `PaletteOverlayWindowTests` (`aScrollOverItDoesNotReachTheCanvasOrTheViewport`,
  `aPinchOverItMovesNothingAndItStaysOpen`). **Observed:**
- [ ] **GI-8 Keys unchanged, and the preview.** Over the canvas, + and − still zoom it (not the viewport), F frames
  the graph's selection (MS-6; before multi-select it framed the viewport), Tab and Space open the palette, and
  Delete, ⌘C, ⌘V and ⌘D work after a canvas click. Then in
  `swift run GraphPanelPreview`: GI-1, GI-2, GI-3, GI-5 and GI-6's canvas half behave the same. Pinned:
  `AppInputTests`, `KeyCommandTests`. **Observed:**

## Group M5 — the graph panel and inspector (M5)

**Status: IN PROGRESS** (2026-10-07: V7, V9 pass; V5 labels confirmed). Following MetalUI's convention (`../MetalUI/docs/verification/human-checks.md`).

Run `swift run GraphPanelPreview`.

- [ ] **M5-1 Dracula colours.** Headers are comment-blue (Number), green (Rectangle), purple (Extrude), pink
  (All Edges), orange (Fillet), cyan (Output). Header text is dark (`#282a36`). Body text is near-white, hint text
  blue-grey. Pinned: `PaletteTests`. **Observed:**
- [ ] **M5-2 Selection outline.** Click Extrude: it gets a 2-pt outline in *purple*, its own header colour, and no
  glow. Click Fillet: the outline is orange. Pinned: `selectionOutlineIsTheNodesOwnHeaderColour`. **Observed:**
- [ ] **M5-3 Glass panels.** The panel and inspector are translucent dark with a faint 1-pt light hairline and rounded
  corners, over a blur of the viewport (gap C10-a, adopted with MetalUI C21; checks C21-1 to C21-3). **Observed:**
- [ ] **M5-4 Wires.** Wires are smooth curves leaving outputs forwards and entering inputs forwards, coloured by the
  source socket (green from Rectangle, purple from Extrude, pink from All Edges). Socket dots use the same colours.
  Pinned: `WireGeometryTests`, `wiresRunBetweenTheirSocketAnchors`. **Observed:**
- [ ] **M5-5 Docks.** Press Left: the graph becomes a column flowing top to bottom, inputs on top edges and outputs
  on bottom edges, the layout a mirror (x↔y) of the bottom dock. Press Bottom: it flows left to right again with
  every node back where it was. Press Hide: the panel goes and a "Show graph" button appears at the bottom left.
  Press Tab (even with an inspector field focused): the panel returns to the last side. Hide again and click "Show
  graph": same. Pinned: `DockTests`, `theHiddenPanelLeavesAShowButton`; the Tab shortcut is this check only.
  **Observed:**
- [ ] **M5-6 Pan, zoom, hit testing.** Middle-drag the canvas (or scroll with two fingers): it pans (since
  multi-select a plain drag on empty canvas box-selects, MS-3). Press + three times with the pointer over a node:
  the node stays under the pointer. Click a socket's edge at that zoom and drag: a cyan wire follows the pointer.
  Pinned: `HitTestTests`, `MiddlePanTests`. **Observed:**
- [ ] **M5-7 Wiring.** Drag Rectangle's output onto Extrude's profile input: a wire is made (it replaces the old one).
  Drag Number's output onto Extrude's profile: nothing connects, Extrude shakes (6 points right, 6 left, home in a
  fifth of a second; check C10-2), and "A number can't connect to a profile input." shows under the canvas for about two seconds.
  Drag from Extrude's wired profile input onto empty canvas: the wire is removed; ⌘Z brings it back.
  Pinned: `WiringTests`. **Observed:**
- [ ] **M5-8 Box select and ⌥-drag.** Hold ⇧ and drag on empty canvas: a cyan box selects what it touches. Hold ⌥
  and drag a selected node: translucent ghosts follow, and on release copies appear there with their wires; ⌘Z
  removes them in one step. Pinned: `PointerTests`. **Observed:**
- [ ] **M5-9 Palette.** With the pointer over the canvas press Space: a glass palette opens at the pointer with the
  field focused. Type "t", press ↓ twice and ↑ once: the highlight moves down two rows and back one, while the field
  keeps focus (the arrows are window keymap actions, gap M5-h). Press Return: the highlighted node is added there
  and selected. Open it again and type a space: it goes into the field (no second palette). Escape closes it.
  Pinned: `SearchPaletteTests`, `KeyCommandTests`, `paletteArrowsAreKeymapActionsOnlyWhileThePaletteIsOpen`; the
  routing through a focused field is this check only. **Observed:**
- [ ] **M5-10 Inspector.** Select Rectangle: header in green with "Rectangle", Size sliders, a segmented XY/XZ/YZ
  plane picker and a 3×3 anchor grid; Document Parameters below. Drag the Width slider, release, then press ⌘Z
  once: width returns to where the drag started. Select Fillet: an EDGES section reads "All Edges · 12 edges" in
  pink, a "Show handle in view" toggle that starts On, and a "Pick edges in view…" button. Select All Edges: its
  EDGES row reads "12 edges". Drag Radius above 10: Fillet's badge turns to a red ✕ and hovering it shows the message.
  Select Extrude: a Distance/Symmetric segmented control, the Distance slider and a "Reverse direction" toggle that
  starts Off (no Direction menu, spec Errata (M3)).
  Add a Transform (palette): its Move row has three fields; type 5 into the middle one and the node row reads
  "0 mm, 5 mm, 0 mm". Add a Graph Parameter: its menu lists Width; choose it and the menu shows Width.
  Add a Grid Points: its Total field is empty, showing "Not set", and the node row reads "—". Type 6 and press
  Return: the row reads "6". Empty the field and press Return: it's "Not set" again. Click empty canvas and press ⌘Z: 6 comes back.
  Pinned: `InspectorTests` (`anOptionalInputStartsUnsetAndCanBeCleared`), `CoalescingTests`. **Observed:**
- [ ] **M5-11 Keys stay with fields.** Click into the Width number field, type "75" and press Delete: the digit is
  deleted, not the node. Press Return: Width becomes 75 mm. Pinned: design (`Window.onInput` fallback),
  `mappedKeysAreRunAndClaimed`. **Observed:**
- [ ] **M5-12 A canvas press gives the keys back.** Edit the Width number field (type "70", Return), then click the
  Extrude node on the canvas and press Delete: Extrude is deleted (not a character in the field). Press ⌘Z: Extrude
  comes back (the graph's undo, not the field's). Press Space over the canvas: the palette opens. Pinned:
  `aCanvasPressReleasesTextFocusOncePerPress`; the focus release itself is this check only (gap M5-g). **Observed:**
- [ ] **M5-13 Tab over the canvas.** With the inspector showing its fields (any node selected, or none: Document
  Parameters is always there), move the pointer over empty canvas and press Tab: the add-node palette opens at the
  pointer with its field focused. Escape, move the pointer onto the inspector and press Tab: focus moves to the next
  inspector field and no palette opens. Pinned: `tabIsAKeymapActionThatOpensThePaletteOnlyOverTheVisibleCanvas`; the
  routing ahead of focus traversal is this check only (gap M5-b). **Observed:**

## Group M6 — the app (M6)

**Status: NOT RUN.** Following MetalUI's convention (`../MetalUI/docs/verification/human-checks.md`).

Run `swift run MetalCreatorApp` (or `swift run MetalCreatorApp path/to/file.mcgraph`).

- [ ] **M6-1 The bracket from scratch (spec §7.2 steps 1–4).** In an empty window, using only the palette (Space or
  Tab over the canvas), the inspector and the Document Parameters: add `Width` = 60, `Wall` = 6 and `Hole count` = 4
  (integer); build the rounded plate, the Grid Points → Circle Ø5 → Extrude → one subtract Boolean, the L-flange
  (Rectangle on XZ, extruded, unioned), the Fillet R3 on Edges by Direction(Z) ∩ Edge Filter(convex), and an Edges by
  Tag rule on the fillet's solid feeding a Chamfer 0.5 into an Output. Select the Chamfer, press "Pick edges in view…":
  only the filleted solid shows, with a pink banner. Click the plate's top outline edges (they turn pink), press Return.
  Every node's badge is green. Pinned headless: `theBracketIsBuiltPickedSavedReopenedReparameterisedAndExported`.
  **Observed:**
- [ ] **M6-2 Exports (spec §7.2 steps 5–6).** File ▸ Export STEP… and Export STL… offer "<Output name>.step/.stl".
  Open the STEP in FreeCAD or Fusion: the geometry matches (holes, flange, fillets, chamfer). Load the STL in a slicer:
  it's accepted as manifold. Set Width to 90 and Hole count to 6: the fillet and chamfer stay on the intended edges, no
  badge turns yellow or red, and both exports work again. Pinned: `expectExports`. **Observed:**
- [ ] **M6-3 Files.** Save (⌘S) asks where for a new document, then the top bar reads the file's name. Change a value:
  "— Edited" appears; Save clears it. Orbit and choose the camera menu ▸ Set Home View, save, quit, and reopen the file
  (`swift run MetalCreatorApp file.mcgraph` and File ▸ Open…): the same graph, camera and home view come back. With
  unsaved changes, New and Open ask "Discard unsaved changes?"; Cancel keeps the document, and a later New asks again.
  Pinned: `AppModelFileTests`.
  **Observed:**
- [ ] **M6-4 Keys and focus.** **Automated, no manual step** (`ViewportKeyRoutingWindowTests`, `PaletteKeyRoutingWindowTests`,
  through the app's real window): "f", "+" and "-" pressed with an inspector field focused leave the viewport alone, and a
  press on the viewport gives the keys back; with the pointer over the viewport + and − zoom it and F frames it; over the
  graph canvas + and − zoom the graph and F frames the graph's selection, not the viewport (spec 2026-10-09 §3: this
  line used to say the viewport frames); the open palette's search field takes "f+". **By hand:** the same on a
  physical keyboard (+ is ⇧= on a US layout). Pinned: `AppInputTests` (the mapping). **Observed:**
- [ ] **M6-5 Menu bar and chords (what is left).** **Automated, no manual step** (`EditMenuRoutingWindowTests`): the Edit menu
  is titled by the step ("Undo Edit Note") and its Undo and Redo run; ⌘Z and ⇧⌘Z undo and redo one step each over the
  canvas and over the viewport; with a node selected and the pointer over the canvas, ⌘C, ⌘V and ⌘D copy, paste and
  duplicate it (the standard Copy and Paste items don't swallow the keys) and do nothing over the viewport. **By hand:**
  ⌘N, ⌘O, ⌘S, ⇧⌘S, ⌘E and ⇧⌘E run New, Open…, Save, Save As…, Export STEP… and Export STL…. **Observed:**
- [ ] **M6-6 A typed value isn't lost.** Type 75 into Width without pressing Return, then click the viewport: Width
  becomes 75 (one ⌘Z undoes it). Type 50 into a node's field and click another node on the canvas: the first node gets
  50, the second is unchanged. Type a value and press Tab: it's committed. Type 80 into Width without Return and
  press ⌘Z (and, separately, the top bar's Undo): Width goes back to its previous value, ⇧⌘Z brings 80 back, and
  clicking elsewhere afterwards changes nothing. Pinned: `PendingEntryTests`, `aViewportPressCommitsATypedInspectorValue`,
  `undoAndRedoCommitATypedValueFirst`; the focus-loss path is pinned through the window by
  `InspectorFieldResignWindowTests` (a press on inert chrome, on the viewport or on another field), so this check is only the real mouse. Type "abc" into Width and press Tab: the field shows Width's value again, not
  "abc"; type Width's current value and press Tab: the field shows it formatted as before. **Observed:**
- [ ] **M6-7 Layout.** The viewport fills the window; the top bar, graph panel and inspector float over it as glass
  (a blur of the viewport under the theme's tint, gap C10-a, group C21). The view cube sits at the top-left of the uncovered area, right of the panel; the triad at its
  bottom-left and "mm · grid" at its bottom-right, clear of the panels. Press Bottom, then Hide, then "Show graph":
  the cube, triad and label move with the panels. Drag the panel's inner edge (the faint strip): it resizes, within
  limits, and the cube follows. Pinned: `theViewportOverlaysMoveOutFromUnderThePanels`,
  `theDockedPanelIsLaidOutToTheModelsWidth`. **Observed:**
- [ ] **M6-8 Preview.** Preview ▸ Selected node, select the Extrude of the holes: only the four hole cylinders show.
  Select the Edge Set Op: the bracket before filleting shows with the four fillet edges pink. Select nothing: the
  viewport is empty. Preview ▸ Final: the whole bracket again. Still in Final, select the fillet's Edge Set Op and the
  chamfer's Edges by Tag: their edges are drawn over the finished part (M6-16). Orbit, pan the graph canvas and drag
  the panel edge: the part doesn't flicker or reload. Pinned: `SceneTests`,
  `aRuleSelectedInFinalPreviewGlowsOnItsOwnShownSolidAndAddsNoGuide`,
  `panningTheCanvasOrSettlingTheCameraDoesntRebuildTheScene`.
  **Observed:**
- [ ] **M6-9 Handles.** Select the flange's Extrude: a purple arrow with "8 mm" starts on the flange profile; drag it
  and the flange thickens live; release and ⌘Z undoes the whole drag in one step. Select the Fillet: an orange radial
  handle "R 3 mm" sits at a fillet edge; turn "Show handle in view" off and it goes. The plate's Extrude (distance wired
  from Wall) shows no handle. Select the holes' Extrude (Symmetric, 20 mm): its arrow starts at the hole profile's
  centre and the knob sits on the far cap, 10 mm out; drag it and the knob stays under the pointer while the distance
  grows twice as fast. Change a value, ⌘Z it, then click a knob without moving: ⇧⌘Z still redoes it and ⌘Z has
  nothing new to undo. Pinned: `HandleTests`, `draggingAHandleEditsItsInputAsOneUndoStep`,
  `aHalfScaleHandlesKnobTracksThePointer`, `aHandleClickWithoutMovingRecordsNothing`. **Observed:**
- [ ] **M6-10 Face menu.** Right-click a face: Look At animates to face it. Select Edges of Face adds a selected
  Edges by Tag node wired from the part's last feature (⌘Z removes it). Show Producing Node selects the node that made
  the face and scrolls the graph to it, showing the panel if it was hidden. Pinned: `PickingTests`,
  `showProducingNodeSelectsItAndScrollsTheGraphToIt`. **Observed:**
- [ ] **M6-11 Pick mode.** On the Chamfer, press "Pick edges in view…": clicking a picked edge again unpicks it,
  Escape cancels with nothing changed, and Done writes the picks as one undo step. Right-click a face while picking:
  Select Edges of Face adds its edges to the pick. Open the palette (Space over the canvas) and press "Pick edges in
  view…": the palette closes. Known: if the palette is opened *during* a pick, Escape and Return go to the banner's
  Cancel and Done (button shortcuts run before the palette's keys). Pinned: `PickingTests`. **Observed:**
- [ ] **M6-12 A broken part.** Set the Fillet radius to 30: the Fillet's badge turns red, the bracket is drawn ghosted
  (its last good shape), and Export STEP… says "“<Output name>” can't be exported" with the reason, without opening a
  save panel. Set it back to 3: the part is solid again. Pinned: `anErrorUpstreamShowsTheLastGoodResultAsAGhost`,
  `anOutputWithoutAResultSaysWhy`. **Observed:**
- [ ] **M6-13 Themes (spec §6.6).** The app opens in Dracula, matching the §6.6 table as M4 and M5 drew it. View ▸
  Theme lists Dracula (checked), Alucard and Nord. Choose Alucard: at once, with no reload or flicker of the part, the
  background turns cream; the glass panels, node bodies, headers, sockets, wires, badges and inspector text take
  Alucard's colours; MetalUI's own controls (buttons, sliders, fields, menus) turn light; and the viewport repaints
  the part's shading, its edges, the grid, the handles, the triad and the view cube with its face names. The checkmark
  moves to Alucard. Hover a cube face (the focus colour), pick edges (the selection colour) and break the fillet (the
  error badge): every role has its Alucard colour and all text reads. Choose Nord, then Dracula: Dracula looks exactly
  as at launch. Save, choose New and reopen the file: the theme stays (it is the app's, not the document's), and the
  `.mcgraph` file holds no theme. Quitting forgets the choice until the Themes milestone. Pinned: `ThemeTests`,
  `ThemeStoreTests`, `ThemeRenderTests`, `ViewportPaletteTests`, `theViewportDrawsTheChosenThemeAcrossDocuments`,
  `theWindowRepaintsInTheChosenTheme`. **Observed:**
- [ ] **M6-14 The triad follows a dock resize.** With the graph panel docked at the bottom, drag its top edge up as far
  as it goes, then down as far as it goes, and release each time without moving the pointer over the viewport
  afterwards: the X, Y and Z letters stay at their axes' tips (never above or below the drawn triad), and
  "mm · grid" stays at the bottom-right of the uncovered area. Repeat docked at the left, dragging its right edge both
  ways. Pinned: `theTriadsLettersStayOnItsAxesWhenTheDockResizes`, `aModelAreaThatMovesOnlyTheTriadRedraws`.
  **Observed:**
- [ ] **M6-15 Dragging a Fillet radius past its maximum (spec Errata, Kernel: invalid blends).** On the bracket, select
  the Fillet and drag its Radius slider above the largest size that works: the badge turns to a red ✕ and hovering it
  shows "Radius N mm is too large for the selected edges (max ≈ X mm).", N the radius dragged to and X a size from the
  part (a message without a maximum is wrong). The drag stays responsive (a refused radius searches for the maximum
  on every step, so the badge may trail the slider by a fraction of a second); dragging back below X clears the error
  and shows the part again. Repeat with the Fillet's radius handle in the viewport (spec §7.2): past the maximum, the
  same message. Pinned: the maximum in the message: `UnbuildableBlendTests`, `InvalidBlendTests`; the drag's feel is
  this check only. **Observed:**
- [ ] **M6-16 A selected rule's edges over the Final part.** With the bracket open in Preview ▸ Final, select the
  fillet's Edge Set Op: its four edges (the flange's vertical corners, as in M6-8) show pink, as thick as a selection
  glow, over the finished part. R3 rounds those corners away, so the pink lines float just outside the rounded corners
  (the part has no edge of its own there to cover). Select the chamfer's Edges by Tag too: the plate's top outline is
  pink over the chamfered part. Orbit: the pink lines stay on their edges, with no flicker or shimmer, and any piece
  the part hides in front of it shows as a faint pink line through the part. Shaded (View menu) keeps them. Click and
  right-click on a pink line in free space: nothing is selected and no face menu opens. Press F with a rule selected:
  the view frames that rule's edges. Deselect: the lines go. Preview ▸ Selected node with one rule selected: the
  bracket before the feature, edges pink, with no extra lines. View ▸ Theme ▸ Alucard: the lines take its selection
  colour. Pinned: `SceneGuideTests`, `ViewportGuideTests`, `GuideRenderTests`. **Observed:**

## Group C10 — MetalUI C10's controls and looks (Adopt C10)

**Status: NOT RUN.** Plan `2026-10-09-adopt-c10.md`. The tests pin the models, the keyframes read at injected times, the
spinner's still frame and the gradient's pixels. Since the test-harness adoption (plan `2026-10-12-adopt-test-harness.md`,
gaps M6-e and M7-b) the shake's motion and the slider's undo pairing are also driven through the app's real window and
its clock (`RefusalShakeWindowTests`, `InspectorSliderWindowTests`); a real window is still needed for the spinner's
turning and for how things look. Run `swift run MetalCreatorApp`, and `swift run GraphPanelPreview`
for C10-5.

- [ ] **C10-1 Glass panels.** The top bar, graph panel and inspector are the theme's translucent fill with a faint 1-pt
  hairline and rounded corners; the viewport shows through blurred (MetalUI C21, group C21). Switch
  View ▸ Theme to Alucard and Nord: each panel takes that theme's glass colour (light in Alucard). In the theme editor change
  the Glass role's colour and opacity: every panel follows. Pinned: `GlassFillTests`. **Observed:**
- [ ] **C10-2 Refusal shake.** Drag Number's output onto Extrude's profile input: Extrude jumps 6 points right, 6 left and
  settles, in about a fifth of a second, crisp and not bouncy; the message shows under the canvas for about two seconds.
  Do it twice in a row, quickly: it shakes twice. Refuse Extrude, then another node: only the second shakes. Pan the
  canvas during a shake: the node keeps shaking at its new place and stops at rest. Pan a refused node out of sight and
  back: it does not shake. Drag a node normally: no shake. Pinned: `RefusalShakeTests` (the keyframes at injected times, the
  per-node count, a refused node drawn at rest). **Automated** (`RefusalShakeWindowTests`, fed through
  `EditorModel.connect`, not a pointer drag): in the app's window a refused node is 6 points out at 0.05 s, 6 across at
  0.15 s and home at 0.25 s, only that node moves, and a second refusal shakes again. **By hand:** the look (crisp, not
  bouncy), the message for two seconds, panning during a shake, a refused node scrolled out of sight and back, a normal
  drag. **Observed:**
- [ ] **C10-3 Evaluating spinner.** Make a node slow (a Boolean or a large-radius fillet on a dense part) and edit it:
  its badge shows a small spinner of twelve spokes turning steadily (MetalUI sets its period), then the time in ms. The
  spinner fits the header and reads on every header colour (value, profile, solid, selection rule, feature, output) in
  Dracula and in Alucard. Select the busy node: the inspector header's badge shows the same spinner, readable on its
  background (its colour is MetalUI's control accent, not the old status grey: accepted, user decision 4). While it
  turns, panning the canvas stays smooth; note the frame rate (a spinner redraws the whole window each frame, PERF-b).
  Pinned: `StatusBadgeRenderTests` (the still frame), `statusBadges`. **Observed:**
- [ ] **C10-4 Slider undo.** Select a node with a slider (Extrude's Distance): drag the slider, then ⌘Z once: the whole drag
  is undone and the value returns to what it was before the press. Drag it again twice with nothing in between: two ⌘Z. Use a
  document parameter's slider the same way. Click the slider's track without moving: one undo step (or none if the value
  did not change). Focus the slider and press ← three times: each press is its own step. Pinned: `SliderEditingTests` (the
  model). **Automated** (`InspectorSliderWindowTests`): a drag on the inspector's real slider is one "Change Width" undo
  step and two drags are two. **By hand:** a document parameter's slider, a click on the track without moving, and ←
  three times. **Observed:**
- [ ] **C10-5 Window gradient.** `swift run GraphPanelPreview`: the window behind the panels fades from a lighter blue-grey
  at the top to near-black at the bottom, smoothly, with no banding or seam at the panels' edges. In the app, the viewport
  behind the panels shows the same gradient. Pinned: `WindowBackgroundTests`. **Observed:**

## Group EP — editor polish: the floating palette and the node library

**Status: NOT RUN.** Following MetalUI's convention (`../MetalUI/docs/verification/human-checks.md`).

Run `swift run MetalCreatorApp` (EP-1–EP-9, EP-11, EP-12) and `swift run GraphPanelPreview` (EP-10).

- [ ] **EP-1 The palette floats at the pointer.** Dock the graph at the bottom. With the pointer over the canvas,
  near its bottom-left, press Tab: the palette opens with its bottom-left corner at the pointer, reaching up over the
  viewport, every row and the search field visible, nothing clipped by the panel's edge. Escape. Move the pointer
  near the canvas's right end (under the inspector) and press Space: it opens to the pointer's left, fully visible,
  over the inspector. Dock left and press Tab near the canvas's top-left: its top-left corner is at the pointer. The
  graph panel never moves or resizes while it is open. The palette is MetalUI's `anchoredOverlay` (gap EP-b): at the
  window's edge it is flush with it (no margin). Resize the window with the palette open: it stays inside. Pinned:
  `PaletteOverlayWindowTests` (`itOpensWithItsTopLeftCornerAtThePointerWhateverTheViewportHasDrawn`, `itFlipsUpAtTheBottomEdgeAndOnlyThere`,
  `itFlipsLeftAtTheRightEdgeAndUpAtTheBottom`, `resizingTheWindowWhileOpenKeepsItInside`),
  `thePaletteIsPaintedOverEverythingWhereItWasPlaced`. **Observed:**
- [ ] **EP-2 The palette's keys and rows.** Open it with Space: ten rows show and the caption says how many more.
  Press ↓ twelve times: the rows scroll to keep the highlight in view; ↑ scrolls back. Type "ex": the rows narrow
  and the palette keeps its size and place. Type "f+": they go into the field (the viewport neither frames nor
  zooms). Press Return: the node is added where the pointer was when the palette opened (not at the palette's
  corner) and selected; ⌘Z removes it in one step. Pinned: `theRowsScrollToKeepTheHighlightInView`,
  `theNodeItAddsLandsAtThePressPoint`. **Automated** (`PaletteKeyRoutingWindowTests`): Space over the canvas opens
  the palette with the search field focused, "f+" go into the field (the viewport neither frames nor zooms), Return adds a
  node and selects it, ⌘Z removes it in one step, Esc closes the palette and adds nothing. **By hand:** the rows' scrolling
  and where the node lands. **Observed:**
- [ ] **EP-3 Closing the palette.** Open it, then click empty viewport: it closes (and the viewport takes the
  click). Open it, click a top-bar button: it closes. Open it, click the canvas: it closes. Open it, right-click or
  middle-click the canvas or the inspector: it closes. Open it and click its glass padding or caption: it stays open
  and nothing under it reacts. Open it over the inspector (near the window's right edge) and scroll over it: the
  inspector doesn't scroll. Open it and click into an inspector field, or right-click the canvas (its context menu
  opens): it closes, the field has the focus, the menu opens. Escape closes it. **Automated** (`PaletteOverlayWindowTests`:
  `aPressIntoATextFieldClosesItAndTheFieldGetsFocus`, `aRightClickThatOpensAContextMenuClosesItAndTheMenuStillOpens`,
  `theRightAndMiddleButtonsOutsideCloseItToo`, `aPressOnTheViewportClosesIt`, `aPressOnTheCanvasClosesItAndSelectsWhatItHit`,
  `aPressOnItsOwnGlassStaysOpenAndNothingBeneathReacts`, `escapeClosesItAndLeavesTheSelectionAlone`).
  **By hand:** the looks, and the scroll over the inspector. **Observed:**
- [ ] **EP-4 The library's place.** A new window shows the library, captioned "Nodes" above its "Search nodes" field:
  docked at the bottom, a column at the canvas's left edge; docked left, a strip across the canvas's top. It lists
  Value, Profile, Solid, Selection, Feature and Output, each under a header in that category's node-header colour, and
  scrolls when it doesn't fit. Press Library in the header: it goes and the canvas takes its room; press it again: it's
  back. Hide it, save, and reopen the file: it's still hidden, and the top bar never showed "— Edited" for it. Pinned:
  `LibraryViewTests`, `itIsShownByDefaultAndItsVisibilityIsSavedButNotAnEdit`. **Observed:**
- [ ] **EP-5 Click to add.** Pan and zoom the canvas, then click Extrude in the library: an Extrude appears in the
  middle of the visible canvas, selected. Click it a few more times: each lands near the middle, wholly in view, none
  overlapping, and once there's no free room in view the next lands in the middle anyway. ⌘Z removes them one by one.
  Click a row with a slight trackpad wobble: it still adds (no ghost appears). Pinned:
  `aClickAddsTheTypeCentredInTheVisibleCanvasAsOneStep`, `aClickedTypeIsNudgedOffTheNodesAlreadyThere`,
  `aClickedTypeStaysInViewWhenTheCentreIsCrowded`, `aClickThatMovesUnderTheThresholdStillAddsAtTheCentre`.
  **Observed:**
- [ ] **EP-6 Drag to add.** In both docks, drag Fillet from the library onto the canvas and let go: a Fillet lands
  with its top-left corner where you let go, selected; ⌘Z removes it. While dragging, a flat copy of the row follows
  the pointer (its top-left corner at the pointer), over the canvas, the viewport and the inspector, with no shadow.
  Drag a type and let go over the library itself, the viewport, the inspector, or outside the window: nothing is
  added and the ghost goes. Dragged out of the window it stays MetalUI's own drag (no system drag image, nothing in
  another app reacts). Pinned: `LibraryDragTests`, `aRowsGestureIsAZeroDistanceDragInWindowPoints`,
  `theDragGhostIsDrawnAtThePointerOnlyWhileDragging`, `aDraggedLibraryTypeIsPaintedOverTheWindow`; the gesture in a
  scrolling list is this check only. **Observed:**
- [ ] **EP-7 Hover help.** Rest the pointer on Extrude in the library: after about a second a tooltip reads "Extrude:
  profile, distance, mode, reversed → solid". Search "fil": only Selection ▸ Edge Filter and Feature ▸ Fillet stay (the
  palette's matches for "fil"); clear the field: everything is back. Pinned: `hoverHelpNamesInputsThenOutputs`,
  `theSearchIsThePalettes`. **Observed:**
- [ ] **EP-8 Themes.** View ▸ Theme ▸ Alucard: the library's background, headers and text, and the palette's glass,
  rows and caption, all take Alucard's colours at once; no glow or shadow anywhere. Pinned:
  `theLibraryRedrawsInTheChosenTheme`, `aSectionHeaderIsItsCategorysHeaderColour`, `theLibraryRasterizesNothing`.
  **Observed:**
- [ ] **EP-9 Still quick.** With the library shown, drag a node around the §7.2 bracket's graph, drag a library type
  across the window, and scroll the library: it feels as it did before the library (PERF-b still rebuilds the whole
  window; the library's `List` builds only the rows in view). **Observed:**
- [ ] **EP-10 The preview.** In `GraphPanelPreview` (its window keeps one size), EP-1's placement holds in both
  docks, and the library works as in EP-4–EP-7 with the preview's nine node types. **Observed:**
- [ ] **EP-11 Nodes go under the library.** Dock the graph left with the library shown and type "out" in its
  search field. Pan the canvas so a node slides up under the library strip: the node disappears at the canvas's top
  edge and the strip's search field, headers and rows stay whole on top of it. Dock at the bottom and pan a node left
  under the library column: the same at the canvas's left edge. Hide the library and pan a node up past the panel's
  header: it disappears at the canvas's edge, never over the header or the glass padding (gap LF-a, fixed in MetalUI
  0b400b4). Pan the canvas right and down by more than a node's size, then drag a node to the canvas's top-left
  corner, wholly inside it: it draws whole, header and body, not only a slice at its right or bottom (gap LF-b, fixed
  in MetalUI 9ad2254). Pinned: `aNodeUnderTheLibraryStripIsHiddenByIt`,
  `aNodeUnderTheLibraryColumnIsHiddenByIt`, `aNodeAboveTheCanvasNeverCoversTheHeader`,
  `aNodeAtANegativeCanvasPositionDrawsWhole`. **Observed:**
- [ ] **EP-12 The header at the minimum width.** Drag the dock's edge to its narrowest (240 points) with the library
  shown: the 28 pt header's title, Library button and the dock and hide buttons do not overlap or get cut off, and each
  can still be pressed. **Record what gives way first** (the title, or a button). Pinned: `GraphPanelLayout`'s header
  height only; the crowding itself is this check only. **Observed:**

## Group P — the packaged app (packaging)

**Status: NOT RUN.** Following MetalUI's convention (`../MetalUI/docs/verification/human-checks.md`).

Run `scripts/package-app.sh` first; it ends with `==> Wrote …/dist/MetalCreator.app`. How-to: `docs/packaging.md`.

- [ ] **P1 Finder launch, moved.** Copy `dist/MetalCreator.app` to `~/Applications` in Finder and double-click it
  there. The window opens in Dracula, as with `swift run MetalCreatorApp`. Wire a Rectangle into an Extrude and the
  Extrude into an Output, then File ▸ Export STEP…: the file is written and opens in a STEP viewer
  (FreeCAD or any other; without one, `head -c 12` on it prints `ISO-10303-21`). In Activity Monitor,
  select MetalCreator ▸ ⓘ ▸ Open Files and Ports: no path starts with `/opt/homebrew`. Pinned headless:
  `scripts/verify-app.sh` (the self-test with Homebrew unreadable) and `SelfTestTests`. **Observed:**
- [ ] **P2 The document type.** Save a graph as `test.mcgraph` and choose File ▸ Get Info on it in Finder: Kind reads
  "MetalCreator Graph" and "Open with" names MetalCreator. Double-click it: MetalCreator opens and shows that graph
  (MetalUI C8 delivers the file; checks AS-6 and AS-7 cover the double-click and the Dock drop in depth). Pinned:
  `AppBundleInfoTests.itOwnsAndExportsTheMcgraphType`, `itNeedsNoDocumentClassAndDeclaresNoURLScheme`. **Observed:**
- [ ] **P3 Another Mac (optional).** On a second Apple-silicon Mac with macOS 27 and no Homebrew, unzip a copy made
  with `ditto -c -k --keepParent dist/MetalCreator.app MetalCreator.zip`. Gatekeeper refuses the ad-hoc app at first;
  Control-click ▸ Open (or System Settings ▸ Privacy & Security ▸ Open Anyway) opens it, and P1's export works.
  **Observed:**
- [ ] **P4 Developer ID (optional, needs your identity).**
  `METALCREATOR_SIGN_IDENTITY="Developer ID Application: …" scripts/package-app.sh` passes; `codesign -dv
  dist/MetalCreator.app` shows your TeamIdentifier and `flags=0x10000(runtime)`, and the verify step says dyld printed
  no load list. Then notarize by hand (`docs/packaging.md`): `spctl --assess --type execute --verbose
  dist/MetalCreator.app` reads "accepted, source=Notarized Developer ID". **Observed:**

## Group AS — the app shell on MetalUI C8

**Status: NOT RUN.** Following MetalUI's convention (`../MetalUI/docs/verification/human-checks.md`, its AS1–AS10).

Run `swift run MetalCreatorApp` for AS-1 to AS-5 and AS-8 to AS-10, and `scripts/package-app.sh` first for AS-6 and AS-7. The
model's side of each check is pinned headless (`AppModelCloseTests`, `WindowChromeTests`, `AppModelOpenURLTests`,
`TitleBarClearanceTests`, `TopBarClearanceRenderTests`, `TitleBarClearanceWindowTests`, `WindowDragWindowTests`,
`SketchWindowDragWindowTests`, `SaveChangesAnswerTests`); what MetalUI's window, menu and
Finder do with it is these checks only (gap M6-e is adopted: `TestWindow.requestClose()` and `presentedAlert` could drive
the window half; no test does yet). The window drag is pinned only as far as the platform being asked
(`TestWindow.windowDrags`, MetalUI C22's `performWindowDrag`); that AppKit then moves the window is AS-5.

Product decisions behind these checks (the user approved the recommended default of each on 2026-10-09/10): (1) the
hidden title bar ships with MetalUI C22's window drag (amended 2026-10-12 by the C22 plan `2026-10-12-adopt-c22`, User
decision 3, approved by the user: merged before AS-5) and stays only if AS-5 shows the window drags; if it doesn't, the
one `windowStyle` line (that plan's Task 3 commit) is reverted alone; (2)
a Finder open of the file already open does nothing; (3) a typed but uncommitted inspector value counts as a change when
a Finder open arrives; (4) the top bar keeps the name and "— Edited"; (5) close and quit share one alert; (6) an open
onto edited work asks "Discard unsaved changes?". Gap C8-a was reported to the MetalUI session on 2026-10-10 and is fixed by C22.
The window drag's own decisions (which regions drag, whether a double click zooms) are in the C22 plan's "User decisions"
and are recorded here once the user has answered them: the written default is the top bar's empty space and the strip above it,
and a double click does nothing.

- [ ] **AS-1 Close with unsaved changes.** In an empty window add a node, then press the close button. A sheet asks "Do
  you want to save the changes to “Untitled”?" with Save, Don't Save and Cancel; Return is Save, Esc is Cancel. Cancel:
  the window stays, the change is still there, and pressing ⌘W asks again. Save: the save panel opens (Untitled.mcgraph);
  cancelling that panel keeps the window; choosing a folder saves and closes the window and the app ends. Reopen,
  change a value, close, Don't Save: the app ends and the file on disk is unchanged. Make the file read-only on disk,
  change a value, close, Save: an alert says the save failed and the window stays. Press the close button twice
  quickly: one sheet. With nothing changed (or right after a save) the window closes at once. Type 75 into a number
  field without pressing Return, then close: the sheet appears. **Observed:**
- [ ] **AS-2 Quit with unsaved changes.** Change a value, then press ⌘Q (and, separately, Dock icon ▸ Quit and the
  MetalCreator menu ▸ Quit): the same sheet. Cancel keeps the app; Don't Save quits; Save writes the file, then quits.
  While the sheet is up, ⌘Q and ⌘W open no second sheet. With no changes ⌘Q quits at once. **Observed:**
- [ ] **AS-3 Title and edited dot.** The Window menu and Mission Control name the window "Untitled", then the file's
  name after a save or an open. The close button shows AppKit's edited dot after a change and loses it after a save or
  an undo back to the saved state; New resets the name. The top bar still reads the name and "— Edited". **Observed:**
- [ ] **AS-4 Proxy icon.** Spec §6.1's window shows the document's file in the title bar. The title bar is hidden now (plan
  `2026-10-12-adopt-c22`): record whether AppKit draws the title or the proxy icon at all (expected: neither, and the Window
  menu still names the document, `representedURL` is still set; the top bar names it). **Observed:**
- [ ] **AS-5 The top bar under the window buttons, and dragging the window by it.** (The live test of the hidden title bar,
  gap M6-c, and of MetalUI C22's `WindowDragGesture`, gap C8-a: `windowStyle: AppLayout.windowStyle` in
  `Sources/MetalCreatorApp/main.swift`. MetalUI's own WD1–WD7 ask the same of its demo.) The three window buttons sit over the
  glass top bar's left end, the document name starts clear of them (8 pt past the zoom button), and nothing overlaps at the
  minimum window width (1000 × 640). Enter a sketch (Edit sketch on a Sketch node): the toolbar starts clear of the buttons too.
  Enter full screen (⌃⌘F): the buttons leave and the content moves back to the bar's left edge; leave full screen and it clears
  them again. **Drag the window by the gap between the name and the Preview picker, by the document's name, and by the strip
  above the bar (also in the row beside and between the window buttons): the window moves with the pointer from the first few
  points, follows it all the way and stays where it is dropped.** Press and release in the gap without moving: nothing moves
  and the viewport is not clicked. Right-click the gap: the window doesn't move. Double-click the gap and the strip: record
  whether the window zooms (expected: no). Drag the window with a model in the viewport: the camera doesn't move. Pinned
  headless, up to the platform being asked to move the window: `WindowDragWindowTests`, `SketchWindowDragWindowTests`,
  `TitleBarClearanceWindowTests`. **Observed:** The buttons' placement only (the drag parts are not recorded): the user signed off the traffic lights on 2026-11-09 ("the traffic lights look great we can consider that fixed"; AS-a, MetalUI PR #248 adopted, the buttons centred on the top bar's glass).
- [ ] **AS-6 Finder double-click (packaged app).** Copy `dist/MetalCreator.app` to `~/Applications`. Double-click a saved
  `.mcgraph` in Finder: MetalCreator launches and shows that graph, with no "cannot open files" alert. With the app
  running and unchanged, double-click another `.mcgraph`: it replaces the document. After a change, double-click
  another: the "Discard unsaved changes?" question appears; Cancel keeps the document, Discard Changes opens the file.
  Double-click the file that is already open, changed or not: nothing happens (it is not reloaded). Type a value into
  an inspector field without pressing Return, then double-click another file: the question appears. (MetalUI has not
  measured Finder either: its AS9.) **Observed:**
- [ ] **AS-7 Dock drop, `open`, and the command line.** Drag a `.mcgraph` onto the Dock icon, running and not running:
  it opens. Drag two files at once: the last one stays open. `open -a ~/Applications/MetalCreator.app file.mcgraph`
  opens it. `swift run MetalCreatorApp file.mcgraph` and `swift run MetalCreatorApp relative/path/file.mcgraph` (from another
  directory than the file's) open it once (not twice), and a path that doesn't exist shows an alert. **Observed:**
- [ ] **AS-8 Controls stay controls under the drag.** Click Undo, Redo, the Preview picker and Export: each works, and the window
  doesn't move. Press on each of them and drag 40 points away: the window doesn't move (record what the control does). Press
  in the glass's padding just below the buttons, or in a gap between two buttons, and drag: the viewport orbits and the window
  doesn't move (by design these places are not handles: User decision 1). Start a drag just under the bar, on the viewport: it orbits as before.
  Pinned: `aPressDragOnABarControlNeverAsks`, `thePaddingBelowTheControlsIsNotAHandle`, `aDragBelowTheBarStillOrbitsTheViewportAndDoesNotAsk`.
  **Observed:**
- [ ] **AS-9 The sketch toolbar drags too.** In a sketch, drag the window by the "Sketch" label, by the gap before Finish and by
  the strip above the bar, over its whole 22 points (the top 12 are the margin, the lower 10 lie over the toolbar's glass, whose backdrop has a
  drag gesture of its own; the strip is drawn above it): it moves. Press and drag from a tool button, Construction, Delete and Finish: it doesn't. Make the
  window its smallest (1000 wide): record how small the gap before Finish gets (the strip still drags). Pinned:
  `SketchWindowDragWindowTests`. **Observed:**
- [ ] **AS-10 The edges of a drag.** Drag the window by the bar and release outside the window, over the Dock and over the menu bar:
  the window ends where you let go, and the pointer, hover highlights and cursors are normal at once; a click and a drag in the
  viewport work on the next try. Switch away with ⌘-Tab mid-drag and back: nothing is stuck. Drag across to a second display, if
  there is one. In full screen drag the strip: nothing moves and nothing breaks (MetalUI's WD6). Drag, then undo a change from the
  Undo button: the document and the window are fine. **Observed:**

## Group S4 — the Sketch and Plane from Face nodes (S4)

**Status: NOT RUN.** S4 adds no views; this checks that the two new nodes reach the running app.

Run `swift run MetalCreatorApp`, with the preview mode set to Selected node.

- [ ] **S4-1 The new nodes in the palette.** Open the add-node palette over the canvas and search "sketch", then
  "face": Sketch and Plane from Face are listed. Add both. Sketch draws with inputs `plane` and `references` and
  outputs `profiles` and `measurements`; select it: its badge is a warning, "Draw a closed shape in the sketch to make
  a profile.", and the viewport shows nothing. Plane from Face draws with input `solid` and output `plane`; select it:
  its badge is an error until a solid is wired. Wire an Extrude's solid into it and select it again: the error reads
  "Pick a face for this plane to sit on." Nothing crashes, Undo removes each node, and Save then Open keeps both.
  Known (S5): exposed-dimension sockets aren't drawn, and neither node has inspector controls of its own. Pinned:
  `theBuiltInsAreTheSliceAndTheSketcherNodesInSixCategories`, `aNewSketchHoldsAnEmptySketchOnXYAndAsksForAShape`,
  `aMissingUnreadableOrStalePickIsAPlainError`, `aSketchSettingRoundTripsThroughAFile`. **Observed:**

## Group TH — themes: custom themes, `.mctheme` files and the theme editor

**Status: NOT RUN.** Run `swift run MetalCreatorApp`. Your own themes are saved in
`~/Library/Application Support/MetalCreator/Themes`; move that folder aside first to start clean, and back afterwards.

- [ ] **TH-1 The editor.** View ▸ Theme lists Dracula, Alucard and Nord, then Edit Themes…. Choose it: a glass panel
  opens at the top right below the top bar, over the inspector, as tall as the window allows, and lists every role
  under its group with its hex and a colour well; it scrolls. Dracula's name field and Dark controls toggle are disabled and
  a line says built-ins are read-only. Drag or scroll on the panel: the viewport neither orbits nor zooms. Done (or
  Escape) closes it. Dock the graph at the bottom (Bottom) and open the editor again: it ends a margin above the graph
  panel, which stays whole; drag the panel's top edge up and down: the editor follows. On the Chamfer, press "Pick
  edges in view…", then open the editor: the first Escape cancels the pick (the banner's Cancel runs first) and the
  editor stays open; a second Escape closes it. Pinned:
  `theEditorFloatsAtTheTopRightBelowTheTopBarAndFillsTheHeight`, `theEditorStopsAboveAGraphPanelDockedAtTheBottom`.
  **Observed:**
- [ ] **TH-2 Duplicate, rename, dark.** Duplicate: "Dracula Copy" is shown and View ▸ Theme lists it after a divider.
  Type "Midnight" in the name field (F, + and − type, the viewport doesn't frame or zoom) and press Return: the
  editor's menu and View ▸ Theme say "Midnight". Type "nord" and press Return: "There’s already a theme called “nord”."
  and the field shows "Midnight" again. Turn Dark controls off: the window and its buttons turn light. Pinned:
  `ThemeEditorModelTests`. **Observed:**
- [ ] **TH-3 Colours.** Click a role's colour well: MetalUI's colour panel opens. Drag in
  its square: the role's colour changes as you drag, on the panels and in the viewport (try Selection, Solid nodes,
  Shading). Glass, Glass hairline and Edges offer opacity, others don't. With VoiceOver on, move to a role's well: it
  reads the role's name (e.g. "Selection"), then "colour well" and its value. Quit and relaunch: Midnight is shown,
  with your colours. Pinned: `theColourBindingReadsAndWritesTheRole`, `manyQuickEditsKeepTheLastColour`. **Observed:**
- [ ] **TH-4 Export and import.** Export… offers "Midnight.mctheme"; save it to the Desktop and open it in a text
  editor: small JSON, every role as `#rrggbb`. Change `"selection"` to `"pink"` and save as `bad.mctheme`; Import…
  it: "“bad.mctheme” couldn’t be imported. ‘selection’ isn’t a colour like #ff79c6." Import `Midnight.mctheme`:
  "Midnight 2" is shown. Pinned: `ThemeImportExportTests`. **Observed:**
- [ ] **TH-5 Delete and launch.** Delete… asks first; Cancel keeps it, Delete removes it and Dracula is shown. With
  two custom themes, press Delete… on one, choose the other from View ▸ Theme, then press Delete: the first is
  removed, the one shown stays. Choose Nord, quit and relaunch: Nord is shown. Put a file named `junk.mctheme`
  containing "nope" in the themes folder and relaunch: the app starts, and Edit Themes… says “junk.mctheme” was
  skipped and why. Pinned: `aDeleteConfirmationStaysWithItsTheme`, `filesThatCantBeReadAreReported`,
  `theRememberedCustomThemeIsShownAtLaunchAndAGoneOneFallsBackToDracula`. **Observed:**
- [ ] **TH-6 MetalUI's controls follow the theme.** In each built-in and in a custom theme, the top bar's buttons, the
  Preview and Export menus, the inspector's fields and sliders, and the editor's own controls are drawn in the theme's
  colours (Dracula: node-body grey buttons, purple accent), not MetalUI's blue defaults. Pinned:
  `metalUIsControlsTakeTheThemesTokens`. **Observed:**

## Group S5 — the sketch editor in the viewport (S5a)

**Status: NOT RUN.** Run `swift run MetalCreatorApp`. Add a Sketch, wire its `profiles` into an Extrude (10 mm) and
that into an Output. Select the Sketch.

- [ ] **S5-1 Entering.** The inspector shows "Edit sketch". Press it: the camera turns to look straight down at XY,
  orthographic; the ground grid gives way to a grid on the sketch plane; the top bar shows the sketch toolbar (Sketch,
  Select, Line, Arc, Circle, Point, Dimension, Construction, Delete, Finish) and the inspector "Nothing drawn yet. Pick
  Line (L), Arc (A) or Circle (C).", the CONSTRAIN buttons (all dimmed), DIMENSIONS and CONSTRAINTS. The pointer is a
  crosshair. **Observed:**
- [ ] **S5-2 Drawing a rectangle.** Press L and click four corners, then click the first corner again: each line is
  cyan while it can move; the rubber band follows the pointer; a near-horizontal or near-vertical line snaps and the
  readout drops. The last click closes the loop on the first point. Press Esc: the chain ends. The Extrude shows a
  ghosted box under the sketch. **Observed:**
- [ ] **S5-3 Inference and ⌘.** Draw a nearly horizontal line holding ⌘: it doesn't snap (gap S5-a is adopted; C16-2 checks the
  still-pointer half). **Observed:**
- [ ] **S5-4 Constraints and dimensions.** Choose Select, click two lines (both turn green); the inspector's
  Perpendicular, Parallel and Equal buttons are enabled, the rest dimmed with a tooltip saying what to select. Press D,
  click the bottom line, then empty space: "Length d1" appears with its value. Type 80 in its value field and press
  Return: the rectangle and the extrusion follow. Add dimensions until the readout says "Fully constrained": the lines
  turn the foreground colour. Add a conflicting constraint: the readout and the conflicting rows turn red, and Remove
  on the extra one fixes it. **Observed:**
- [ ] **S5-5 Dragging.** With Select, drag a free corner: the sketch follows live and stays constrained; the extrusion
  updates once, on release; one ⌘Z undoes the whole drag. A drag on empty space pans (S5-9); right-drag and middle-drag
  pan, scroll zooms. **Observed:**
- [ ] **S5-6 Exposing.** Turn on "Expose as input" for d1, then Finish (⏎): the Sketch node on the canvas shows a `d1`
  input with "80 mm". Wire a Number into it: the part follows the Number. Edit sketch again, rename d1 to `width`: the
  wire moves to `width`. Renaming it `plane` is refused in words. **Observed:**
- [ ] **S5-7 Keys stay where they belong.** While sketching, click into a dimension's name field and type "lad":
  the letters go into the field, the tool doesn't change. Click the Sketch node on the graph canvas (it is the graph's
  selection) and press ⌫, then fn-⌫ (or ⌦ on an extended keyboard), with nothing selected in the sketch: no graph node
  is deleted and sketch mode stays. Select a line and press fn-⌫: the line is deleted. Press Esc twice with nothing in
  progress: sketch mode ends and the top bar comes back. **Observed:**
- [ ] **S5-8 The chrome is not the sketch.** With Line active, click in the gaps between the toolbar's buttons, on
  the inspector's "DIMENSIONS" label and on its readout, and scroll over both: nothing is drawn, no rubber band
  follows the pointer under the panels, and the view doesn't zoom. Choose Select, select a line and click a gap in the
  toolbar: the selection stays. Right-click a ghosted face: no menu opens (Look At would turn the camera, S5-9).
  **Observed:**
- [ ] **S5-9 The camera stays on the sketch plane.** While sketching: the view cube, its house icon and its
  camera menu are gone. Drag on empty space (any tool), right-drag and middle-drag: each pans, the view never turns.
  Scroll and pinch zoom toward the pointer. A click where the cube was draws there. With Select, a drag on a point
  still moves the point. Pan away and press F: the sketch is framed again, still face-on (a lone circle away from the
  origin is framed whole). Press Edit sketch and scroll at once, during the turn: the view still ends face-on. In a new
  document (Sketch → Extrude → Output), edit the sketch and draw a closed rectangle: the extrusion appears and the
  camera stays face-on. Finish (⏎): the cube and its controls are back, the camera hasn't moved, and a drag on empty
  space orbits again. **Observed:**
- [ ] **S5-10 The pointer readout.** Press L and click once: a small glass chip (no shadow) sits centred just above
  the pointer and reads the line's length and angle, e.g. "24.5 mm · 30.0°" (counter-clockwise from the sketch's +x,
  0 to under 360°); near-horizontal, it reads the snapped values ("… · 0.0°"). Move the pointer just under the top
  bar: the chip flips below the pointer, never under the bar's glass; next to the graph panel or the inspector: it
  stays inside the uncovered area, never under them. Middle-drag and scroll with a line in progress: the chip and the
  rubber band follow the pointer. Esc, the second click of a circle, leaving the view, or moving onto the toolbar or
  inspector: the chip goes. Circle after the centre: "⌀ 20.0 mm". Arc: "R 12.0 mm" after the centre, then
  "R 12.0 mm · 90.0°" after the start; nearly a full turn reads "360.0°". Point: the pointer's position, "12.0, 8.5"
  (over an existing point, that point's position, though a click there adds nothing). Select and Dimension: none.
  Finish: none. Select, then drag the free end of a lone line: the chip follows the pointer and reads the line's length
  and angle as solved (a dimensioned line keeps its length however far you drag); an arc's start or end: "R … mm · …°";
  a rectangle's corner, a circle's centre or a free point: its position. Release: the chip goes. **Observed:**

## Group S5b — the sketch editor's tools and inference (S5b)

**Status: NOT RUN.** Run `swift run MetalCreatorApp`. Add a Sketch, wire its `profiles` into an Extrude (10 mm) and
that into an Output, select the Sketch and press "Edit sketch".

- [ ] **S5b-1 Trim and Extend.** Draw two crossing lines. Press T and click one line's end beyond the crossing: that
  span goes, one ⌘Z brings it back. Choose Extend and click near the free end of a short line that points at another
  line: it grows to meet it. Extend a line that meets nothing: the inspector says "There is nothing to extend Line 1
  to." and nothing changes. Pinned headless by `ModifyToolTests`. **Observed:**
- [ ] **S5b-2 Fillet.** Draw a rectangle, choose Fillet: the inspector shows "Click a corner where two lines meet."
  and Radius "5 mm". Click a corner: it rounds, with a radius dimension. Type 500 in Radius and click another corner:
  "Radius 500 mm is too large for this corner (max ≈ …)." and nothing changes. F still frames the sketch. Pinned by
  `FilletToolTests`. **Observed:**
- [ ] **S5b-3 Mirror.** Draw a construction line (X) and a shape beside it. With Select, click the shape's lines,
  choose Mirror and click the construction line: a mirrored copy appears; drag an original corner: its copy follows,
  mirrored. With nothing selected, Mirror says "Select the geometry to mirror first." Pinned by `MirrorToolTests`.
  **Observed:**
- [ ] **S5b-4 Pattern.** Draw a small circle and a point beside it; select the circle, choose Pattern, set Instances
  to 6 and click the point: six circles around it. With Select, select one circle, choose Pattern again and click a line: copies along it,
  Spacing apart (type 15).
  Instances "1" is refused in words. Pinned by `PatternToolTests`. **Observed:**
- [ ] **S5b-5 3-point arcs.** Press A twice: "3-Point Arc ✓". Click a start, an end, then move the pointer: the arc
  bends through it, the readout shows the chord, then "R … mm · …°"; click: the arc is drawn. A third click in line
  with the ends draws nothing. Press A again: back to the centre arc. Pinned by `ThreePointArcTests`. **Observed:**
- [ ] **S5b-6 Inference and glyphs.** With Line, move over an existing line: the rubber band's point jumps onto it and
  a green "Point on" chip sits below right of the pointer; click there and drag the line away with Select: the point
  stays on it. Over a point: "Coincident". From an arc's end, draw along its tangent: "Tangent", and the line stays
  tangent when the arc is dragged. Near the right or bottom of the view, the chip moves left or up. Pinned by
  `InferenceTests`, `InferenceGlyphTests`. **Observed:**
- [ ] **S5b-7 Double-click to edit.** Finish the sketch. Double-click the Sketch node on the graph canvas: sketch mode
  opens as with "Edit sketch". Two clicks too slow for the system's double-click speed, or a double click on another node, only
  select. While sketching, draw a line's first point and double-click the Sketch node: nothing changes (the line in
  progress, the selection and the view stay). The system's double-click speed decides (gap S5-b is adopted; C16-3 checks
  it). Pinned by `DoubleClickTests`, `SketchDoubleClickTests`, `CanvasDoubleClickWindowTests`.
  **Observed:**
- [ ] **S5b-8 The toolbar fits.** At the default window size, every tool (Select … Pattern), Construction, Delete and
  Finish are visible in the top bar, none clipped. Not pinned (a toolbar's width against the window's is measured only
  by eye). **Observed:**

## Group M7 — measure and record: canvas culling, resizing, smoothness

**Status: NOT RUN.** Following MetalUI's convention (`../MetalUI/docs/verification/human-checks.md`).

The canvas builds only the nodes and wires that can show (`EditorModel.drawnNodes`, a margin of
`EditorModel.cullingMargin` points past every edge), and the numbers in `docs/verification/performance.md` are
headless cold frames with no display link. These checks are what only the real window can show. Run
`swift run -c release MetalCreatorApp` (release: a debug MetalUI draws about 45× slower, gap PERF-a) and build a graph
of about 50 nodes, like the benchmark's (`FiftyNodeGraph`): a row of Rectangle → Extrude → All Edges → Fillet → Output,
wired, then copied and pasted until there are ten rows, spread out so the graph is several canvases wide and tall.
Save it; M7-1 to M7-4 use it, and M7-4 also the §7.2 bracket.

- [ ] **M7-1 Panning and zooming, both docks.** Docked left, pan quickly in circles with a two-finger scroll, then scroll
  with ⌘ to zoom all the way out and back in, quickly, several times; then dock at the bottom and repeat. No node or
  wire pops in late, flickers or is missing at the canvas's edges, and a wire between two nodes both out of view
  still crosses the view where it should. Zooming out past half size, the nodes' rows go and come back at the same
  zoom; headers, titles, sockets and wires stay, and clicking a node or dragging a wire between sockets still works
  there. Pinned: `CanvasCullingTests` (`nodesWhollyOutsideTheDrawnRectAreNotDrawn`,
  `aWireCrossingTheViewWithBothEndsOutsideIsDrawn`, `theNodesInViewStillPaint`, `aZoomedOutNodeDrawsWithoutItsRows`).
  **Observed:**
- [ ] **M7-2 A refused wire at the edge.** Pan so that a node straddles the canvas's right edge (then its bottom
  edge). Drag a wire from an incompatible socket onto it: it shakes, whole where it shows, with nothing cut off or
  missing, and settles back. Pinned: `theNodesInViewStillPaint`. **Observed:**
- [ ] **M7-3 Resizing.** Dock left with nodes below the window's bottom edge (pan up until some rows are just out of
  view). Enter full screen (⌃⌘F, or the green button): the nodes the taller panel uncovers appear at once, without
  moving the pointer. Leave full screen, then click the green button's Zoom (⌥-click) and drag the window's corner
  quickly larger and smaller; dock at the bottom and widen the window past nodes off its right end. Every uncovered
  node and wire appears; none stays missing until the next pan. Pinned: `aGrownWindowRebuildsTheCanvasWithWhatItUncovers`,
  `aNewSizeReachesObserversOneTaskAfterTheDraw`, `aBiggerWindowDrawsMore`. **Observed:**
- [ ] **M7-4 Smoothness.** Pan the 50-node graph (zoom 1) and orbit the bracket with the panel shown: both feel
  smooth, no stutter. Zoomed all the way out, panning may hitch (PERF-b, recorded in performance.md): note whether
  it does. Optionally confirm with Instruments' Animation Hitches or Core Animation FPS template, attached to the
  release app, and write the frame rate here. **Observed:**

## Group MS — multi-select (sub-project A)

**Status: PENDING.** Plan `2026-10-09-multi-select.md`, spec `2026-10-09-selection-groups-comments-design.md` §3 and
its Errata (A: multi-select). The tests pin the model; these check the gestures and keys through a real window (gap
M6-e is adopted: the graph's keys and the Edit chords are driven in groups CT and M6, the gestures not yet). Run `swift run MetalCreatorApp` on a saved bracket, docked left, then MS-8 docked
at the bottom too.

- [ ] **MS-1 Clicks.** Click a node, then ⌘-click two more: all three are selected; ⌘-click one of them again: it
  alone is deselected. ⇧-click a selected node: it stays selected. Click one of several selected nodes: only it stays
  selected. ⌘-click and ⇧-click empty canvas: nothing changes; a plain click there clears. Pinned:
  `MultiSelectPointerTests`. **Observed:**
- [ ] **MS-2 Drags.** Select three nodes, then drag one of them: all three move, and one ⌘Z puts them back. ⌘-drag a
  selected node: all move and all stay selected. ⇧- or ⌘-drag an unselected node: it joins and everything moves. ⌥-drag
  one of the three: three ghosts follow and three copies land, selected, as one undo step; ⌥-click without moving:
  nothing is copied. Pinned: `commandDragMovesTheSelectionAndKeepsIt`, `aModifiedDragOnAnUnselectedNodeAddsItAndMovesEverything`,
  `optionDragCopiesTheWholeSelectionOnlyOnceItMoves`. **Observed:**
- [ ] **MS-3 Box select and pan** (the user's Gate G answer (b), 2026-10-09). Select a node, then drag on empty
  canvas over two others: a box selects exactly those two (the first is dropped) and the canvas doesn't move; a plain
  drag over nothing clears the selection. ⇧-drag a box over two unselected nodes: they join the selection. ⌘-drag a
  box over one selected and one unselected node: they swap. Start a ⇧-box and let go of ⇧ just before the button: the
  box still adds (nothing selected before is lost). Grow a ⌘-box over a node, then shrink it away: the node is as it
  was. Middle-drag from empty canvas, then from a node: the canvas pans with a closed hand, nothing is selected or
  moved, and the viewport behind the panel doesn't move; two-finger scroll pans too. Hold the middle button, click a
  node, keep moving: the pan stops and doesn't jump. Pinned: `BoxSelectModeTests`, `MiddlePanTests`. **Observed:**
- [ ] **MS-4 ⌘A and Esc.** Click the canvas, ⌘A: every node is selected. Click into an inspector number field, ⌘A:
  the field's text is selected and the canvas selection doesn't change; the same in the open palette's search field.
  Esc with the palette open closes it and keeps the selection; Esc again clears the selection. Start dragging a wire
  and press Esc with the button still held: the wire vanishes, and releasing over a socket connects nothing (record
  whether the Esc arrives during the drag at all). ⌥-drag ghosts then Esc: they vanish. ⇧-box then Esc: the selection
  is as before the box. With Pick edges in view under way, Esc cancels the pick and keeps the selection. Drag a node
  and, with the button still held, press ⌘A and → : nothing changes, and after the release one ⌘Z puts the node back.
  Pinned: `SelectionKeyTests`, `aNudgeDuringAMoveKeepsItOneUndoStep`. **Observed:**
- [ ] **MS-5 Arrows.** Select two nodes, click empty canvas with ⇧ (so no field has focus), press → three times:
  they move 3 points right, and ⌘Z three times puts them back step by step. Hold ⇧→ for a second: they glide right
  10 points per repeat, and one ⌘Z undoes the whole hold. Docked left, ↓ moves them down the screen. In a focused
  inspector field the arrows move the caret instead. Pinned: `NudgeTests`. **Observed:**
- [ ] **MS-6 F.** Select a node far off screen, put the pointer over the graph canvas and press F: the canvas pans and
  zooms so it is centred with a margin. With nothing selected, F frames every node. With the pointer over the
  viewport, F frames the part as before; in a focused inspector field F types. Pinned: `FramingTests`,
  `AppInputTests.fFramesTheGraphOverItsCanvasAndTheViewportElsewhere`. **Observed:**
- [ ] **MS-7 Panel hidden.** Hide the panel (Tab with the pointer off the canvas), then ⌘A and Delete: no node is
  deleted (show the panel to check); arrows move nothing. Pinned: `selectAllDoesNothingWhileThePanelIsHidden`,
  `withNothingSelectedOrThePanelHiddenTheKeyGoesOn`. **Observed:**
- [ ] **MS-8 Draw order.** Overlap three nodes, select the two at the back: they draw above the third, and a click
  where all three overlap selects the topmost drawn one. Docked at the bottom too. Pinned:
  `selectedNodesDrawLastAndAreHitFirst`. **Observed:**

## Group NF — naming: face picks on merged faces

**Status: NOT RUN.** Plan `2026-10-09-naming-face-picks.md`. The tests pin the behaviour; this checks that the two new
warnings read well where they appear.

- [ ] **NF-1 The two warnings.** Trigger both in `swift run MetalCreatorApp` and read each in the node's status badge
  and in the inspector: they wrap, aren't cut off, and say what to do. (1) Plane from Face's merged-pick warning:
  a Plane from Face on a face a union merged (S5c's New sketch on face, once it lands; before that, a document saved
  by a test, since the app can't pick a face yet), then unmerge it so the choice is a guess (a pick made before
  positions were recorded). (2) Edges by Tag's ambiguous-pick warning: a hole rim picked on a merged side, then a
  change after which two parts each have a rim. Record which of the two you could reach (the second needs both operands to have a rim after an edit; if you can't
  get there, write that, the tests pin both). Pinned:
  `aPlanePickWithoutAPositionWarnsOnceTheFaceHasComeApart`, `aGuessBetweenOperandsIsReportedNotSilent`.
  **Observed:**

## Group CM — canvas comments (sub-project B)

**Status: PENDING.** Plan `2026-10-09-comments.md`, spec `2026-10-09-selection-groups-comments-design.md` §7 and its
Errata (B: comments). The tests pin the model and the headless frames; these check the gestures, keys, menu and the
inspector's text field through a real window (gap M6-e is adopted: the typing, the note box and the Undo are driven in group
CT, the rest not yet). Run `swift run MetalCreatorApp`
on a saved bracket, docked at the bottom; CM-9 docks left.

- [ ] **CM-1 Add Note.** Put the pointer over the canvas and press ⌘⇧N: a muted 160 × 100 note reading "Note"
  appears with its top-left under the pointer and is selected (ringed, with a small square handle at its bottom-right
  corner). ⌘Z removes it, ⇧⌘Z brings it back. Right-click empty canvas: the menu offers Add Note and Frame Selection
  (greyed with nothing selected); Add Note puts a note where you clicked. Pinned: `CommentCreationTests`. **Observed:**
- [ ] **CM-2 Frame Selection.** Select two or three nodes and press ⌘⇧C (and again from the right-click menu): a
  muted frame titled "Frame" appears around them, 24 points clear of the nodes on every side with a title bar above,
  and is the only thing selected. With nothing selected ⌘⇧C does nothing and the menu item is greyed. ⌘C alone still
  copies. Pinned: `frameSelectionPadsTheBoundsAndAddsATitleBarAndSelectsTheFrame`,
  `frameSelectionIsDisabledWithNothingSelected`. **Observed:**
- [ ] **CM-3 Draw order and hits.** Make a frame around two wired nodes with a note overlapping one of them. The frame
  is behind the wires, the wires are behind the note, the note is behind the nodes. Click a node inside the frame: the
  node is selected. Press on empty space inside the frame and drag: a box starts (the frame is not grabbed). Press on
  its title bar or its 6-point inner edge: the frame is grabbed. A press anywhere on the note grabs it. Overlap two
  notes and select the lower one: it comes to the front. Pinned: `CommentHitTests`, `CommentRenderTests`.
  **Observed:**
- [ ] **CM-4 Frames carry their nodes.** Drag the frame by its title bar: the frame and the nodes whose centres were
  inside move together and one ⌘Z puts them all back. Drag one node out past the frame's edge: it is no longer
  carried. Drag a frame over other nodes: only the nodes it held when the drag began come along. Select a frame and
  press → : it nudges with its nodes. Delete the frame: the nodes stay. ⌥-drag a frame: a copy lands without the
  nodes. Pinned: `CommentMoveTests`, `CommentEditingTests`. **Observed:**
- [ ] **CM-5 Resize.** Select a note: drag its bottom-right handle: the top-left stays put and the size follows the
  pointer; it stops at 80 × 40. The same for a frame, whose nodes stay where they are. One ⌘Z undoes the whole drag.
  An unselected note's corner grabs the note instead. Zoom out to 25%: **record whether the 12-canvas-point handle
  (3 screen points) can still be grabbed** (User decision 12). Pinned: `CommentResizeTests`. **Observed:**
- [ ] **CM-6 Selection and clipboard.** Box-select over a note and a node: both are selected. A box drawn wholly
  inside a frame, among its nodes, selects the nodes and not the frame; a box crossing its edge or title bar selects it
  too. ⌘A selects every node and comment. ⌘C and ⌘V paste copies of notes and frames, offset down and right and
  selected; ⌘D duplicates; ⌘X cuts (one ⌘Z brings the cut items back); Delete removes selected comments with selected
  nodes in one step. Drag a node while a note is also selected: both move. Pinned: `CommentSelectionTests`,
  `CommentEditingTests`, `CommentMoveTests`. **Observed:**
- [ ] **CM-7 Inspector.** Select one note: the inspector shows a text box and seven accent swatches. Type two lines
  (Return makes a line break), then click empty canvas: the note shows both lines and one ⌘Z removes the edit. Type
  again and press ⌘↩: the text commits at once (gap CM-a, closed by MetalUI C9; Return alone still breaks the line);
  click away and the text commits. Select another comment while typing: the text lands
  on the note it was typed into. Pick an accent: the note re-tints at once, in each of the three themes. Select one
  frame: a title field and the swatches; Return commits "Front plate"; clearing it and pressing Return refuses with
  "A frame needs a title." and the old title returns. Select two comments: "2 comments selected". Pinned:
  `CommentInspectorTests`. The field losing focus commits the text; through the window only the canvas editor's focus loss is driven
  (`clickingIntoTheInspectorsBoxCommitsTheCanvasEditFirst`, group CT), not this box's own (gap M6-e is adopted), so only the
  model-level commit is pinned here, and **record whether clicking away from the text
  box, not only onto the canvas, commits it.** **Observed:**
- [ ] **CM-8 Saving.** Save with notes and frames, close, reopen: they are where they were, with their text, titles and
  accents; ⌘Z has nothing to undo. Open a file saved before comments: it opens unchanged. Editing a note marks the
  document edited. Pinned: `CommentFileTests`. **Observed:**
- [ ] **CM-9 Docked left.** Dock the panel left: comments are drawn transposed with the nodes, a frame still surrounds
  the same nodes, and Add Note, Frame Selection, moving and resizing behave as at the bottom (resize follows the pointer
  as drawn). Pinned: `CommentSelectionTests`, `CommentResizeTests`, `CommentCullingTests`. **Observed:**
- [ ] **CM-10 Cost.** Paste a few hundred notes (⌘V repeatedly) and pan, then zoom all the way out: panning is as smooth
  as with the same number of nodes, and the notes and frames cast no shadow. Pinned: `CommentCullingTests`,
  `eachCommentIsAFewRects`. **Observed:**

## Group CT — typing on the canvas (Comments typing plan)

**Status: PENDING (what only a person can judge).** Plan `2026-10-10-comments-canvas-typing.md`, spec
`2026-10-09-selection-groups-comments-design.md` §8 and its Errata (B: typing on the canvas). The tests pin the model and
the headless frames, and since the test-harness adoption (plan `2026-10-12-adopt-test-harness.md`, gap CT-c) they also
drive the double click, the focus and the keys through the app's real window: `CanvasNoteTypingWindowTests`,
`CanvasTitleTypingWindowTests`, `CanvasTypingKeysWindowTests`, `CanvasTypingFocusWindowTests`, `CanvasTypingUndoWindowTests`. A clause marked
**Automated** below has no manual step; what stays is how it looks and what the real machine does. Run
`swift run MetalCreatorApp` on a saved bracket with a note and a frame; CT-5 docks left.

- [ ] **CT-1 A note (the look).** Double click a note: a white-backed editor appears exactly over it, with the caret
  visible in it, and the note's text is in it, the caret at its end and nothing selected (gap CT-b, adopted: C25-2; ⌘A
  selects it all). Type two lines, press ⌘↩: the note shows the old text and both lines after it. **Automated, no manual step:** the editor lies over
  the note with focus in it the moment it appears, Return breaks the line and commits nothing, ⌘↩ commits as one undo
  step, Esc cancels, clicking away commits (`CanvasNoteTypingWindowTests`). Pinned: `CommentTypingTests`,
  `CommentDoubleClickTests`, `CommentEditorRenderTests`. **Observed:**
- [ ] **CT-2 Ending an edit (what is left).** **Automated, no manual step:** for a note, Esc closes the editor and the
  note keeps its old text with nothing to undo, ⌘↩ commits, Return breaks the line and the editor stays open, a click on
  empty canvas commits (one ⌘Z), and so does a press on the 3D viewport (`CanvasNoteTypingWindowTests`,
  `CanvasTypingFocusWindowTests`); for a frame's title, Return commits, Esc cancels, a click away commits
  (`CanvasTitleTypingWindowTests`). **By hand:** type and click another node: it commits (one ⌘Z). Type and click the
  inspector's accent swatch and **record what happens** (through the headless window the swatch press ends the edit and the accent
  changes: MetalUI C24, `anAccentSwatchPressEndsTheEditThenChangesTheAccent`).
  Type, then ⌘S: the saved file has the text. Pinned: `CommentTypingTests`. **Observed:**
- [ ] **CT-3 A frame's title (what is left).** **Automated, no manual step:** a double click on the title bar opens a
  focused one-line field over the bar with the title in it; Return commits (one ⌘Z undoes it); Esc cancels; clearing it
  and pressing Return shows "A frame needs a title." and keeps the old title; dragging the title bar moves the frame and
  the nodes inside it as one undo step (`CanvasTitleTypingWindowTests`). **By hand:** paste text containing a line break:
  it becomes a space. A double click on the frame's edge band or its inside starts no edit. Pinned: `CommentTypingTests`,
  `CommentDoubleClickTests`. **Observed:**
- [ ] **CT-4 The graph's keys stand aside (what is left).** **Automated, no manual step** (`CanvasTypingKeysWindowTests`):
  with an editor focused, Delete deletes characters and no node; arrows move the caret and no node; Space and F type; ⌘A
  selects the text; ⌘⇧N adds no note, ⌘G, ⌘D and ⌘⇧C do nothing to the canvas; Tab does not open the add-node palette;
  afterwards, with the pointer over the canvas and nothing focused, Delete acts again, and with the pointer over the
  viewport it does not (User decision 1). (Starting an edit makes the comment the whole selection, so "nodes selected
  while an editor is focused" cannot arise.) **By hand:** ⌘C, ⌘X and ⌘V use the text, not the canvas's clipboard; over
  the canvas also the arrows, ⌘A, F and Space act again and Tab opens the palette; over the inspector's empty space they
  do not (**record it**). Pinned: `GraphPanelInputTests`, `SelectionKeyTests`, `NudgeTests`. **Observed:**
- [x] **CT-5 Both docks.** **Automated, no manual step:** docked bottom and docked left (which draws both transposed)
  the editor lies exactly over the note and over the title bar, and ⌘↩, Return and Esc behave the same
  (`CanvasNoteTypingWindowTests`, `CanvasTitleTypingWindowTests`, each run for both docks). Pinned:
  `CommentEditorRenderTests`, `CommentTypingTests`.
- [ ] **CT-6 Zoom (the look).** At 25 %, 100 % and 300 % (⌘-scroll, or the header buttons) repeat CT-1 and CT-3: typing
  works, and a click inside the editor places the caret under the pointer (the editor is drawn under a scale effect).
  **Record** whether the title field is usable at 25 % and whether the text is soft at 300 % (MetalUI divergence 106: text
  under a scale effect is resampled). **Automated:** at 0.5× and 2× the editor is scaled as the note is and lies over it
  (`theEditorFollowsTheCanvasZoom`). Pinned: `CommentEditorRenderTests`. **Observed:**
- [ ] **CT-7 Themes.** In each of the three built-in themes the editor's background, text and focus ring are readable
  over the note's tint and the title bar's tint, and Esc or ⌘↩ returns to the themed note. **Observed:**
- [ ] **CT-8 Undo (what is left).** **Automated, no manual step:** edit a note, ⌘Z gives the old text and ⇧⌘Z the new,
  one step each, over the canvas and over the viewport (`EditMenuRoutingWindowTests`, `CanvasTypingUndoWindowTests`); while an
  editor is open and focused, ⌘Z undoes the typing in the field and leaves the document alone (the measured answer,
  pinned: MetalUI's field keeps ⌘Z before the app's command, KF-C; decision D2). **By hand:** the same keys on a physical
  keyboard. **Observed:**
- [x] **CT-9 Inspector and canvas together.** **Automated, no manual step** (`CanvasTypingFocusWindowTests`): with a note
  selected the inspector shows its text; double click the note and type, and the inspector shows the old text until the
  edit commits; clicking into the inspector's box commits the canvas edit first and loses nothing; in the box, ⌘↩ commits
  and Return breaks the line (gap CM-a). Pinned: `CommentTypingTests`, `CommentKeysTests`.
- [ ] **CT-10 Focus (what is left).** **Automated, no manual step** (`CanvasTypingFocusWindowTests`): double click a note,
  double click another note, then a frame's title bar, without clicking elsewhere between: each edit commits and the next
  has the focus in its field (and Tab opens no palette, `tabOpensNoPalette`). **By hand:** the caret is visible
  in each new field, and Tab in an editor moves focus to the next control. Pinned: `CommentDoubleClickTests`.
  **Observed:**
- [ ] **CT-11 Inert chrome (gap CT-a, adopted from MetalUI C24).** While a note is being edited, press the graph panel's
  header gap, the glass padding and an empty area of the inspector (one at a time, starting a new edit each time). **Expected:**
  each press ends the edit at once, the text is in the note (one ⌘Z undoes the whole edit) and no caret is left blinking.
  **Automated:** the same three spots, for a note and for a frame's title, and a typed inspector value
  (`CanvasResignOnPressWindowTests`, `InspectorFieldResignWindowTests`); **by hand:** the real pointer on the real chrome, and the
  look of the field as it loses the focus. **Observed:**
- [ ] **CT-12 Groups and saving.** Enter a group, double click a note there and type, then leave the group with ⌘↑: the
  text is in the definition's note. Save, quit, reopen: the text persists, the edit marked the document edited, and ⌘Z
  has nothing to undo. Pinned: `CommentTypingTests`. **Observed:**

## Group GR — groups: the editor (C2)

**Status: PENDING.** Plan `2026-10-09-groups-editor.md`, spec `2026-10-09-selection-groups-comments-design.md` §6 and
its Errata (C2). The tests pin the model and the frames; these check the gestures through a real window. Run
`swift run MetalCreatorApp` on a saved bracket, docked at the bottom, then GR-2 and GR-4 docked left too. Group the
plate and its extrude (select both, ⌘G) first.

- [ ] **GR-1 Look.** The group node has a header in its accent (purple) titled with the definition's name, and two
  rings around it, a thick one and a thin one inside. Change the accent in the inspector: header and rings follow.
  Switch the theme (View ▸ Theme): they follow. Select it: the outer ring thickens. Pinned: `GroupLookTests`.
  **Observed:**
- [ ] **GR-2 Entering and leaving.** Double-click the group node (two quick clicks): the panel shows its inside,
  framed, nothing selected, the header reads "Graph › Group" and Group Input and Group Output flank the nodes. Click
  "Graph" in the header: back out. Select the group node and press ⌘↓: in again, with the pan and zoom you left; ⌘↑:
  out. Pan and zoom inside, go out and in: they are as you left them; the top level's are too. Select the group node
  and press "Edit Group" in its inspector: in. Group something inside and go in twice: "Graph › Group › Group 2", and a
  click on "Group" goes up one level. ⌘↓ with a plain node selected does nothing. Pinned: `EditorLevelTests`,
  `EditorGroupEntryTests`. Order (plan decision 14): a double-click selects the group node, then opens it, so the
  selection clears on entry; on a Sketch node the node is selected first and the sketch opens second. **Observed:**
- [ ] **GR-3 Editing inside.** Inside, move a node, wire two nodes, add one from the library and one with Space, delete
  one: each is one ⌘Z. Add an Output node: "An Output node can't go in a group." Select everything and press Delete:
  Group Input and Group Output stay. ⌘C and ⌘V inside: the nodes copy, the boundary nodes don't. The part in the
  viewport follows every edit. ⌘Z until the group itself is undone while inside: the panel falls back to the top
  level. Pinned: `EditorLevelTests`, `EditorGroupClipboardTests`, `EditorLevelReviewTests`. **Observed:**
- [ ] **GR-4 The + sockets.** Inside, drag from a node's output onto Group Output's "+": a new output appears on Group
  Output named after the socket, wired, and the group node outside has it too; one ⌘Z removes both. Drag from Group
  Input's "+" onto an unwired input: a new input, wired, with the target's default, unit, range, access and optional
  (Errata (C2)); one ⌘Z removes it. Drag the wire from the node's socket to the "+" instead of the other way: the same.
  Drag an output onto Group Input's "+": the hint appears and nothing changes. Pinned: `ExposeSocketTests`.
  **Observed:**
- [ ] **GR-5 The inspector.** Select the group node: name, accent, "Used 1 time", Edit Group, Make Unique, Ungroup, and
  its inputs. Rename it (Return, or click away): its nodes and the library follow. Duplicate it (⌘D): "Used 2 times".
  Make Unique on the copy: it is named "<name> 2" and the original is "Used 1 time". Ungroup: its nodes come back
  selected. Inside, select Group Output: its sockets are listed; rename one (the wire outside follows), move one up
  and down, remove an unwired one. Remove a wired one: the message names the group node and nothing changes. Pinned:
  `EditorGroupInspectorTests`. **Observed:**
- [ ] **GR-6 The library.** The library ends with a "Groups" section listing each definition. Click one: another
  instance appears in view. Drag one onto the canvas: it lands where dropped. Search for part of a name: the list
  filters. Inside a group, click that group's own row: "A group can't contain itself." Delete both group nodes of a
  definition: its row offers Delete, which removes it (⌘Z brings it back). Pinned: `LibraryGroupsTests`.
  **Observed:**
- [ ] **GR-7 The viewport inside.** With Final preview, enter the group: the whole part stays. Switch to Selected node
  and click an inner node: its solid shows alone; click a node nothing reads (add one and wire only its input): it
  shows too. Select a Fillet or Extrude inside: its handle appears, and dragging it edits the definition as one ⌘Z;
  with two instances, both parts change. Pick edges in view on a rule inside: Done writes the rule, the Fillet works,
  and the second instance's Fillet works too. Showing another level during a pick cancels it. "Edit sketch" on a
  Sketch node inside says it can't yet. Open a sketch on the top level, then press ⌘↓ on a group node, or click a
  breadcrumb: nothing happens. Pinned: `GroupViewportTests`. **Observed:**
- [ ] **GR-8 Clipboard.** Select the group node, ⌘C, Ungroup (the definition goes), ⌘V: the group node returns with its
  definition. Copy it, enter the group, edit something inside, go out and ⌘V: a second definition "<name> (imported)"
  appears, as it was copied; the node already there still uses the edited one. ⌘V again: another node using the same
  "(imported)" definition, no third one. Rename the definition and paste a copy made before: no new definition.
  Pinned: `EditorGroupClipboardTests`, `GroupMergeTests`.
  **Observed:**
- [ ] **GR-9 Inner states.** Inside, set an Extrude's distance to -1: its header shows the error badge, and out on the
  top level the group node fails with "<name> › Extrude: …". Fix it: both clear. A node inside that nothing reads and
  that fails shows its badge and leaves the group node alone. Pinned: `InspectedLevelTests`, `EditorLevelTests`.
  **Observed:**
- [ ] **GR-10 Refusal caption.** Make any edit that is refused (for example drag a wire from a number into an Extrude's
  profile). The red message appears under the graph panel and the canvas ends above it: the bottom nodes are not covered
  by it. Wait for it to go (about 2 seconds) and the canvas grows back. With the message showing, drag a node type from
  the library and drop it on the message: nothing is added; drop it just above the message, on the canvas: the node is
  added (and the message goes, because an edit went through). Make a refusal with a long message (a sketch with a long
  error) and note whether it wraps over the bottom canvas row. Pinned: `PanelPlacementTests`, `LibraryDragTests`,
  `RefusalShakeTests` (the 16 pt line height is a constant; this check is the only measurement of a real caption line).
  **Observed:**
- [ ] **GR-11 Breadcrumb tooltips.** Inside a group two levels deep, hover each crumb in the header and wait for its
  tooltip. Only the crumb for the level just outside the one shown reads "Back to <name> (⌘↑)"; every other crumb reads
  "Back to <name>" with no shortcut (the top "Graph" crumb included when it is two levels out). At the top level no
  tooltip names ⌘↑. Press ⌘↑ and confirm it goes out one level, as the tooltip said. Pinned: `BreadcrumbRenderTests`.
  **Observed:**

## Group S5c — the sketch editor's links to the model and the viewport (S5c)

**Status: NOT RUN.** Run `swift run MetalCreatorApp`. Add a Rectangle wired into an Extrude (20 mm) into an Output, so
there is a box, then a Sketch (select it, "Edit sketch").

- [ ] **S5c-1 Project an edge.** In a sketch on the XY plane, press P ("Project ✓") and click one of the box's top
  edges: a purple line appears on the plane (nothing highlights the edge under the pointer while you aim: only faces
  highlight, a known gap, see Errata (S5c); a click takes the edge whose pixels it lands on). In the graph, the Sketch
  node now has a wire into `references` from the box's Extrude. The tool stays on Project after the click (click a
  second edge without pressing P again). One ⌘Z removes the line, the wire and the stored pick together. The purple line
  is real geometry: draw a closed shape that uses it and the fill appears. Draw a line ending on the purple line: "Point
  on" appears and the point stays on it when you drag. Change the Rectangle's width in the graph and the purple line
  follows. Pinned: `ProjectToolTests`, `SketchProjectTests`. **Observed:**
- [ ] **S5c-2 Project a face, and what can't be projected.** Press P and click the box's top face: all four of its edges
  project. Click a vertical edge: the inspector says "That edge can't be projected: it is perpendicular to the sketch
  plane, so it projects to a point." and nothing changes. Click a side face: only what projects appears, and the inspector
  says what was left out. Click the same edge twice: "That edge is already projected." Pinned: `SketchProjectTests`.
  **Observed:**
- [ ] **S5c-3 One part per sketch.** Add a second box, project an edge of the first in the sketch, then an edge of the second:
  "This sketch already projects from another part. Project from one part per sketch." Wire the Sketch's profiles into
  the first box's Extrude and try to project one of that box's edges: "That part is made from this sketch, so its edges
  can't be projected into it." Nothing is stored either time. Pinned: `SketchProjectTests`. **Observed:**
- [ ] **S5c-4 New sketch on face.** Finish the sketch. Right-click the box's top face: the menu reads Look At, Select Edges
  of Face, New Sketch on Face, Show Producing Node. Choose New Sketch on Face: a Plane from Face and a Sketch appear in the
  graph beside the box's Extrude, wired; the sketch is open, the view looks straight at the top face, and drawing works.
  One ⌘Z removes both nodes and leaves sketch mode. A side face of the box offers the same item; a cylinder's curved face
  does not. While a sketch is open, the right-click menu is empty. Nothing previews yet: the new Sketch feeds nothing, so
  wire its `profiles` into an Extrude to see a solid (the nodes are placed 240 and 480 points to the right of the producer
  and a little below, and may overlap nodes already there). Finish the new sketch without wiring it on, then press
  "Edit sketch" on it: it opens again. Pinned: `NewSketchOnFaceTests`. **Observed:**
- [ ] **S5c-5 Dimension labels.** Draw a rectangle and dimension it (D, then each side): each dimension shows a small glass
  label with its value ("60 mm") standing off its line. A circle's diameter and an arc's radius label sit on the curve's
  upper right and middle; an angle between two lines sits at their corner. Expose a dimension ("Expose as input"): its label
  reads "width = 60 mm". Make one a reference: "(40 mm)" in grey. Add a conflicting dimension: the label is red. The
  labels follow pans and zooms, and typing a new value in the inspector changes the label. Clicking a label picks what is
  under it. Pinned: `DimensionLabelTests`, `OverlayLabelTests`. **Observed:**
- [ ] **S5c-6 Labels and the camera** (gap S5-c). Open a sketch with dimensions: the labels appear after the camera has
  turned onto the plane, not during the turn. Pan and zoom: they stay on their dimensions with no lag you can see, and
  stay legible in the other themes. Note whether panning a sketch with many labels (20 or more) stays smooth: MetalUI keeps scene
  text as views over the surface (C23, ruling GT-F) and builds `drawText` only if a 100-label overlay still misses its frame budget
  after C14, so **record the frame feel and the label count** here, it is that decision's input. The labels are still hidden while the
  camera animates (M4-b). Their sizes are group C23's. **Observed:**
- [ ] **S5c-7 Region fill.** Draw a closed shape: a faint green fill appears inside it, under the lines and points. A shape
  with a hole (a circle inside a rectangle) is filled around the hole; a small circle inside the hole is filled again.
  Open the shape (delete a line): the fill goes. Construction geometry is never filled. Drag a corner: the fill follows live.
  The fill never blocks a click: clicking inside it selects what is under the pointer, or clears the selection. Pinned:
  `RegionFillTests`, `RegionTriangulatorTests`, `OffscreenRenderTests.anOverlayFillTintsThePixelsItCoversAndNoOthers`.
  **Observed:**
- [ ] **S5c-8 Review follow-ups.** With Circle, click a centre, then move the pointer over an existing line while sizing the
  circle: the rubber band doesn't jump onto the line and no chip appears. Click a centre on a line: "Point on" appears and
  the centre stays on the line. Pinned: `SnapAndTangentCoverageTests`. **Observed:**

## Group NU — named undo steps

**Status: PENDING.** Plan `2026-10-10-named-undo.md`, spec `2026-10-09-selection-groups-comments-design.md` §7 and its
Errata (B: comments), parent spec §6.1. The tests pin the names on the model (`UndoTitleTests` pins the titles and that the
top bar draws them); these check what a person reads in the real menu bar and window. Run `swift run MetalCreatorApp` on a
saved bracket.

- [ ] **NU-1 Edit menu.** Open the Edit menu with nothing edited: the items read "Undo" and "Redo", both greyed. Press
  Cmd+Shift+N (Add Note) and open Edit again: "Undo Add Note" is enabled and "Redo" is greyed. Press Cmd+Z and open Edit:
  "Undo" greyed, "Redo Add Note" enabled. Pinned: `theTitlesNameTheStepsAndFollowUndoAndRedo`. **Observed:**
- [ ] **NU-2 Top bar.** The top bar's Undo and Redo icons carry the step's name as their tooltip and accessibility label
  and it reads the same as the menu at every step of NU-1 ("Undo Add Note", then "Redo Add Note"), and the row stays on
  one line at the default window width, with the name not clipped. Make the window narrower: **record what the bar does
  when the label of "Undo Resize" and "Redo Delete" no longer fits** (the icons are fixed 24-point boxes, so it should
  be the name that gives way). Pinned: `ToolbarIconsWindowTests.undoAndRedoFollowTheirStepTitles`. **Observed:**
- [ ] **NU-3 Each kind of edit.** After each edit below, the Edit menu reads as given. Add a node from the palette: "Undo Add
  <the node's type>". Drag a node: "Undo Move". Press an arrow key a few times: "Undo Move" (one step). Wire two sockets:
  "Undo Connect"; drag the wire off its input: "Undo Disconnect". Change an inspector slider by dragging it: "Undo Change
  <the input's label>" (one step for the whole drag). Select nodes and press Delete: "Undo Delete"; Cmd+X: "Undo Cut";
  Cmd+V: "Undo Paste"; Cmd+D: "Undo Duplicate". Pinned: `EditorUndoNameTests`. **Observed:**
- [ ] **NU-4 Comments.** Add Note: "Undo Add Note". Type in its inspector and click away: "Undo Edit Note". Frame Selection:
  "Undo Add Frame". Retitle the frame: "Undo Edit Frame". Drag a note: "Undo Move". Drag its handle: "Undo Resize".
  Delete it: "Undo Delete". Pinned: `editingNotesAndFrames`, `movingResizingAndDeletingComments`. **Observed:**
- [ ] **NU-5 Groups.** Cmd+G on two nodes: "Undo Group". Rename the group in the inspector: "Undo Rename Group" (the name you
  typed is not in the menu). Inside, drop a wire on Group Output's +: "Undo Add Output Socket". Make Unique: "Undo Make
  Unique". Cmd+Shift+G: "Undo Ungroup". Pinned: `groupUngroupAndMakeUnique`, `groupDefinitionEditsEachHaveTheirOwnName`,
  `groupSocketsAreExposedMovedAndRemoved`. **Observed:**
- [ ] **NU-6 Viewport.** Drag a handle in the viewport: "Undo Drag Handle" (one step). Pick edges in view and press Done:
  "Undo Pick Edges". Right-click a face, Select Edges of Face: "Undo Select Edges of Face"; New Sketch on Face: "Undo New
  Sketch on Face". Pinned: `AppUndoNameTests`. **Observed:**
- [ ] **NU-6b Sketch editor.** In a sketch, draw a line, a circle and an arc, add a constraint, type a dimension value,
  rename a dimension to something long ("Plate width"), Expose it, trim, fillet with a radius you typed, mirror and pattern:
  the menu reads "Undo Add Line", "Add Circle", "Add Arc", "Add Constraint", "Change Dimension", "Rename Dimension"
  (never the name you typed), "Expose Dimension", "Trim", "Fillet" (no radius), "Mirror" and "Linear Pattern"/"Circular
  Pattern" (no count). Drag a point: "Undo Move Point". Pinned: `SketchStepNameTests`, `aRenamedDimensionNeverReachesTheMenu`.
  **Record whether any name reads badly or is too coarse (for example "Delete" for an entity and for a constraint).** **Observed:**
- [ ] **NU-7 Typed value.** Type a new number into an inspector field without pressing Return and open the Edit menu: it
  names the step before the typed value (the value commits when Cmd+Z runs). **Record what it reads and whether that
  surprises you.** Pinned: `anInputEditIsTitledByTheInputsLabel`. **Observed:**
- [ ] **NU-8 Files.** Save, close and reopen: the Edit menu reads plain "Undo" and "Redo" (names are not saved). New does the
  same. Pinned: `aNewDocumentStartsWithPlainTitles`. **Observed:**

## Group FA — final-review follow-ups (app, viewport, docs)

**Status: NOT RUN.** Plan `2026-10-10-followups-app.md`. Run `swift run MetalCreatorApp`. The tests pin the models and the
renderer's buffers; these check what a real window shows.

- [ ] **FA-1 A moved plane.** On a box (Rectangle, Extrude, Output), right-click its top face and choose New Sketch on
  Face; the sketch opens on the face's plane. While it is open, change the Extrude's distance in the graph: the plane
  moves with the face, the camera looks at it again (animated) and the sketch stays open, drawn on it. Then delete the
  wire into the Sketch node's `plane`: one alert, "The plane lost its result", saying that nothing is wired into
  "plane" now, and the sketch stays open on the last plane; further edits raise no second alert. Pinned:
  `SketchPlaneFollowTests`. **Observed:**
- [ ] **FA-2 Handle labels after Open.** Save a document with the camera moved, quit, reopen it, and select an Extrude
  at once, before touching the viewport: its "10 mm" label stands beside the knob. Resize the window while it is
  selected: the label follows the knob. Pinned: `handleLabelsAreRebuiltWhenTheDrawRecordsTheFirstSize`. **Observed:**
- [ ] **FA-3 Scroll or pinch during a camera move.** Zoom with the wheel or a pinch and press F (or click a view cube
  face) in the middle of it: the next scroll or pinch step continues from what is on screen, with no jump when the
  animation would have finished. Pinned: `aScrollEventStopsAnAnimationStartedMidScroll`,
  `aPinchEventStopsAnAnimationStartedMidPinch`. **Observed:**
- [ ] **FA-4 A sketch orbit stays smooth.** In a sketch, orbit is locked to the plane, so pan and zoom the sketch with a
  dashed construction line and the grid on: the grid, the dashes and the points draw exactly as before, and a pan or zoom
  is no slower. Leave the sketch: the faint region fill goes. Pinned: `RendererCacheTests`. **Observed:**
- [ ] **FA-5 A colour drag.** Duplicate a theme, open Edit Themes… and drag a colour picker's selection around
  continuously: the window recolours smoothly with no stutter. Stop dragging, wait a second, quit and reopen: the last
  colour is kept. Drag again and quit at once (⌘Q): the colour is still kept. Pinned: `ThemeColorDragTests`,
  `ThemeColorPreviewTests`. **Observed:**
- [ ] **FA-6 A file arrives while an alert is up.** With the Save / Don't Save question up (edit, then ⌘W), or after a
  failed Open, double-click a `.mcgraph` in Finder: the alert on screen stays as it is and nothing opens behind it. Press
  OK, double-click again: it opens. Pinned: `AppModelOpenURLTests`. **Observed:**
- [ ] **FA-7 The command line.** In the packaged app (`scripts/package-app.sh`), running
  `MetalCreator.app/Contents/MacOS/MetalCreator --help` prints the usage and exits 0; `--info-plist ٢٦` is a usage error
  (exit 64). Pinned: `LaunchCommandTests`. **Observed:**

## Group PA — patterns: Place, the shortcut nodes and the Patterns library (7a-2)

**Status: IN PROGRESS** (2026-11-08: 8 of 10 pass; PA-1 and PA-9 pass on re-check). Plan `2026-10-10-7a-place.md`. Run `swift run MetalCreatorApp`. The tests pin the nodes, the kernel and the
naming; these check what a real window shows. Build a plate (Rectangle on a plane at z = −6, Extrude 6) and a Grid Points
(4 × 3, 15 mm) wired into Points to Placements for the checks below.

- [x] **PA-1 The library.** Open the node library: a "Patterns" section sits between Feature and Output, holding Place,
  Points to Placements, Hole Pattern, Boss / Pin Pattern, Slot Pattern and Pattern Feature, with the Feature colour on
  their headers. Typing "hole" in the add-node palette finds Hole Pattern. **Observed (2026-11-07):** macOS, packaged app from main `d821472`: **Fails as written:** the Patterns section is alphabetical in this build (Boss / Pin Pattern, Circular Pattern, Cull by Region, …): `PaletteSearch.entries` sorted every category by name. PR #50 groups it by operation (Layouts, Placing, Shortcuts, Variation) with an A–Z switch; re-check against that. The palette's "hole" finds Hole Pattern (and Drain Holes); the headers are the Feature orange. **Re-checked (2026-11-08):** macOS, packaged app from main `63e14402`: **Passes against the grouped library:** Patterns follows Feature (Lists & Trees, Fields, Implicit and Mesh now come before Output) and holds Place and Points to Placements under Placing, Boss / Pin Pattern, Hole Pattern, Pattern Feature and Slot Pattern under Shortcuts, in the Feature orange. "hole" finds Hole Pattern and Drain Holes.
- [x] **PA-2 Holes.** (Spec §5 wants each shortcut documented as Place + Boolean underneath in its inspector help; until User decision 9 (b) is chosen this check is where it is stated: Hole Pattern gives the same part as a Place and a Boolean wired by hand.) Wire the plate and the placements into a Hole Pattern and an Output: twelve Ø5 holes cut from the top
  face down. In the inspector switch Mouth to Counterbore, then Countersink: the holes gain the step, then the cone; Through
  all cuts right through whatever the depth. Wire a Series (start 3, step 1, count 3) into `diameter`: the first three holes are 3, 4 and 5 mm and the rest repeat 5 mm. **Observed (2026-11-07):** macOS, packaged app from main `d821472`: Twelve Ø5 holes (depth 4) cut from the top; Counterbore gives the step, Countersink the cone, Through all cuts through (seen from below). A Series (3, 1, 3) into `diameter`: holes 0, 1 and 2 are 3, 4 and 5 mm, the rest 5 mm.
- [x] **PA-3 Bosses and slots.** The same plate with a Boss / Pin Pattern (draft 5°, tip fillet 1): twelve pins standing up from
  the face, leaning in, with rounded tips. Slot Pattern: twelve slots with rounded ends running along X; turn the placements
  with Points to Placements' direction (1, 0, 0) and the tools turn with them (on a side face, cutting or growing along X).
  **Observed (2026-11-07):** macOS, packaged app from main `d821472`: Boss / Pin (Ø5, 8 high, draft 5°, tip fillet 1): twelve tapered pins with rounded tips. Slot (10 × 4, depth 3): twelve round-ended slots along X; with direction (1, 0, 0) the slots turn and cut along X.
- [x] **PA-4 Misses.** Raise Grid Points' spacing until holes fall off the plate: the Hole Pattern shows a warning badge
  reading "N of 12 holes miss the part." and the rest of the holes stay cut; the same for bosses ("bosses") and slots.
  **Observed (2026-11-07):** macOS, packaged app from main `d821472`: Spacing x 25: "6 of 12 holes miss the part." and the rest stay cut; bosses: "6 of 12 bosses miss the part. The result is 7 separate pieces. They stay together as one solid, because parts with several bodies aren't supported yet." (the missed pins stand off the plate); slots: "6 of 12 slots miss the part."
- [x] **PA-5 A pick follows its instance.** Pick the rim of one hole (the Fillet's "Pick edges in view…") and fillet it. Change
  the spacing, the diameter, the depth and the row count: the fillet stays on the same hole. Add a column: the fillet stays on the
  same *position in the list* ({4}), which is now another hole, with no warning (User decision 7). Lower
  the count so that hole is gone: Edges by Tag shows "Instance {n} no longer exists, so the edge picked on it isn't selected."
  and nothing else is filleted. **Observed (2026-11-07):** macOS, packaged app from main `d821472`: The fillet on hole {4} stays through spacing 13, diameter 6, depth 3 and 2 rows; with 5 columns it moves to the new {4} with no warning; with 2 columns: "Instance {4} no longer exists, so the edge picked on it isn't selected."
- [x] **PA-6 Too many.** Set Grid Points to 50 × 50 into a Hole Pattern: the Points to Placements node reads "Patterns are
  limited to 2,000 instances." and nothing hangs. **Observed (2026-11-07):** macOS, packaged app from main `d821472`: 50 × 50: Points to Placements reads "Patterns are limited to 2,000 instances." and nothing hangs.
- [x] **PA-7 The old bracket.** Open a bracket saved before this track (Grid Points → Transform → Boolean holes): it opens and
  evaluates exactly as before, no warnings. **Observed (2026-11-07):** macOS, packaged app from main `d821472`: `docs/examples/bracket-7.2.mcgraph` (format 10, Grid Points → Boolean holes) opens and evaluates with no warnings.
- [ ] **PA-8 A pick inside a group.** Select the plate, the grid, Points to Placements and a Hole Pattern and Group them; enter the group, add an Edges
  by Tag and a Fillet inside it, and pick a hole's rim in the viewport (the pick is written relative to the level). Change the
  grid's count so that hole is gone: the warning names the instance, then raise it again and the fillet returns on the same
  position. Leave the group: the result is unchanged. **Observed:**
- [x] **PA-9 The Hole Pattern node on the canvas.** The node has about ten sockets: it reads clearly at normal zoom, its labels
  ("Counterbore diameter", "Countersink angle") are not clipped, the Patterns header (the Feature colour, User decision 2) reads as
  a Feature-family node, and the inspector's sections are in a sensible order. **Observed (2026-11-07):** macOS, packaged app from main `d821472`: **Fails:** zoomed in, the rows read "Counterbore diame…" and "Countersink diam…", and Style shows `0`, not "Plain"; "Boss / Pin Pattern" wraps and its first line is cut. The header is the Feature orange and the inspector's order (Hole, Mouth, Counterbore, Countersink) reads well. PR #51 widens nodes to 208 points, names choice rows and keeps titles on one line; re-check against that. **Re-checked (2026-11-08):** macOS, packaged app from main `63e14402`: **Passes (PR #51):** at 224 points the rows read "Counterbore diameter", "Counterbore depth", "Countersink diameter" and "Countersink angle" in full, Style reads "Plain", and "Boss / Pin Pattern" fits on one line.
- [ ] **PA-10 A projected rim.** In a Sketch wired to the Hole Pattern's result, Project (P) the rim of one hole: the circle
  appears and a dimension on it holds. Lower the grid's count so that hole is gone: the sketch warns "Projected edge 1 was
  picked on instance {n}, which no longer exists. Its constraints are ignored." and projects no other hole's rim. **Observed:**


## Group TR — data trees (7a-1)

**Status: IN PROGRESS** (2026-11-08: 8 of 9 pass; TR-2 and TR-3 pass on re-check). Plan `2026-10-10-7a-trees.md`, spec `2026-10-10-patterns-trees-design.md` §2 and §4's tree nodes. Run
`swift run MetalCreatorApp`. The tests pin the models, the messages and that the views draw; these check what a real window
shows. Build the graph first: Series (count 24) into Partition (size 8) into Number-in nodes such as Rectangle `width`.

- [x] **TR-1 Library.** Open the node library: a "Lists & Trees" section sits between Feature and Output, in the Value
  colour, listing Branch by Path, Flatten, Graft, List Item, Partition, Path Mapper and Tree Statistics. Search "path": both
  Path nodes show. Pinned: `theLibraryTitlesTheCategory`, `theBuiltInsAreTheSliceTheSketcherAndTheTreeNodesInSevenCategories`.
  **Observed (2026-11-07):** macOS, packaged app from main `d821472`: Lists & Trees now follows Patterns (Output is last), in the Value colour: Branch by Path, Flatten, Graft, List Item, Merge (added since), Partition, Path Mapper, Tree Statistics. "path" finds Path Mapper and Branch by Path.
- [x] **TR-2 Socket tooltips.** With the graph above evaluated, rest the pointer on Partition's output dot for a second: the
  tooltip reads "Tree 3 × 8". The dot of the wired input on the node after it says the same. A dot carrying one item or a plain
  list shows nothing at all when you rest on it: no bubble, not even an empty padded one (MetalUI shows a bubble for any help
  text, so such a dot declares none). **Record whether the tooltip appears over a dot this small.** Look at the colour too: the
  dots of the tree nodes (`any` sockets) and the wires leaving them are drawn in the Value colour; **record whether a wire from
  a tree node is hard to tell from a number wire** (if it is, that is a product question, not a bug). Pinned:
  `theSocketsOfATreeShowItsShape`, `onlyADotThatCarriesATreeDeclaresATooltip`. **Observed (2026-11-07):** macOS, packaged app from main `d821472`: **Fails: no socket tooltip appears on the canvas** (see VA-3; MetalUI gap CV-a, model-driven `.help` being built in MetalUI). The colour part was not judged. **Re-checked (2026-11-08):** macOS, packaged app from main `63e14402`: **Passes (PR #53, MetalUI #237's model-driven `.help` on `CanvasSurface`):** resting on Partition's output dot shows "Tree 3 × 8" after about a second, and Path Mapper's wired input dot says the same; Series' plain-list output dot shows nothing. The tooltip appears reliably over the dot at this zoom. A tree wire is drawn in the same Value blue-grey as the number wire into Partition, so the two can't be told apart by colour (a product question, not a bug).
- [x] **TR-3 The Data section.** Select Partition: the inspector ends with a "Data" section, "Tree out  3 × 8" and a "Show
  paths" button. Press it: three rows, `{0}`, `{1}`, `{2}`, each "8 items"; it reads "Hide paths" now, and the list stays open
  while you select another node and come back. Undo is not enabled by it. Change the size to 5: "5 branches: 5, 5, 5, 5, 4" and
  the list follows. Select Series: no Data section. Make 60 branches (Series count 120, Partition size 2): the list stops after 50
  rows and ends with "and 10 more". Pinned: `thePathListOpensAndClosesAndIsNotAnEdit`, `aLongPathListIsCutShort`. **Observed (2026-11-07):** macOS, packaged app from main `d821472`: "Tree out 3 × 8"; Show paths lists `{0}` to `{2}`, 8 items each, and reads Hide paths; the list stays open across a selection change; Undo stays disabled; size 5 reads "5 branches: 5, 5, 5, 5, 4"; Series shows no Data section. **Fails at 60 branches:** the list runs past the window's bottom and the inspector doesn't scroll, so "and 10 more" can't be seen; the graph panel extends past the window, the Series and Partition nodes draw as blank boxes and dark smudges appear (Hide paths restores it). PR #51 makes the inspector scroll; re-check against that. **Re-checked (2026-11-08):** macOS, packaged app from main `63e14402`: **Passes (PR #51):** at 60 branches the path list shows 50 rows and "and 10 more"; in a window too short for it the inspector scrolls to the end. The graph panel draws normally (no blank nodes or smudges).
- [x] **TR-4 Path Mapper.** Add a Path Mapper after Partition: its Rule row shows `{A} → {A}` in a text field. Type
  `{A} → {(i)}` and press Return: the table is transposed (the tooltip says "Tree 8 × 3"); the Edit menu says "Undo Change Path
  rule". Click away instead of pressing Return: the rule is kept. Type `{A;B} → {B;A}`: the table is
  transposed again, as 8 × 3 (a source with one letter more than the tree has levels of branches names items; User decision 2).
  Type `{A;B;C} → {A}`: the node's badge shows an error and its tooltip reads "The rule's source {A;B;C} names 3 levels, but
  this tree (3 × 8) has 1 level of branches. Write the source with 1 level, like {A}, or with 2, like {A;B}, to name items too." Type
  `{A} → {C}`, then `{A`, then `{A} → {A/0}`: each names its failing part. The rule's text field should fit the inspector at
  its default width: no clipped text at either end, a long rule scrolls inside the field instead of widening the panel.
  Pinned: `PathRuleTests`, `PathMapperNodeTests`, `typingARuleStoresItAsOneNamedUndoStep`. **Observed (2026-11-07):** macOS, packaged app from main `d821472`: `{A} → {(i)}` gives 8 × 3 and "Undo Change Path rule"; `{A;B} → {B;A}` committed by clicking away gives 8 × 3; `{A;B;C} → {A}` gives the sentence word for word; `{A} → {C}`: "The target uses “C”, but the source {A} only names A."; `{A`: "The source path is missing its closing }."; `{A} → {A/0}`: "“A/0” divides by zero." The field fits unclipped.
- [x] **TR-5 A rule that matches some branches.** On a 2 × 3 × 2 tree (Partition twice), `{A;A} → {A;A}` gives a ⚠ badge, "The
  rule matched 2 of 6 branches; the other 4 stay where they were." and the data is unchanged. Type `{0;B} → {B;0}`: the badge
  adds "1 of them shares a branch with the results, so their items are mixed in." Pinned:
  `aRuleMatchingSomeBranchesWarnsAndKeepsTheRest`, `aLeftBranchThatSharesAPathWithAResultSaysSo`. **Observed (2026-11-07):** macOS, packaged app from main `d821472`: On 2 × 3 × 2 (Partition 6, then 2): the first sentence word for word; `{0;B} → {B;0}`: "The rule matched 3 of 6 branches; the other 3 stay where they were. 1 of them shares a branch with the results, so their items are mixed in."
- [x] **TR-6 Broadcasting.** Wire Partition's tree into a Rectangle's `width` (Series from 1), the Rectangle into an
  Extrude and that into Output: 24 boxes appear, and the Extrude's output tooltip reads "Tree 3 × 8". Wire a plain Series of 8
  into `height`: each row pairs with it item by item. Wire a tree of another depth (Partition twice) into `height`: a ⚠ badge
  names both shapes, once. Pinned: `aFlatListAppliesToEveryBranch`, `differentDepthsWarnWithBothShapes`. **Observed (2026-11-07):** macOS, packaged app from main `d821472`: 24 boxes (stacked), the Extrude's Data "Solid out 3 × 8" (the tooltip fails, TR-2); a Series of 8 into `height` pairs each row item by item; a 6 × 1 × 2 tree into `height`: "“width” (3 × 8) and “height” (6 × 1 × 2) nest differently, so they were matched from the outermost level."
- [x] **TR-7 Boolean and branches.** Subtract an Extrude of a 3-row hole tree from a plate: three plates appear, one per row,
  each with its own row of holes. Pinned: `eachRowOfHolesCutsItsOwnCopyOfThePlate`. **Observed (2026-11-07):** macOS, packaged app from main `d821472`: A plate minus an Extrude of a 3 × 8 circle tree: three coincident plates, each row's holes drawn (the other plates fill them).
- [ ] **TR-8 Old files.** Open a bracket saved before this change (format 5): it opens with every pick holding and no warning;
  save it, and the file says `"formatVersion" : 6` (7 since 7b-2: group FI-img). An older build refuses the new file. Pinned: `TreeFileTests`. **Observed:**
- [x] **TR-9 List Item and Branch by Path.** Add a List Item after Partition (3 × 8): with the "Item path" field empty and
  index 1 it gives one item per row. Type `{1;2}` into Item path and press Return: it gives that one item and the index no
  longer matters. Type `{1}`: the node's badge says the path has 1 index but an item of this tree (3 × 8) needs 2. Type
  `{1;99}`: "No item {1;99}: {1} has 8 items." Clear the field: the index is used again. Add a Branch by Path with `{2}`: the
  third row. Pinned: `anItemPathTakesTheOneItemAtThatPath`, `anItemPathOverridesTheIndex`, `aBlankItemPathMeansUseTheIndex`,
  `aMissingBranchOrItemInAPathSaysHowManyThereAre`, `aMissingBranchSaysHowManyThereAre`. **Observed (2026-11-07):** macOS, packaged app from main `d821472`: Index 1: "Item out 3 × 1"; `{1;2}`: one item; `{1}`: "{1} has 1 index, but an item of this tree (3 × 8) needs 2. Write it like {0;0}."; `{1;99}`: "No item {1;99}: {1} has 8 items."; cleared: 3 × 1 again. Branch by Path `{2}` evaluates (a plain list, so no Data section).

## Group PL — patterns: the layouts, trees of placements and previews (7a-3)

**Status: IN PROGRESS** (2026-11-08: 4 of 12 pass; PL-1 fails on "ring" only, the rest partly run). Plan `2026-10-12-7a-layouts.md`, spec `2026-10-10-patterns-trees-design.md` §3, §6, §8 and its Errata (7a-3). Run
`swift run MetalCreatorApp`. The tests pin the nodes, the naming, the overlay's lines and the file; these check what a real window
shows. Build a plate (Rectangle 120 × 80 on a plane at z = −8, Extrude 8) and an Output for the checks below.

- [ ] **PL-1 The library.** Open the node library: the "Patterns" section opens with Linear Pattern, Grid Pattern, Circular Pattern,
  Curve Pattern and Face Pattern, then Place, Points to Placements and the shortcuts. Typing "ring" in the add-node palette finds
  Circular Pattern. **Observed (2026-11-07):** macOS, packaged app from main `d821472`: **Fails as written:** the Patterns section is alphabetical in this build (Boss / Pin Pattern, Circular Pattern, Cull by Region, …): `PaletteSearch.entries` sorted every category by name. PR #50 groups it by operation (Layouts, Placing, Shortcuts, Variation) with an A–Z switch; re-check against that. **Re-checked (2026-11-08):** macOS, packaged app from main `63e14402`: The grouped Patterns section opens with Layouts (Circular, Curve, Face, Grid and Linear Pattern), then Placing (Place, Points to Placements) and Shortcuts: passes. **Fails: "ring" finds nothing.** The palette matches node names only; no node has search keywords, so Circular Pattern can't be found by "ring". Whether to add keywords is a product question. With the graph docked left, the library strip (176 pt) had room for only about one and a half rows once #50 added its Grouped / A–Z row; PR #55 moved the switch onto the "Nodes" caption row, and the strip shows a sub-heading and three rows again (main `365eb7ce`).
- [ ] **PL-2 Triads.** Add a Grid Pattern (4 × 3, 10 mm) and select it with nothing wired to it: a small x (red), y (green) and z (cyan)
  triad appears at each of the 12 placements, each axis a little under half the distance to the next. Change the counts and the
  spacing in the inspector: the triads follow at once. Select another node, or two nodes: they go. Right-click on a triad, click on
  it, press F and drag the view: it never picks, opens a face menu or changes what F frames. **Observed (2026-11-07):** macOS, packaged app from main `d821472`: A red/green/cyan triad at each of the 12 placements with the 10, 4X and 3X handles; 8 columns at 14 mm follow at once; deselecting removes them. The pick, menu and F immunity were not tried.
- [ ] **PL-3 How they read.** Do the triads read at the default zoom, on a dark and a light theme (View ▸ Theme ▸ Alucard)? Set a Grid
  Pattern to 40 × 50 (2,000 placements): the view stays smooth. **Record whether the axes are too small or too big** (the 40% rule is
  a guess). Then select a Hole Pattern's Circular Pattern so that its triads sit on the plate's top face and look from below and from
  inside the plate: they are drawn through the solid, never faded (User decision 13). **Record whether that reads or clutters**, and
  so whether depth-aware guides are wanted. **Observed (2026-11-07):** macOS, packaged app from main `d821472`: 40 × 50 (2,000 placements) draws and the orbit drag responds; smoothness and the themes and from-below looks were not judged.
- [x] **PL-4 Rings and per-ring sizes.** Circular Pattern (radius 15, count 4, rings 2, radius step 10, count step 4) into a Hole Pattern
  on the plate (through all), with a Series (6, step −2, 2 values) into a Graft into `diameter`: the inner ring has four Ø6 holes and
  the outer eight Ø4. Pick the rim of one outer hole (Fillet ▸ Pick edges in view…) and fillet it. Set rings to 3: the fillet stays
  on the same hole. Set rings to 1: the Edges by Tag rule warns "Instance {1;3} no longer exists, so the edge picked on it isn't
  selected." (use the path of the hole you picked) and nothing else is filleted. Turn the start angle: the holes and the fillet turn
  together. **Observed (2026-11-07):** macOS, packaged app from main `d821472`: Inner four Ø6, outer eight Ø4 ("2 branches: 4, 8"); the fillet on an outer rim stays at 3 rings; 1 ring: "Instance {1;5} no longer exists, so the edge picked on it isn't selected."; start angle 30: holes and fillet turn together.
- [ ] **PL-5 Pattern on Face.** Right-click the plate's top face: the menu offers Look At, Select Edges of Face, New Sketch on Face,
  **Pattern on Face**. Choose it: a Face Pattern appears beside the Extrude, wired from it and selected, its triads fill the face and
  a dashed outline runs round it, 3 mm inside the edge. Switch Stagger on: every second row moves half a pitch. Raise the margin to
  12: the outer columns and rows go. Undo: both the node and the wire go in one step ("Undo Pattern on Face"). Right-click a side
  face of a cylinder: no Pattern on Face. **Observed (2026-11-07):** macOS, packaged app from main `d821472`: The menu lists Look At, Select Edges of Face, Dimension, New Sketch on Face, Pattern on Face, Scatter on Face, Section from Face and Show Producing Node. The Face Pattern is wired from the face's producer (the Fillet) and selected; triads fill the face inside a dashed outline 3 mm in; Stagger and margin 12 behave; one Undo removes node and wire ("Undo Pattern on Face"). **The new node landed on top of the Output node** (PR #51 places it on free canvas). The cylinder part was not run.
- [x] **PL-6 Holes in the face.** Drill the plate first (a Hole Pattern, Ø20, through) and use Pattern on Face on its top: no placement
  stands within the margin of the hole, and the dashed outline circles the hole. **Record how the outline looks at the hole** (it is
  a mitred guide; the placements are exact). **Observed (2026-11-07):** macOS, packaged app from main `d821472`: On the drilled plate the dashed guide circles every hole and no triad stands inside it; at margin 12 the circles overlap into a cluster of arcs.
- [ ] **PL-7 Vents.** Face Pattern (spacing 14 × 12, stagger, margin 6) into a Slot Pattern (8 × 3, through all): staggered vents run
  across the plate, clear of the edge and of the bolt holes. Pick the rim of one vent (Fillet ▸ Pick edges in view…) and fillet it,
  then raise the margin by a few millimetres so some vents drop: the fillet stays on the same vent, or, if that vent has gone, the
  Edges by Tag rule warns naming its path (`{row;column;0}`) and nothing else is filleted. Make a bolt hole bigger: the same.
  **Record which of the two happens to the vents beside the dropped ones** (it must be neither a different vent nor a neighbour).
  **Observed:**
- [x] **PL-8 Curve and Linear.** Edges by Direction (X) on the plate into a Curve Pattern (count 5): five triads along each of four
  edges, facing along the edge. A Rectangle into a Curve Pattern's `profile`: placements round the outline. A Linear Pattern
  (count 6, spacing 8) into a Hole Pattern: a row of holes. **Observed (2026-11-07):** macOS, packaged app from main `d821472`: Edges by Direction X → Curve Pattern (5): "4 × 5", five triads along each X edge, facing along it; a Rectangle's profile: triads round the outline; a Linear Pattern (6, 8 mm) into a Hole Pattern: a row of six holes.
- [x] **PL-9 A Boolean over a tree.** Wire a Grid Pattern into Place and Place into a Boolean's `tools` (subtract from the plate): one
  plate per row, each with its row of copies cut, as for any tree (spec §2). Flatten between Place and the Boolean: one plate with every
  copy cut. **Record whether this is the surprise it may be** (a Hole Pattern over the same grid cuts every hole at once). **Observed (2026-11-07):** macOS, packaged app from main `d821472`: Without Flatten: three coincident plates, each with its row cut. **It is a surprise:** the holes read as outlines, so it looks like one plate whose holes didn't cut. With Flatten: one plate with every hole cut.
- [ ] **PL-10 Tree display.** A Grid Pattern's output dot reads "Tree 3 × 4" on rest; the inspector's Data section lists `{0}` to `{2}`
  with 4 items each. A Linear Pattern's reads as a plain list. **Observed:**
- [ ] **PL-11 Old files and groups.** Open a bracket saved before this track: it opens with every pick holding and no warning. Group a
  Hole Pattern fed by a Grid Pattern and enter the group: Pattern on Face says it can't be made inside a group yet. **Observed:**
- [ ] **PL-12 A list on a layout.** Wire a Series into a Grid Pattern's `spacingX`: the node refuses with "Grid Pattern takes single
  values, not lists: wire one value into each input, or pick one out of the list first with List Item." and shakes. Put a List Item
  between the Series and the socket: it works. The same for Circular Pattern's `radius`. **Observed (2026-11-07):** macOS, packaged app from main `d821472`: A Series into `spacingX`: "Grid Pattern takes single values, not lists: wire one value into each input, or pick one out of the list first with List Item." The shake, the List Item fix and Circular Pattern were not run.

## Group VA — variation and culling (7a-3 part B)

**Status: IN PROGRESS** (2026-11-08: 16 of 18 pass; VA-1 and VA-3 pass on re-check, VA-16 and VA-18 are partly run). Plan `2026-10-12-7a-variation.md`, spec `2026-10-10-patterns-trees-design.md` §4 and §6. Run
`swift run MetalCreatorApp`. The tests pin the nodes, the generator and the naming; these check what a real window shows. Build a
plate (Rectangle 60 × 40 on a plane at z = −6, Extrude 6) and a Grid Points (4 × 3, 15 mm) into Points to Placements into a Hole
Pattern (Ø5, depth 6) into an Output; then put the nodes below between Points to Placements and the Hole Pattern.

- [x] **VA-1 The library.** The "Patterns" section ends with Cull Pattern, Cull Index, Cull by Region, Random Reduce, Random Values and
  Jitter after Pattern Feature (the layouts come first in the section). Typing "cull" in the add-node palette finds three (four
  once Cull by Field exists, 7b-1: it comes last, under Fields).
  Pinned: `thePatternsSectionHoldsThePatternNodes`. **Observed (2026-11-07):** macOS, packaged app from main `d821472`: **Fails as written (the library's order):** the add-node palette's "cull" finds Cull by Region, Cull Index, Cull Pattern and Cull by Field (four, Cull by Field last). The library's Patterns section is alphabetical (Boss / Pin Pattern, Circular Pattern, Cull by Region, Cull Index, Cull Pattern, Curve Pattern, Face Pattern, Grid Pattern, Hole Pattern, Jitter, Linear Pattern, Pattern Feature, …): `PaletteSearch.entries` sorts each category by name, and `thePatternsSectionHoldsThePatternNodes` groups `BuiltInNodes.all` directly, so it never sees that sort. Which order is meant is open. **Re-checked (2026-11-08):** macOS, packaged app from main `63e14402`: **Passes against the grouped library (PR #50, the user's choice):** in Grouped order (the default) the Patterns section runs Layouts, Placing, Shortcuts (ending with Pattern Feature and Slot Pattern) and then Variation: Cull by Region, Cull Index, Cull Pattern, Jitter, Random Reduce, Random Values (alphabetical within the heading, not the order written above). "cull" finds Cull by Region, Cull Index, Cull Pattern and Cull by Field (last).
- [x] **VA-2 Cull Pattern.** The Pattern row shows `1 0` in a text field: every other hole is gone. Type `1 1 0` and press Return: every
  third is gone. Type `1 2`: the badge reads "“1 2” isn't a pattern. Use 1 to keep an item and 0 to cull it, like 1 0 1." The
  Edit menu names each change ("Change Cull pattern"). A long pattern scrolls inside the field. Set Scope to Overall with the
  placements in rows (Partition by 4): the mask runs on from one row into the next. Pinned: `CullPatternNodeTests`,
  `VariationSettingTests`. **Observed (2026-11-07):** macOS, packaged app from main `d821472`: `1 0` keeps 6 of 12; `1 1 0` keeps 8 and the top bar reads "Undo Change Cull pattern"; `1 2` gives the badge's sentence word for word and ghosts the part; a 26-entry pattern scrolls inside the field (its end after Return, its start after Home). With a Partition of 4 and `1 1 0`: Per branch "3 × 3, culled"; Overall "3 branches: 3, 3, 2, culled" (the mask runs on).
- [x] **VA-3 Culled tooltips and the Data section.** With Cull Pattern selected, rest on its output dot: the tooltip reads "Tree 6, culled".
  The inspector's Data section lists `{}` with 6 items. **Record that the section shows no gaps (a culled branch's missing
  indices are not listed).** Pinned: `theShapeSaysCulled`. **Observed (2026-11-07):** macOS, packaged app from main `d821472`: The Data section reads "Tree out 6, culled" and Show paths lists `{}` with 6 items: no gaps are listed. **Fails: no socket tooltip appears** on the canvas (Cull Pattern's output dot, Hole Pattern's Placements dot, at two zooms, rested 3 to 4 s), while a library row's tooltip appears after about a second. `CanvasSurface` draws the canvas layers under `.allowsHitTesting(false)`, and MetalUI's `.help` shows no tooltip there (ruling MN-U), so no socket dot can show one (TR-2, FI-core-3 and IM-2 too). **Re-checked (2026-11-08):** macOS, packaged app from main `63e14402`: **The tooltip passes (PR #53):** resting on the Hole Pattern's Placements dot, wired from Cull Pattern, shows "Tree 8, culled", matching Cull Pattern's Data section ("Tree out 8, culled"; this document's mask is `1 1 0` over 12 points, so 8, not 6).
- [x] **VA-4 Cull Index.** Type `1, 4` into Cull Index's field: holes 1 and 4 are gone and the others have not moved. Type `{2}`: the
  same as `2`. Type `{0;3}`: the badge reads "{0;3} has 2 indices, but an item of this tree (12) needs 1. Write it like {0}." Type `{}`: the badge
  reads "“{}” names the whole tree. To cull everything, use Cull Pattern with 0." Type `{9}`: the badge reads
  "{9} names nothing in this tree." and the holes are unchanged. Pinned: `CullIndexNodeTests`. **Observed (2026-11-07):** macOS, packaged app from main `d821472`: `1, 4` takes holes 1 and 4 and the rest stay put ("Undo Change Cull indices"); `{2}` is the same as `2`; `{0;3}`, `{}` give the sentences above word for word. **`{9}` is item 9 of these 12 and culls it, as it should; the check meant a path past the end:** `{12}` gives the warning "{12} names nothing in this tree." and the holes are unchanged.
- [x] **VA-5 A pick follows its hole through a cull.** Fillet the rim of one hole (pick it in the viewport). Cull another hole with
  Cull Index: the fillet stays on the same hole, which has not moved, with no badge. Cull the filleted hole itself: Edges by Tag
  reads "Instance {n} no longer exists, so the edge picked on it isn't selected." and nothing else is filleted. Clear the cull: the
  fillet returns. Pinned: `CulledPickTests`. **Observed (2026-11-07):** macOS, packaged app from main `d821472`: Fillet 0.8 mm on hole 6's rim (picked in view). Culling 1 and 4: the fillet stays on its hole, no badge. Culling 6: Edges by Tag warns "Instance {6} no longer exists, so the edge picked on it isn't selected." with 0 edges (the Fillet then refuses "No edges are selected.", so the part shows as a ghost). Clearing the cull brings the fillet back.
- [x] **VA-6 Cull by Region.** Add a Vector (0, 0, 0) and a Cull by Region with Reference "Point", Keep "Outside or beyond" and
  distance 12: the holes nearest the middle are gone. Switch Keep: only they remain. Switch Reference to Profile with nothing wired:
  the badge reads "Connect or set “profile”." Wire a Rectangle into `profile`: holes inside it stay. Its two sections (Region and
  Keep) fit the inspector without clipping. Pinned: `CullByRegionNodeTests`. **Observed (2026-11-07):** macOS, packaged app from main `d821472`: Point at the origin, Outside or beyond, 12 mm: the two holes at (±7.5, 0) go ("10, culled"); Inside or within: only they remain; Profile with nothing wired: "Connect or set “profile”."; a 30 × 20 Rectangle wired into `profile` (Inside): the two holes inside it stay. Region and Keep fit the inspector unclipped.
- [x] **VA-7 Random Reduce.** Set Count 3, Overall, Seed 5: three holes are gone. Change the Seed: other holes go, and the badge never
  appears. Set it back to 5: the same three. Raise Count to 4: the same three and one more. Switch to Fraction 0.5, Per branch with
  the placements in rows (Partition by 4): half of each row. Pinned: `RandomReduceNodeTests`. **Observed (2026-11-07):** macOS, packaged app from main `d821472`: Count 3, Overall, Seed 5 (Partition 4) drops three holes ("2, 4, 3, culled"); Seed 6 drops three others, no badge; back to 5, the same three; Count 4, the same three and one more ("2, 3, 3"); Fraction 0.5, Per branch: "3 × 2, culled", half of each row.
- [x] **VA-8 Random Values.** Wire Random Values (min 4, max 6, Seed 5) with the Jitter's output in `shape` into the Hole Pattern's
  `diameter`: the holes differ in size, and a hole keeps its size when another is culled. Wire `integers` into a Cull Index's
  `indices`: no badge. Set min 0.2, max 0.8: `integers` has no socket result (a wire from it says it isn't produced). Pinned:
  `RandomValuesNodeTests`, `VariationPipelineTests`. **Observed (2026-11-07):** macOS, packaged app from main `d821472`: With Jitter's output in `shape`, the holes take sizes between 4 and 6, and culling hole 0 leaves every other hole its size and place. `integers` (count 3, 0 to 11) into a Cull Index's `indices`: no badge. Min 0.2, max 0.8: the Cull Index reads "“indices” is wired to “integers”, which that node doesn't have, or doesn't produce with its current settings."
- [x] **VA-9 Jitter.** Jitter (distance 1, turn 30) after the cull: the holes move a little, none out of the plate's plane, and the Seed
  re-rolls them without a badge. Selecting Jitter shows no preview triads (previews are the layout nodes' only); record that nothing
  shows. Pinned: `JitterNodeTests`. **Observed (2026-11-07):** macOS, packaged app from main `d821472`: Jitter (1 mm, 30°) after the cull moves the holes a little, each still a round opening in the plate's top face; Seed 0 → 3 re-rolls them without a badge. Selecting Jitter shows no preview triads.
- [x] **VA-10 The same file twice.** Save the graph, quit, reopen it: the holes are exactly where they were (the seed is saved, nothing
  else is random). On a second machine, if there is one, the same file gives the same part. Pinned: `SeededRandomTests`.
  **Observed (2026-11-07):** macOS, packaged app from main `d821472`: Saved, quit MetalCreator, reopened: the same six holes in the same places. No second machine was tried.
- [x] **VA-11 Undo.** Undoing a pattern or a path edit puts the previous mask back and the holes with it; the Edit menu names the step
  ("Change Cull pattern", "Change Cull indices"). Pinned: `VariationSettingTests` (the names and the undo; the menu text is human).
  **Observed (2026-11-07):** macOS, packaged app from main `d821472`: Undo walks the Cull pattern back (the long pattern, then `1 2` with its badge, then `1 1 0` and its 8 holes); the Edit menu and the top bar name the steps "Change Cull pattern" and "Change Cull indices".
- [x] **VA-12 A cull before Points to Placements.** Move the Cull Index to sit between Grid Points and Points to Placements (wire Grid
  Points into it and it into Points to Placements) and type `0`: the first point's hole is gone and the others stay where they are,
  exactly as when the cull came after Points to Placements. Fillet the rim of the fifth hole (index 4): it stays on that hole when you
  change the cull to `1`, and with the cull changed to `4` the badge reads "Instance {4} no longer exists, so the edge picked on it
  isn't selected." Pinned: `CulledPickTests` (both stages), `pointsToPlacementsKeepsACulledListsIndices`. **Observed (2026-11-07):** macOS, packaged app from main `d821472`: `0` takes the first point's hole and the others stay put; with the fillet on hole 4, `1` keeps it there and `4` gives "Instance {4} no longer exists, so the edge picked on it isn't selected."
- [x] **VA-13 Equal seeds.** Random Reduce (Count 3, Seed 0) and Random Values (Seed 0, wired into the Hole Pattern's `diameter`): the
  holes Random Reduce drops are not simply the smallest ones. Pinned: `withTheSameSeedTheItemsRandomReduceDropsAreNotTheSmallestRandomValues`.
  **Observed (2026-11-07):** macOS, packaged app from main `d821472`: Random Reduce (Count 3, Overall, Seed 0) and Random Values (3 to 7 mm, Seed 0, shaped by the placements): the three holes dropped are mid-sized; the two smallest stay.
- [x] **VA-14 A cull in rows keeps `{row;column}`.** Replace Grid Points and Points to Placements with a Grid Pattern (4 × 3, 15 mm)
  wired into the Cull Index. Fillet the rim of the hole in the second row, third column (`{1;2}`), then type `1` into the Cull
  Index: the second column goes from every row and the fillet stays on the same hole. Type `{1;2}`: the badge reads "Instance {1;2}
  no longer exists, so the edge picked on it isn't selected." and nothing else is filleted. Type `{1}`: the whole second row is gone,
  the other rows have not moved, and the same badge appears. Pinned: `CulledTreePickTests`. **Observed (2026-11-07):** macOS, packaged app from main `d821472`: With the fillet on `{1;2}`: `1` takes the second column from every row ("3 × 3, culled") and the fillet stays; `{1;2}` gives "Instance {1;2} no longer exists, so the edge picked on it isn't selected."; `{1}` reads "3 branches: 4, 0, 4, culled" and the Hole Pattern shows rows 0 and 2 unmoved (Final shows the last good part as a ghost, since the Fillet has no edge).
- [x] **VA-15 Points to Placements in rows.** Put a Partition (size 4) between Grid Points and Points to Placements: the placements come
  out as three rows of four (the Hole Pattern's holes are `{row;column}`), and a Cull Index `{1;2}` between Partition and
  Points to Placements leaves every other hole where it was. Pinned: `aTreeOfPointsIsATreeOfPlacementsAtTheSamePaths`,
  `CulledTreePickTests` (`beforePlacements`). **Observed (2026-11-07):** macOS, packaged app from main `d821472`: Points to Placements reads "3 × 4" in and out; `{1;2}` between Partition and Points to Placements takes that hole alone.
- [ ] **VA-16 Cull by Region, Edges.** Reference Edges, wire All Edges of the plate into `edges`, Within 12 mm, Keep "Outside or
  beyond": the holes nearest the plate's rim go and the middle ones stay. Wire Edges by Tag on a hole pattern's rims instead (circles):
  the same node measures to them. Wire an edge set with a spline in it: the badge says how many of the edges it can't measure.
  Pinned: `CullByRegionNodeTests`. **Observed (2026-11-07):** macOS, packaged app from main `d821472`: All Edges of the plate, Within 12 mm, Outside or beyond: only the two middle holes stay. The Edges by Tag rims and the spline edge set were not run.
- [x] **VA-17 Cull by Region, Face.** Reference Face. **Record whether anything in the library can feed `faces`** (at the time of
  writing no node outputs a face set, User decision U18, so the socket cannot be wired from the window and the node reports the missing
  input). If a face-set node exists by now, wire a flat face's set to it: the distance is to the face's **plane**, so a flat face
  far to the side of a small face counts as near it (record that this surprises, as the Errata say; User decision U3). A curved face
  refuses with the count. Pinned: `theFaceReferenceCullsByDistanceToTheFacePlane`, `aCurvedFaceIsRefusedWithTheCount`. **Observed (2026-11-07):** macOS, packaged app from main `d821472`: Nothing in the library outputs a face set (only Cull by Region reads one), so `faces` can't be wired; with Reference Face the node reads "Connect or set “faces”."
- [ ] **VA-18 Cells three deep.** With Face Pattern (7a-layouts) on a face, wire its placements through Cull Pattern `1 0`: every vent
  stays (per branch, one item each). Set Scope to Overall: every other vent goes. Cull Index `1`: nothing goes; `{0;1}` removes
  one vent and the others have not moved; a pick on a vent follows it through that cull. Random Reduce (defaults) removes one vent.
  Pinned on a hand-made `{row;column;0}` tree: `CellTreeTests`, `CellTreePickTests`. **Observed (2026-11-07):** macOS, packaged app from main `d821472`: Face Pattern from the face menu's Pattern on Face on the 60 × 40 plate (10 mm, margin 3): 35 `{row;column}` branches of 0 or 1 item, 15 vents. Cull Pattern `1 0`: Per branch every vent stays; Overall 8 stay. Cull Index `1`: nothing goes; `{1;1}` (row 0 has no vent on this face): one vent goes and the others stay put. The pick and Random Reduce were not run.

## Group C16 — MetalUI C16: click counts, cancellation, wheel latching and held modifiers (Adopt C16)

**Status: NOT RUN.** Plan `2026-10-12-adopt-c16.md`. Run `swift run MetalCreatorApp` with a trackpad, and a mouse with a middle
button for C16-5. The tests drive the real window with synthesized event sequences (`ViewportModifiersWindowTests`,
`ViewportCancelWindowTests`, `CanvasCancelWindowTests`, `ScrollLatchWindowTests`, `CanvasDoubleClickWindowTests`); these checks
are what a sequence cannot show: the feel of a glide, a real ⌘ key, the system's double-click setting, and the OS taking an
input away mid-gesture.

- [ ] **C16-1 A glide stays where it began.** (Completes GI-1.) Flick-pan the graph canvas hard and, while it glides, move the
  pointer onto the viewport, then the inspector, then (library shown) the node library's list: the canvas glides on to a stop
  at its usual rate; the viewport doesn't zoom, the inspector and the library don't scroll. Flick the library's list and move
  onto the canvas mid-glide: the list glides on and the canvas doesn't pan. Flick-zoom the viewport and move onto the canvas:
  the canvas doesn't pan. Pinned: `ScrollLatchWindowTests`. **Observed:**
- [ ] **C16-2 ⌘ over a still pointer.** (Completes S5-3.) In a sketch choose the Line tool and click a start point. Move the pointer
  so the rubber band snaps horizontal (the chip reads "Horizontal"), then hold ⌘ without moving the mouse: the chip goes and the
  band sits exactly under the pointer at once; let ⌘ go: the snap and the chip return. Hold ⌘ and click: the end lands unsnapped.
  Hold ⌘, ⌘-Tab to another app and back with ⌘ let go: the chip is back, not stuck off. ⇧ and ⌥ change nothing. Pinned:
  `commandOverAStillPointerSuppressesTheGlyphsAndReleasingBringsThemBack`, `ViewportModifiersWindowTests`. **Observed:**
- [ ] **C16-3 The system's double-click speed.** (Completes S5b-7.) In System Settings > Mouse set the double-click speed to its
  slowest: a slow double click on a Sketch node opens its sketch, on a note it edits the text, on a group node it enters; a pair
  of clicks slower than the setting only selects. Set it to its fastest: a quick double click still works and a medium one
  doesn't. Two clicks on two different nodes never open anything; ⇧- or ⌘-double-click only changes the selection; a triple
  click opens once. Pinned: `DoubleClickTests`, `CommentDoubleClickTests`, `CanvasDoubleClickWindowTests`. **Observed:**
- [ ] **C16-4 A pinch cut short.** Start a pinch on the graph canvas, ⌘-Tab away mid-pinch, come back and pinch again at the same
  spot: it zooms from the zoom the canvas has, with no jump back. Same on the viewport. Pinned: `aPinchCutShortByLosingKey…`
  in `CanvasCancelWindowTests` and `ViewportCancelWindowTests`. **Observed:**
- [ ] **C16-5 An input lost mid-drag.** Middle-drag the canvas (and, separately, the viewport), open Mission Control or a native
  menu while holding the button, release elsewhere and come back: at the first plain pointer move the closed hand is gone and
  the camera has settled. The same with a left drag is C26-1. **Observed:**
- [ ] **C16-6 A scroll cut short.** ⌘-scroll the canvas and ⌘-Tab away mid-glide; come back: a plain scroll pans, a ⌘-scroll
  zooms, nothing is stuck ignoring a glide. Scroll the viewport and ⌘-Tab away mid-scroll: the next scroll zooms from where
  the camera is. Pinned: `keyLossDuringAZoomsGlideLeavesNothingIgnoredForTheNextScroll`, `aScrollCutShortByLosingKeySettlesTheCamera`.
  **Observed:**
- [ ] **C16-7 The panel's edge.** Drag the graph panel's inner edge, take the release away as in C16-5, come back and move the
  pointer: the panel doesn't follow it; a new drag of the edge starts from the panel's size. Pinned:
  `aPanelResizeWhoseReleaseWasLostEndsWhenAnotherElementIsPressed`. **Observed:**

## Group C21 — MetalUI C21: the glass blur (Adopt C21)

**Status: NOT RUN.** Plan `2026-10-12-adopt-c21.md`. Run `swift run MetalCreatorApp` on a Mac with a display, and open a document
with a visible model (File > Open on a saved bracket, or the demo). The tests pin what a frame holds (one material record per
panel, painted after the viewport's surface, under the theme's tint at the opacity `GlassStyle` computes: `GlassFillTests`,
`GlassBackgroundTests`, `ChipGlassTests`, `GlassBlursViewportTests`); these checks are what only a screen shows: whether the
blur is there and looks right over a moving viewport, how it reads at each thickness, how it costs (the system's Reduce
Transparency, C21-5). **MetalUI's own checks BB1 to BB6 are unrun**, so a fault here may be MetalUI's: run the same thing in
MetalUI's demo (`METALUI_LOOKS_DEMO=1 swift run MetalUIDemo`, BB1 with a panel over the MetalView demo) before logging a gap. At
Dracula's 86% glass the blur is faint by design (the role says the panel hides 86% of what is behind it); to see it plainly,
lower the Glass role's opacity in the theme editor to about 40% for C21-1 and put it back.

- [ ] **C21-1 The blur over a moving viewport.** With the top bar, graph panel and inspector showing, orbit, pan and zoom the
  model: behind each panel the model, grid and gradient are blurred (soft, no edges), outside the panels the viewport stays
  sharp; the panel's colour is the theme's tint, with the hairline. No tearing, no ghost of an earlier frame and no one-frame lag
  between a panel and what it blurs (MetalUI BB2). Switch View > Theme to Alucard and Nord: the tint and the material go light in
  Alucard, and each panel follows. Lower the Glass role's opacity in the theme editor: the blur shows more, and every panel
  follows at once. Pinned: `GlassBlursViewportTests`, `GlassFillTests`. **Observed:**
- [ ] **C21-2 Thickness and legibility.** Look at each surface: the top bar, graph panel, inspector, theme editor, pick banner (start a
  pick), the Show graph button (hide the panel with Tab), the palette (Space over the canvas) and the sketch chips (draw a line in a
  sketch: the readout chip and an inference chip). Every text is easy to read over a busy part of the model; the palette is
  slightly stronger than the panels. Write down any surface that wants a thicker or thinner material (user decision 1 of the plan).
  Pinned: `eachSurfaceHasTheThicknessTheDecisionGaveIt`. **Observed:**
- [ ] **C21-3 Smoothness.** Orbit and pan with every panel showing, and again with the panels hidden (Tab, so no blur is drawn): the orbit
  stays as smooth with the blur as without (spec §9 risk "the cost of glass blur over a continuously redrawing
  `MetalView`"), also on a document with the 200-instance pattern. Note the GPU use in Activity Monitor for both. **Observed:**
- [ ] **C21-4 The sketch chrome is still opaque to the pointer.** In a sketch, click in the gaps between the toolbar's buttons and on
  an inspector label: nothing is drawn, the selection does not change, and the rubber band does not follow the pointer under the
  panel (the material paints and takes no pointer, so the backdrop still does). Pinned: none (a pointer test through a material is
  C21-4 alone). **Observed:**
- [ ] **C21-5 Reduce Transparency.** MetalUI C27 reads the setting and the app follows it (gap C21-b, plan
  `2026-10-13-adopt-c27.md`). Turn on System Settings > Accessibility > Display > Reduce transparency while the app runs
  (no restart): every glass surface (top bar, graph panel, inspector, theme editor, pick banner, Show graph button, palette,
  sketch chips) becomes a flat, opaque panel in the theme's own colour with no blur and the hairline kept, and its text is easy
  to read in Dracula, Alucard and Nord (user decision U-C27-1: the tint is opaque; write down any surface or theme where the
  panel reads wrong). Orbit with the setting on: no GPU cost from the blur (compare C21-3). Turn it off: the blur comes back at
  once with nothing stale. Relaunch with it on: the first frame is already opaque. Pinned:
  `GlassReduceTransparencyWindowTests` and `reducingTransparencyKeepsEveryThemesTextLegible` (a simulated setting; only this
  check sees the real one). If the grey looks wrong against a real SwiftUI window, that is MetalUI's check MT-1.
  **Observed:**
- [ ] **C21-6 Glass over glass.** Open the palette over the graph panel, the theme editor over the inspector, and draw with a chip over a
  panel: the upper glass blurs the lower (blurred twice, MetalUI BB3), stays legible and has clean edges. **Observed:**
- [ ] **C21-7 Resize and docks.** Resize the window, move it between a Retina and a non-Retina display if you have one, drag the
  graph panel's inner edge, and switch the dock (Left, Bottom, Hide): the blur follows with no stale or stretched blur and no
  flash of an unblurred frame (MetalUI BB4). **Observed:**
- [ ] **C21-8 Small glass.** The Show graph button and the chips are small: each blurs only its own box (MetalUI divergence 247), so
  it reads as a soft frosted patch of the backdrop's average colour. Judge whether that reads as glass or as an odd flat patch; if
  odd, the chips can go back to the flat tint (user decision 3 of the plan). **Observed:**

## Group C25 — MetalUI C25: text selection and caret control (Adopt C25)

**Status: NOT RUN.** Plan `2026-10-12-adopt-c25.md` (gap CT-b). Run `swift run MetalCreatorApp` on a saved bracket with a note and a frame. The tests
drive the real window (`CanvasTypingSelectionWindowTests`: the opening selection, typing replacing and appending, the keys
publishing back) and the model (`CommentEditSelectionTests`); these checks are what a sequence cannot show: how the selection
looks, the feel of the caret, an input method composing, and the keys of a real keyboard. For C25-3 add an input source
(System Settings > Keyboard > Input Sources, for example Japanese Hiragana or Pinyin).

- [ ] **C25-1 A title opens selected.** Double click a frame's title bar: the field appears over the bar with the whole title
  highlighted (the selection colour is visible against the bar's tint, the text stays legible). Type a letter: it replaces the
  whole title and nothing else; keep typing: the letters append (the title is not selected again). Press Return: the frame
  has the new title; ⌘Z puts the old one back. Repeat docked left and at 25 % and 300 % zoom: the highlight lies exactly
  over the text. Pinned: `aTitleOpensWithAllOfItSelectedAndTypingReplacesIt`. **Observed:**
- [ ] **C25-2 A note opens with the caret at its end.** Double click a note with one line and with three lines: nothing is
  highlighted, the caret blinks after the last character (on the last line), and typing appends there. With a note whose
  text ends in a line break the caret is on the empty last line. An empty note opens with the caret at its start. Pinned:
  `aNoteOpensWithTheCaretAtItsEndAndTypingAppends`, `aNoteEndingInALineBreakOpensOnItsEmptyLastLine`. **Observed:**
- [ ] **C25-3 An input method composing (the feel).** Composing is automated (MetalUI C28, gap CT-d adopted, plan
  `2026-10-13-adopt-c28.md`): marked text stays out of the draft, a committed candidate is one undo step, a cancel changes
  nothing, the opening selection survives, and a press elsewhere drops the composition. Pinned: `CanvasTypingCompositionWindowTests`,
  `InspectorFieldCompositionWindowTests`. What is left is what a real input source does that the driver cannot: with one
  (Japanese Hiragana, Pinyin), open a title (all selected) and start composing: the underlined marked text replaces the
  highlight, committing it (Space or Return as the input source does) leaves the composed text as the title; Return after
  that commits the title, and the **first Return of a composition must commit the composition, not the title** (the
  harness's Return is a key, not the input method's). In a note, compose at the end and mid-line (click first), then press
  ⌘↩. **Record** any caret jump, lost marked text or doubled character, and what a click on the graph panel does while
  composing: MetalUI drops the composition uncommitted (`IM-I`), so the marked text is lost. `IM-I` is MetalUI hygiene
  (stale marked text must not return on refocus), **not a platform measurement**; AppKit text fields normally commit
  marked text when focus leaves. **If losing the marked text feels wrong, report it: it becomes a MetalUI request for
  commit-on-resign.** **Observed:**
- [ ] **C25-4 Select all and the selection keys.** In a title and in a note: ⌘A highlights all of it and typing replaces it;
  ⇧← and ⇧→ extend from the caret, ⇧⌥← selects a word, ⌥← moves a word, ⌘← and ⌘→ go to the line's ends, Delete removes the
  selection, and a double click on a word selects the word. After each, typing acts on what is highlighted. **Record** a key
  that does something else. Pinned: `theKeysPublishWhatTheyDoBackToTheModel`, `aNoteIsSelectedAllByCommandAAndReplacedByTyping`.
  **Observed:**
- [ ] **C25-5 A click places the caret.** Open a title (all selected) and click inside its text: the highlight goes and the
  caret sits under the pointer; typing inserts there. Same in a note. Pinned: `aClickInsideTheEditorMovesTheCaretAndPublishesIt`.
  **Observed:**
- [ ] **C25-6 Every edit opens fresh.** Open a title, move the caret to the middle, press Esc; open it again: it is all selected
  again, not at the middle. Open a note, move the caret to the start, press ⌘↩, open it again: the caret is at the end. Pinned:
  `eachEditOpensFreshNotWhereTheLastOneEnded`. **Observed:**
- [ ] **C25-7 Undo inside the field.** Documented by MetalUI C28 (`docs/testing.md`, "Undo after a selection write") and pinned:
  `commandZInTheFieldAfterTheOpeningSelectionRestoresTheTitleAndItsSelection`. Open a title, type a letter (it replaces the
  title), press ⌘Z while the field is focused: the old title is back, all of it highlighted. **Record** anything else. Pass:
  then Esc, and the frame keeps its old title and the document has nothing to undo.
  **Observed:**

## Group C26 — MetalUI C26: a press that finds its arena still pressing is a lost release (Adopt C26)

**Status: NOT RUN.** Plan `2026-10-12-adopt-c26.md`. These two mirror MetalUI's own human checks GC1 and GC2 (its
`docs/verification/human-checks.md`), run in MetalCreator: `swift run MetalCreatorApp` with a mouse or trackpad. The tests drive
the real window with a synthesized lost release (`ContinuingPressCancelWindowTests`, `ViewportCancelWindowTests`); what a sequence
cannot show is the OS really taking the button away.

- [ ] **C26-1 A left drag whose release is lost, then pressed again (MetalUI GC1).** (Completes C16-5.) Orbit the viewport with
  the left button and, mid-drag, open Mission Control (or a native menu) and let go of the button there; come back. The closed
  hand stays while the pointer moves: a plain move doesn't end a lost left drag (gap VI-c, pinned by
  `aPlainMoveDoesntEndALostPrimaryDragOnlyTheNextPressDoes`; **record** if it does end it). Press on the viewport again without
  moving first: the closed hand goes at once, the camera has settled where the lost drag left it, and the new press does nothing
  until it has moved a few points, then orbits from where it began. Repeat with (a) a handle's knob: after the second press the
  value is where the edit got to and one ⌘Z undoes the whole edit; (b) a node dragged on the graph canvas, then a press on empty
  canvas: the node stays where it got to (one ⌘Z moves it back) and the click clears the selection; (c) a box on empty canvas: the
  selection it began with comes back at the press. Pinned: `aPrimaryPressOnTheSameElementCancelsTheLostDragAndTheNewDragStartsFresh`,
  `aHandleEditWhoseReleaseWasLostEndsAtTheNextPressOnTheViewport`, `aNodeMoveWhoseReleaseWasLostEndsAtTheNextPressOnTheCanvas`,
  `aBoxWhoseReleaseWasLostIsCancelledByTheNextPressOnTheCanvas`. **Observed:**
- [ ] **C26-2 A real double click (MetalUI GC2).** Double-click a Sketch node on the canvas: its sketch opens once; double-click a
  note or a frame's title bar: it edits once. Double-click in the viewport: two clicks, and nothing is dragged or cancelled (no
  flash of the closed hand, the camera does not move). Pinned: `aDoubleClickOverTheViewportCancelsNothing`,
  `CanvasDoubleClickWindowTests`. **Observed:**

## Group FI-core — the fields core (7b-1)

**Status: IN PROGRESS** (2026-11-08: FI-core-3 passes; the rest not run). Plan `2026-10-12-7b-core.md`, spec `2026-10-12-fields-design.md` §2.1 and §3. Run `swift run MetalCreatorApp`. The
tests pin the value, the maths, the sampling, the kernel distances and the nodes; these check only what a real window shows.
Build: a Rectangle (60 × 40) into an Extrude (6) into a Distance Field's `target`, that into a Remap (from 0…20, to 1…0), and a
Noise Field into a Multiply's `b`; wire the Remap into the Multiply's `a`.

- [ ] **FI-core-1 The field socket's colour.** The Fields nodes' sockets and the wires between them are one colour (the Feature
  orange in Dracula) that is easy to tell from the Value nodes' blue-grey, the Solid purple and the Selection pink. A number wired
  into a Remap's `field` socket keeps its own colour at the number end. Switch View > Theme to Alucard and Nord: the field dots
  and wires stay legible against the node body and are still different from the Value dots. Pinned: `FieldPaletteTests`, for the default theme (Dracula) only; Alucard and Nord are human-only.
  **Observed:**
- [ ] **FI-core-2 The recipe row.** Select the Multiply: the inspector's last section is "Field" with the recipe under its label:
  `remap(distance(solid), 0…20 → 1…0) × noise(seed 0, scale 10, octaves 1)`. A long recipe wraps inside the panel, is not clipped
  and does not push the panel wider; the text is the secondary text colour. Select the Noise Field, then the Extrude: the section
  follows (`noise(seed 0, scale 10, octaves 1)`; no section for the Extrude). Change the Noise Field's seed: the row follows within
  the evaluation. **If the recipe does not wrap, that is a MetalUI gap: log it in `docs/metalui-gaps.md` (entry and summary row) and
  send it to the MetalUI session; do not work around it here.** Pinned: `FieldDisplayTests`. **Observed:**
- [x] **FI-core-3 The tooltip.** Rest the pointer on the Multiply's output dot: the tooltip is the recipe above. Rest on its `a` input
  dot: the Remap's recipe. A chain of eight Adds ends in a tooltip cut at 80 characters with "…". An unwired `b` with a typed number
  has no tooltip. Pinned: `anOutputAndTheInputItIsWiredIntoShowTheRecipe`, `aLongRecipeIsCutToEightyCharacters`. **Observed:** **Re-checked (2026-11-08):** macOS, packaged app from main `63e14402`: **Passes (PR #53):** Multiply's output dot shows the recipe, wrapped onto two lines over the viewport, and its `a` dot the Remap's recipe; an Add's unwired `b` with a typed 1 shows none. Down the chain of Adds, Add 3's output is cut at 80 characters with "…" ("… + 1 + 2…") while the inspector shows it whole. A node that hasn't been evaluated (a dangling Add that isn't selected) has no result and so no tooltip; select it first.
- [ ] **FI-core-4 The library and the palette.** The node library has a "Fields" section after "Lists & Trees" and before "Output",
  with Distance Field, Linear Gradient, Radial Gradient, Noise Field, Add, Multiply, Min / Max, Remap, Clamp, Smooth Blend, Sample
  Field and Cull by Field; its header colour is the Feature orange. Typing "cull" in the add-node palette lists Cull by Field last,
  after the Patterns cull nodes. Pinned: `FieldsLibraryTests`. **Observed:**
- [ ] **FI-core-5 Wiring and typing.** Drag a Radial Gradient's output onto a Circle's `diameter`: the wire is refused, the caption
  reads "A field can't connect to a number input." and the Circle shakes. Type 0.5 into the Multiply's `b`: the Edit menu reads
  "Undo Change B" and the recipe ends `× 0.5`. Wire a Number node into the Multiply's `a`: it connects (the recipe starts with
  the number). Pinned: `aFieldCannotBeWiredIntoANumberInput`, `aNumberTypedIntoAFieldSocketIsStoredAsANumberAndNamedByItsLabel`.
  **Observed:**
- [ ] **FI-core-6 Sampling and culling in the viewport.** Build a Grid Points (6 × 4, 10 mm) into Points to Placements into a Hole
  Pattern (Ø5, depth 6) on the plate, with a Cull by Field between (placements, field = a Radial Gradient of radius 30 at the
  origin, Threshold, keep Above 0.5): the holes within 15 mm of the centre are gone and the rest are where they were. Switch to
  Probability with a Noise Field: about half the holes remain, and changing the seed changes which, with no hole moving and no
  badge. Pinned: `CullByFieldNodeTests`, `CulledByFieldPickTests`. **Observed:**

## Group FI-img — images (7b-2)

**Status: NOT RUN.** Plan `2026-10-13-7b-2-images.md`, spec `2026-10-12-fields-design.md` §5. Run `swift run MetalCreatorApp`. The tests pin the
decoding, the limits, the cache keys, the file and the app's flows over scripted file panels; these check only what the real panels and
window show. Have a small greyscale PNG (a left-to-right ramp is best), a second one with a top-to-bottom ramp (black at the top row),
a colour JPEG straight from a phone held upright (it carries an EXIF orientation), a text file renamed `x.png`, a GIF, and a PNG or
JPEG over 16 MB or over 8,192 px wide to hand. Build: a Rectangle (60 × 40) into an Extrude (6); Grid Points (2 × 2, 40 × 20) into Points
to Placements; an Image Field (width 60, height 40, Edges Clamp) into a Remap (0…1 → 3…5) into a Sample Field's `field`, the placements
into its `at`, the values into a Hole Pattern's `diameter` (with the placements and the plate).

- [ ] **FI-img-1 Choose an image.** Select the Image Field: the inspector's first section is "Image" with "No image chosen" and the buttons
  "Choose Image…" and "Link to File…". Press Choose Image…: the open panel offers PNG and JPEG files and greys out others. Pick the ramp:
  the row reads "Embedded · " and eight hex digits, the title bar shows the edited dot, Edit reads "Undo Choose Image", and the holes on the
  right are larger than those on the left. Undo returns "No image chosen" and the dot goes. Pinned: `ImageInspectorTests`,
  `ImageActionTests.choosingAFileEmbedsItAsOneUndoStepAndTheNodeRuns`, `ImageAcceptanceTests`. **If the panel lets a `.txt` be chosen, that
  is a MetalUI gap: log it in `docs/metalui-gaps.md` (entry and summary row) and send it to the MetalUI session; do not work around it.**
  **Observed:**
- [ ] **FI-img-2 Pictures that cannot be used.** Choose, one after the other, the text file renamed `x.png`, the GIF, the over-wide picture
  and the over-16 MB one (if the panel will not show a GIF, rename it `x.png`): each gives an alert titled “name” can't be used as an
  image with its own sentence ("…isn't a readable PNG or JPEG image, or it is damaged.", "Only PNG and JPEG images can be used.", "…a
  side can be at most 8,192 px.", "…images are limited to 16 MB."), the row and the holes do not change and the edited dot does not
  appear. The app stays responsive throughout. Pinned: `ImageActionTests`, `GreyImageDecoderTests`. **Observed:**
- [ ] **FI-img-3 Link, lose and relink.** Save the document in a folder. Press "Link Image…": the save panel proposes `image.png`; save it
  into the folder: the row reads "Linked · image.png" and Edit reads "Undo Link Image". In Finder rename the file: edit anything in the
  app (the Hole Pattern's depth): the Image Field shows its error "Image 'image.png' wasn't found at …/. Relink it in the inspector."
  and the holes go. Press "Relink…", choose the renamed file: the error clears and the holes come back; Edit reads "Undo Relink Image".
  Pinned: `ImageActionTests`, `ImageAcceptanceTests.aMissingPictureStopsTheChainAtTheImageWithoutHarmingAnythingElse`. **Observed:**
- [ ] **FI-img-4 A file edited elsewhere.** With the picture linked, open it in another app, invert it and save it; back in MetalCreator edit
  anything: the holes' sizes swap within the evaluation. Edit nothing and bring the window forward only: nothing changes (the date is
  checked at each evaluation, not watched). Nothing new appears in the picture's folder at any point. Pinned:
  `ImageAcceptanceTests.aLinkedPictureEditedOnDiskResizesTheHolesAtTheNextEvaluation`. **Observed:**
- [ ] **FI-img-5 Embed, and moving a document.** Press "Embed Image" on the link: the row reads "Embedded · …", Edit reads "Undo Embed Image",
  and the file saved has the picture inside it (the `.mcgraph` grows by about the picture's size; the same picture on two Image Fields
  adds it once). Link it again, save, then move the folder holding the document and the picture to another place and open the document
  there: the holes are as before (the relative path works while the stored absolute one is stale). Then Save As into a new folder that
  already holds a different picture with the same file name: the holes do not change, and the edited dot does not appear. Pinned:
  `ImageActionTests`, `ImageFileTests`. **Observed:**
- [ ] **FI-img-6 Copy, group, reopen.** Copy the Image Field and paste: the copy has the same picture. Group the Image Field, Remap and Sample
  Field together, then group only the Remap: both are accepted, a field wire crosses the group's edge, the holes are unchanged. Save,
  quit, reopen: everything is as it was and the picture is still embedded. Pinned: `ImageInspectorTests`, `GroupFieldTests`,
  `ImageFileTests`. **Observed:**
- [ ] **FI-img-7 Colour and transparency.** Choose the colour JPEG, then a PNG with a transparent area: the node runs; bright colours give
  larger holes and transparent areas read as black (smallest holes). Pinned: `GreyImageDecoderTests`. **Observed:**
- [ ] **FI-img-8 Which way up.** Use a 4 × 4 Grid Points and the top-to-bottom ramp, with the view from above (the cube's Top face) and the
  plane left on XY: the holes at the far side (+y) are the smallest and the near side the largest, and a left-to-right ramp makes the
  left holes smallest. Now look from underneath (the cube's Bottom face): the pattern reads mirrored. That is right: the picture is projected
  along the plane's normal and reads correctly from the normal's side. A horizontal flip or a vertical flip from above is a defect (the
  pictures' row 0 is the plane's +y). Pinned: `ImageFieldSamplingTests`, `ImageFieldNodeTests`. **Observed:**
- [ ] **FI-img-9 A large picture.** Choose a legal grey PNG about 8,000 px square (under 16 MB; a smooth gradient compresses well), then a
  colour PNG or JPEG of the same size. The Image Field shows its evaluating badge, the window keeps answering (orbit the view meanwhile), and
  each finishes in a few seconds (note the time) with Activity Monitor's memory for the app staying under about 1.5 GB; editing the Hole
  Pattern's depth afterwards does not decode again (instant). Measured at the plan: about 0.3 s and 300 MB for grey, 2 to 3 s and 700 MB for
  colour, in a release build. Pinned: `GreyImageDecoderTests`, `GreyImageCacheTests`. **Observed:**
- [ ] **FI-img-10 Link Image onto an existing file.** With an embedded picture, press "Link Image…" and in the save panel pick the name of a
  file that already exists. The real panel should ask before replacing it (the app writes the file whole, replacing it); Cancel there
  changes nothing. If the panel does not ask, that is a MetalUI gap: log it in `docs/metalui-gaps.md` (entry and summary row) and send it to
  the MetalUI session; do not work around it. Pinned: `ImageActionTests.linkingAnEmbeddedPictureSavesItWhereAskedThenLinksItWithoutTouchingAnythingElse`.
  **Observed:**
- [ ] **FI-img-11 A phone photo's rotation.** Choose the phone JPEG that Preview shows upright but whose pixels are stored sideways: the
  field applies the orientation tag, so the holes' pattern matches what Preview shows (upright, not turned a quarter or flipped). This is the
  planned behaviour (user decision U11 (b)). Pinned: `GreyImageDecoderTests`.
  **Observed:**

## Group FI — field previews and Field Scatter (7b-3)

**Status: NOT RUN.** Plan `2026-10-13-7b-3-scatter-previews.md`, spec `2026-10-12-fields-design.md` §3.3 and §6. Run
`swift run MetalCreatorApp`. The tests pin the sampling, the range rules, the tint and the slice on a real GPU, the legend's
numbers and buttons and the scatter; these check how it looks and feels. (7b-2's image and relink checks are its own, FI-img.)
Build: a Rectangle (60 × 40) into an Extrude (6) into an Output; beside it a Distance Field whose `target` is the Extrude's solid,
into a Remap (from 0…20, to 0…1); and a Radial Gradient (radius 30) at the origin.

- [ ] **FI-1 The tint.** Select the Radial Gradient: the plate takes colours from the theme's cool end (cyan in Dracula) near the
  middle to the warm end (red) at the corners, through yellow, shaded by the light so its form still reads; its edges are still
  drawn over the tint; hovering a face still lightens it and a selected face still glows. Orbit and zoom: smooth, no flicker, the
  colours do not swim. Select the Extrude: the tint goes at once. Select the Remap: the tint follows the distance (the middle
  colour on the surface where the distance is 0). Pinned: `FieldTintRenderTests`, `AppFieldPreviewTests`. **Observed:**
- [ ] **FI-2 The ramp follows the theme.** View > Theme > Alucard, then Nord: the tint and the legend's bar change to each theme's
  three field colours at once, with no new sampling pause. Open the theme editor: a "Field preview" group is last, with Field low,
  Field middle and Field high; change Field high: the tint and the bar follow. Export the theme and import it: the colours
  survive; an older `.mctheme` file without the three roles reads Dracula's. Pinned: `FieldRampRoleTests`,
  `aThemeChangeRecoloursTheTintWithoutSamplingAgain`. **Observed:**
- [ ] **FI-3 The slice.** With the Radial Gradient selected there is a translucent quad through the plate, on the axis plane nearest
  your view (look from above: XY), coloured by the field and covering the plate with a margin. It is drawn over the plate, so you
  can read the field inside it. A handle (the same arrow as an Extrude's) sits in its middle: drag it along the quad's normal; the
  quad follows without a pause you notice, the legend's numbers follow, and nothing is added to Undo (the Edit menu does not change,
  the title bar shows no edit). Select a Linear Gradient: the slice starts on its own plane. Pinned: `ViewportSliceRenderTests`,
  `FieldPreviewSliceTests`, `theLegendsToggleChangesTheRampAndTheSliceHandleEditsNoDocument`. **Observed:**
- [ ] **FI-4 The legend.** A small glass card stands above the axis triad at the viewport's lower left, clear of the docked graph
  panel (move the panel to the bottom and hide it: the card keeps clear of the triad and the show button). It shows the ramp as a
  bar, three numbers under it (for the Remap or the Radial Gradient plain numbers; for a Distance Field "… mm"; for a signed
  distance to a solid the middle number is 0 and the ends are the same size), the "0…1" toggle and the slice buttons XY, YZ, XZ and
  Off (and Plane for a Linear Gradient). Pressing XY/YZ/XZ moves the quad to that plane through the plate; Off removes it and its
  handle and keeps the tint; "0…1" fixes the numbers to 0, 0.5, 1 at once. The card goes when you select a node with no field. The
  text is legible in all three themes. **Pass-through:** with the legend visible, orbit, pick a face and hover starting
  from the viewport's lower-left corner and from beside the card (the dock is a full-window layer; only the card may take
  input). If MetalUI has no pass-through for an empty Spacer layer, log it in `docs/metalui-gaps.md` and do not work around it.
  Pinned: `FieldLegendWindowTests`, `FieldLegendLabelsTests`. **Observed:**
- [ ] **FI-5 A failure and a big part.** Wire a Distance Field into a Remap, then delete the solid it measures to (so the field
  can't be sampled): the legend shows the reason in red instead of numbers and the tint goes. For a part over 200,000 vertices
  ("Preview sampled coarsely") use a Hole Pattern of 2,000 holes on a thick plate and select a field: the legend says so and the tint
  appears without a long wait. Pinned: `aFailedSamplingSaysSoInTheKernelsWordsAndKeepsNoTint`,
  `aBigMeshIsSampledCoarselyAndTheLegendSaysSo`. **Observed:**
- [ ] **FI-6 Field Scatter.** Right-click the plate's top face: the menu offers Scatter on Face after Pattern on Face; choose it.
  A Field Scatter appears beside the Extrude, selected, wired to it, and its points show as small axis triads over the face, none
  nearer than its Min spacing and all clear of the edge by its margin, with the area they fill dashed. Wire the Radial Gradient into
  its `field` with Min spacing 5 and Max spacing 12: the points are close together in the middle and sparse towards the corners
  (a field of 0 is the densest). Change the seed: a different scatter. Its inspector ends with the note about renumbering. Wire a
  Hole Pattern after it, pick a hole's rim with an Edges by Tag, then change a spacing so there are fewer points than the pick's
  number: the Edges by Tag warns "Instance {n} no longer exists". Pinned: `ScatterOnFaceTests`, `ScatterPreviewTests`,
  `FieldScatterPickTests`. **Observed:**
- [ ] **FI-7 The vented plate.** Build the acceptance part by hand: Field Scatter on the top face with a Distance Field of the
  outline (Remap 0…14 mm to 0…1), a Remap 0…14 mm to Ø2…Ø4 into a Sample Field at a Cull by Field's survivors (Probability, a Noise
  Field), and a Hole Pattern: holes are small at the edges, larger towards the middle, thinned at random; a second run of the same
  file gives the same part. Pinned: `FieldsAcceptanceTests`. **Observed:**

## Group C23 — MetalUI C23: text measured, not estimated (Adopt C23)

**Status: NOT RUN.** Plan `2026-10-12-adopt-c23.md`. Run `swift run MetalCreatorApp` on a Mac with a display. The tests pin the
sizes against the text system (`TextMeasureWindowTests`, `OverlayLabelTests.theViewDrawsEachLabelsTextInsideItsBox`,
`HandleLabelTests`, `SketchViewTests.theChipHoldsItsText`): every glyph lies inside its box. What a screen shows is whether the boxes
look right: even padding, no clipping, no overlap. Boxes are the measured width rounded up plus padding, so a wide string gets a wider
box and a narrow one a tighter box than the old 7 points a character gave. MetalUI's own check for this is GT (its
`docs/verification/human-checks.md`).

- [ ] **C23-1 Dimension labels fit their text.** Draw a rectangle and dimension it; then set values of very different widths in the
  inspector: 1, 60, 1234.5, 0.001 and a long name via Expose as input ("a_rather_long_input_name = 60 mm"). Each label's glass
  box hugs its text with the same padding at both ends, nothing is clipped, and two neighbouring labels (two dimensions on
  adjacent sides of a small shape) do not overlap more than their anchors make them. Compare a label of "WWW" widths (an exposed input
  named in capitals) with "iii" widths. Pinned: `OverlayLabelTests`, `TextMeasureWindowTests`. **Observed:**
- [ ] **C23-2 Handle labels fit their value.** Select a node with a radial handle (Fillet) and one with a linear handle (Extrude): the
  value beside each knob ("R 3 mm", "12.5 mm") is not clipped, also at a wide value whose knob stays on screen (a few hundred mm, zooming out first if the knob
  leaves the view: a very large value moves the knob itself off screen, so the widest strings are pinned by the fake-measure test
  `HandleLabelTests`, not looked at here) and at a long negative one. The text stays beside the knob as you orbit. Pinned: `HandleLabelTests`. **Observed:**
- [ ] **C23-3 The sketch chips fit their text.** With the Line tool draw a long line: the pointer readout ("24.5 mm · 30.0°") hugs its
  text; make it the widest it gets (a 12345.6 mm line at 359.9°, or "R 1234.5 mm · 359.9°" with Arc). Hover so an inference shows
  (Horizontal, "Point on · Tangent"): the inference chip hugs its names and never touches the readout chip. Near the viewport's
  edge both chips stay inside the model area, and a chip too wide for it is dropped rather than clipped. Pinned: `ChipMeasureTests`,
  `PointerReadoutTests`, `SketchViewTests.theChipHoldsItsText`. **Observed:**
- [ ] **C23-4 Other themes.** Repeat C23-1 and C23-3 in a light theme and with a custom theme that changes
  the Glass role's opacity: boxes keep their size (they depend on the text, not the theme). **Observed:**

## Group C24 — MetalUI C24: a press on inert chrome resigns focus (Adopt C24)

**Status: NOT RUN.** Plan `2026-10-13-adopt-c24.md`. `AppWindowRoot` is a `.resignsFocusOnPress()` region. The tests drive the
real window (`CanvasResignOnPressWindowTests`, `InspectorFieldResignWindowTests`); these checks are the real pointer.
Run `swift run MetalCreatorApp` on a saved bracket with a note, a frame and a Rectangle node.

- [ ] **C24-1 Inert chrome ends typing.** Double click a note, type, and press (a) the graph panel's header between the title
  and the Add button, (b) the panel's glass padding at its edge, (c) the inspector's empty space beside a section title, (d)
  the top bar between its controls. Each ends the edit at once: the text is in the note, ⌘Z removes it as one step, no caret
  is left. Repeat on a frame's title. Pinned: `aPressOnInertChromeEndsANoteEditInOneStep`,
  `aPressOnInertChromeEndsAFrameTitleEditInOneStep`. **Observed:**
- [ ] **C24-2 A typed inspector value.** Select the Rectangle, click Width's number field, type 33 and press the panel's glass:
  Width becomes 33 and the field shows it without a caret; ⌘Z undoes it as one step. Repeat with a press on the viewport.
  Pinned: `aPressOnInertChromeCommitsATypedValueInOneStep`, `aPressOnTheViewportCommitsATypedValueAndClearsTheFocus`. **Observed:**
- [ ] **C24-3 From one field to another.** Type in Width, then click Height: the caret moves to Height with no flash of an
  unfocused field, and Width committed once (one ⌘Z undoes it, a second undoes nothing more). The same from a canvas note
  into the inspector's note box. Pinned: `aPressIntoAnotherFieldCommitsTheFirstOnceAndMovesTheFocus`,
  `aPressIntoTheInspectorsBoxMovesFocusAndCommitsTheCanvasEditOnce`. **Observed:**
- [ ] **C24-4 A secondary press resigns nothing.** While editing a note, right-click (and ⌃-click) the panel's glass and the
  inspector's empty space: the editor stays open with its caret, typing carries on. Pinned:
  `aSecondaryPressOnInertChromeResignsNothing`, `aSecondaryPressOnInertChromeLeavesATypedValuePending`. **Observed:**
- [ ] **C24-5 The accent swatch and the keys.** While editing a note press an accent swatch: the note re-tints and the editor
  closes with the text kept (user decision U1 of the plan: a swatch press ends the edit). Then, with nothing focused, hover
  the graph canvas: Delete and F act on the graph; hover the viewport: F frames the viewport, Delete does nothing to the
  graph. A press on the glass first changes none of this (the root routes no keys). Pinned:
  `anAccentSwatchPressEndsTheEditThenChangesTheAccent`, `CanvasTypingKeysWindowTests`. **Observed:**
- [ ] **C24-6 The theme editor.** Open the theme editor, click into its theme-name field, type, and press the editor's
  empty chrome and then the viewport: the name is committed (its focus-loss handler, `ThemeEditorControls.swift:35`) and the
  caret goes (the editor is under the same root). **Observed:**
- [ ] **C24-7 The other fields under the root.** (a) Sketch mode: click a dimension field (`DimensionField`), type a new
  value and press the sketch toolbar's glass, then repeat pressing the viewport: the value is submitted once (it commits on
  focus loss) and the caret goes; before this change only the viewport press resigned. A refused value snaps back. (b) Type in
  the node library's search field and press the glass or the viewport: the query text stays and the list stays filtered (the
  field sends every keystroke to the model and has no focus-loss action). (c) Open the add-node palette, type, and press its
  glass: the query stays and the palette stays open. **Observed:**

## Group C14 — MetalUI C14 slice 1: unchanged canvas views skip their content (Adopt C14)

**Status: NOT RUN.** Plan `2026-10-13-adopt-c14.md`. A node, wire, note or frame view that is `.equatable()` is not
re-evaluated while its value is unchanged. The tests count evaluations and compare each frame with a full re-evaluation
(`CanvasContentSkipWindowTests`); these checks are what a person sees. A skipped view that should have changed shows as a
stale colour, glow, outline or handle. Run `swift run MetalCreatorApp` on a saved bracket with a note and a frame, and for C14-2
a graph of 50 nodes.

- [ ] **C14-1 A theme switch.** With nodes, wires, a note and a frame on screen, switch Dracula to Alucard to Nord: every node,
  wire, note and frame takes the new colours at once, none keeps an old colour. Pinned:
  `aThemeChangeEvaluatesEveryViewAndDrawsTheNewColours`. **Observed:**
- [ ] **C14-2 Dragging one node.** In a 50-node graph drag one node: it and its wires follow the pointer; no other node shows a
  stale glow or outline. Pinned: `draggingOneNodeEvaluatesOnlyThatNodeAndItsWires`. **Observed:**
- [ ] **C14-3 Selection.** Select a node, then another, then click empty canvas: each selection outline appears on the chosen
  node only and is gone from the one that lost it; clearing leaves none. Pinned:
  `aSelectionChangeEvaluatesOnlyTheNodesWhoseSelectionChanged`. **Observed:**
- [ ] **C14-4 The badge.** Wire a profile (a Rectangle) into an Extrude: the Extrude's status badge changes with its
  evaluation state, and so do its rows and the new wire. Pinned: `aNodesBadgeFollowsItsEvaluationState`. **Observed:**
- [ ] **C14-5 The refusal shake.** Drag a wire to a socket that refuses it: the target node shakes out across and home, and
  shakes again on the next refusal. Pinned: `RefusalShakeWindowTests` (`aRefusedConnectionShakesTheTargetNodeOutAcrossAndHome`,
  `eachNewRefusalShakesAgain`). **Observed:**
- [ ] **C14-6 A wire dragged from a socket.** Press on a socket and drag: the wire follows the pointer in the focus colour and
  the nodes under it stay put; release on empty canvas and it goes. Pinned: `aHandleAndAWireAreEqualOnlyWhenEveryInputIs`
  (the wire follows its geometry and colour). **Observed:**
- [ ] **C14-7 Note and frame handles.** Select a note, then a frame: each shows its resize handles and ring only while
  selected, and a handle drag resizes it. Pinned: `selectingACommentEvaluatesOnlyThatComment`,
  `aHandleAndAWireAreEqualOnlyWhenEveryInputIs`. **Observed:**

## Group XP — MetalCreator on Linux and Windows (xp-1)

**Status: NOT RUN.** Plan `2026-10-13-xp-1.md`; spec `docs/superpowers/specs/2026-10-13-cross-platform-design.md` §2. The suite is
green on Linux in CI (GitHub Actions, x86_64 and aarch64; `scripts/linux-test.sh` runs it in Docker too) and the app reaches its
first frame under SDL's offscreen renderers (`--smoke-test`) on Linux and Windows; these checks are what a person sees on a real
desktop, which CI cannot show. Linux: SDL 3.4 and AccessKit on
the compiler's default paths (MetalUI `docs/getting-started.md`, "Linux and Windows"), then `swift run MetalCreatorApp`. Windows:
the same with the `-Xcc -I… -Xswiftc -L…` flags `.github/workflows/xp.yml` hands SwiftPM; the Windows CI job builds, passes the whole suite (run 38546048595), self-tests and launches; it stays `continue-on-error`, with a
warning step when red. macOS needs no check here: its test count and its look are unchanged.

- [ ] **XP-1 Launch.** `swift run MetalCreatorApp` opens a window titled with the document's name ("Untitled" for a new document, as on every platform: `WindowChromeSync` follows the document) with no system title bar (MetalUI draws minimise, zoom and close at the top right, see XP-11), a menu bar
  strip drawn across its top (File, Edit, View) above the glass top bar, the graph panel docked left and the inspector
  on the right, in Dracula. Quitting (the window's close button, and File's quit where the platform has one) asks nothing on an
  unedited document. The top bar's top edge is fully visible below the strip (the root is not clipped by it: nothing in MetalCreator reads
  `Window.drawnChromeHeight`, spec erratum E3). Pinned: `--smoke-test` (`LaunchSmokeTests`). Decision 2026-10-30 (user): the graph panel's default dock stays left on every platform. **Observed:**
  *Decision, 2026-10-30:* the app's minimum window size (1000 × 665) stays even on screens smaller than that; on an 800 × 600 screen the window opens partly off-screen, and this is accepted (not a defect to report under XP-1 or XP-14).
- [ ] **XP-2 (superseded by XP-20).** xp-1 showed a card where the 3D view would be; xp-3 draws the real view and the card is gone. The
  window's size changes keep the layout. Pinned: `ViewportPaneTests` (the window has the viewport's GPU surface). **Observed:**
- [ ] **XP-3 Geometry badges.** Wire Rectangle → Extrude → Output: the Extrude's badge is the error and its text reads "Geometry
  isn't available on this platform yet."; the Rectangle's is fine. Editing a parameter, wiring, undo and redo, groups, notes and
  frames, and Save then Open all work. Pinned: `KernelUnavailableNodeTests`, `KernelUnavailableTests`. **Observed:**
- [ ] **XP-4 Shortcuts use Ctrl.** In the menus File shows Ctrl+N, Ctrl+O, Ctrl+S, Ctrl+Shift+S and Edit shows Ctrl+Z and
  Ctrl+Shift+Z (never ⌘ or Super). On the canvas Ctrl+A selects all, Ctrl+C then Ctrl+V pastes, Ctrl+D duplicates, a Ctrl-click
  toggles one node in and out of the selection and Ctrl-scroll zooms the canvas. Pinned: `AppShortcutTests`, `KeyCommandTests`.
  **Observed:**
- [ ] **XP-5 Files and the themes folder.** Save As… offers `.mcgraph` and its dialog filters to it; the file opens on macOS and
  the other way round. Edit Themes…, duplicate a theme and quit: the theme file is in `~/.local/share/MetalCreator/Themes` (Linux,
  or `$XDG_DATA_HOME`) or `%APPDATA%\MetalCreator\Themes` (Windows) and is still there on the next launch. Pinned:
  `ContentTypeTests`, `ThemeFolderTests`. On Linux and Windows the dialog's filter reads "MetalCreator graph (*.mcgraph)", not the identifier (XP-G34;
  `ContentTypeDescriptionTests`). **Observed:**
- [ ] **XP-6 The Image Field.** Add an Image Field and choose a PNG and a JPEG: the field takes them (no error badge), a rotated
  phone photo (EXIF orientation) comes out upright, and a GIF raises "Only PNG and JPEG images can be used." A graph saved on macOS
  with an embedded picture opens and gives the same field. Pinned: `GreyImageDecoderTests`, `GreyImageDecoderPinnedTests`,
  `ImageActionTests`. **Observed:**
- [ ] **XP-7 Text.** Menus, nodes, the inspector and the sketch inspector are readable in the installed font (DejaVu Sans on a
  stock Ubuntu, Segoe UI on Windows) with no missing-glyph boxes, and a wrapped hint (the Mirror tool's, in the sketch inspector)
  shows all its words: DejaVu is wider than macOS's font and wraps it to more lines. Pinned: `TextMeasureWindowTests`.
  **Observed:**
- [ ] **XP-8 Cursors.** (The title bar half moved to XP-11..XP-14 with MetalUI S1.) Panning the canvas (middle drag or Space-drag) and orbiting
  the viewport by a drag show the drawn closed hand (`GrabCursor`, a white fist with a dark outline, 24 points, MetalUI S4's image cursor,
  gap XP-G8) and not the move cursor, sharp on a 1x and a 2x display, and the panels' resize handles show the system resize cursors.
  On macOS the system closed hand is unchanged. Pinned: `GrabCursorTests`, `PanelResizeCursorTests` (the intent; the platform's shape is SDL's). **Observed:**
- [ ] **XP-9 Self-test and smoke test.** `MetalCreatorApp --self-test` prints four `ok` lines (the kernel and both exports
  "skipped: Geometry isn't available on this platform yet.", MetalUI's shaders and the viewport's found; since xp-2 the kernel and the
  exports run on OpenCascade) and exits 0; `--smoke-test 5` prints "reached the first frame and the 3D viewport drew" and exits 0 on a
  desktop with a display too. Both pass in CI on Linux and Windows (Direct3D 12 on WARP; the
  smoke test opens `SDLPlatform(options: .headless)`, public since MetalUI S8, gap XP-G9); a desktop with a display is what is left to see. Pinned: `SelfTestTests`, `LaunchSmokeTests`. **Observed:**
- [ ] **XP-10 A screen reader (optional).** With Orca on Linux or Narrator on Windows running, the top bar's buttons and the
  graph panel's nodes are announced by name (MetalUI's `AccessKit` trait). Not pinned: MetalUI's own tests cover the bridge.
  **Observed:**
- [ ] **XP-11 Borderless chrome, Linux X11.** On an X11 session (GNOME or KDE): the window has no system title bar; MetalUI's minimise,
  zoom and close are drawn at the top right and the glass top bar's Export menu ends left of them with a gap (not under them);
  the Preview picker, Undo, Redo and Export still click. Minimise iconifies, zoom maximises and reads "Restore" after, and each
  works twice. A file with changes and the drawn Close: the Save / Don't Save / Cancel alert asks, Cancel keeps the window, Don't
  Save closes it; an unedited document closes at once. In a sketch the sketch toolbar's Finish ends left of the buttons too. The theme
  editor and inspector at the top right start below the buttons. Pinned: `SDLChromeWindowTests` (the layout, Close through the model).
  **Observed:**
- [ ] **XP-12 Drag, edges and zoom, Linux X11.** The regions are published with the viewport behind the bar (MetalUI S1b, gap XP-G11 fixed). Pressing the bar's empty space, the strip and the document's name moves the window; pressing
  on a bar control (Undo, Export, Finish in a sketch) never does (MetalUI divergence 426); the six-point edges and twelve-point
  corners resize the window, and the viewport still orbits with a drag below the bar. Double-clicking the band zooms the window
  (MetalUI CW6: not promised on Linux; log it if not). Hover, tooltips and the wheel over the bar do nothing (divergence 425; nothing
  there needs them). Resize edges work today. **Observed:**
- [ ] **XP-13 Borderless chrome, Wayland.** The same as XP-11 and XP-12 on a Wayland session (GNOME, KDE), including the resize edges
  and, where the compositor draws none, the missing shadow (not MetalCreator's). **Observed:**
- [ ] **XP-14 Borderless chrome, Windows 11.** The same as XP-11 and XP-12 on Windows 11: the three drawn buttons at the top right,
  drag, resize edges, double-click zoom, and the close veto with unsaved changes. The snap-layout flyout over zoom, the DWM shadow
  and the rounded corners are not there for a borderless window (MetalUI CW9: platform); note what is missing. **Observed:**
- [ ] **XP-15 One instance, Linux and Windows.** With MetalCreator running, open a second `.mcgraph` document (`MetalCreator other.mcgraph` from a terminal, or the file manager's Open With): no second process or window appears, the document opens in the running instance (the unsaved-changes check applies as for any open), and its window comes to the front. Pinned: `LaunchCommandTests` (the forwarded document); the IPC is MetalUI's. **Observed:**

## Group IM — implicit geometry: sockets, nodes, meshes, the progressive preview and export (7c-1)

**Status: IN PROGRESS** (2026-11-08: IM-2 passes after PR #55; the rest not run). Plan `2026-10-13-7c-core.md`, spec `2026-10-13-implicit-lattices-design.md` §2 to §6. Run `swift run MetalCreatorApp` on a
Mac with a GPU. The tests pin the values, the maths, the Metal-against-CPU agreement, the octree, the mesher's invariants, the bakes,
the nodes, the export and the file; these check only what a real window, a real GPU and a real slicer show. Build: a Sphere (radius 20)
into a Union's `shapes` beside a Box (30 × 30 × 30, corner radius 3) placed 15 mm along X by a Place (`implicit`), the Union (blend
radius 4) into a Shell (inward, 2), the Shell into a Mesh, the Mesh into an Output.

- [ ] **IM-1 Colours and the library.** The Implicit sockets and wires are one colour (the Dracula yellow), the Mesh sockets another
  (a pale grey), both easy to tell from the Value blue-grey, the Solid purple, the Selection pink, the Feature orange and the Fields
  orange. The node library has "Implicit" (Sphere, Box, Cylinder, Union, Subtract, Intersect, Shell, Offset, To Implicit,
  Isosurface) after "Fields" and "Mesh" (Mesh) after that, then "Output". Switch View > Theme to Alucard and Nord: the dots and wires
  stay legible, and the theme editor lists "Implicit nodes" and "Mesh nodes" under Node categories. Pinned: `PaletteTests`,
  `ImplicitLibraryTests`, `ThemeTests`, for the default theme only; Alucard and Nord are human-only. **Observed:**
- [x] **IM-2 The recipe and the tooltip.** Select the Shell: the inspector's "Implicit" section reads
  `shell(union(sphere(radius 20 mm), place(box(30 × 30 × 30 mm, corner radius 3 mm)), blend 4 mm), inward 2 mm)`, wrapped inside the
  panel and not clipped. Rest the pointer on the Shell's output dot: the same, cut to 80 characters with "…". Select the Mesh: its
  "Mesh" section lists the triangle count, "Preview … mm", the meshing time and the memory. Pinned: `ImplicitDisplayTests`,
  `MeshNodeTests`. **Observed:** **Re-checked (2026-11-08):** macOS, packaged app from main `63e14402`: The Shell's Implicit section reads `shell(union(sphere(radius 20 mm), place(box(30 × 30 × 30 mm, corner radius 3 mm)), blend 4 mm, G2), inward 2 mm)` (the ", G2" is the continuity added since), wrapped inside the panel; its output dot's tooltip is the same, cut at 80 characters with "…" (PR #53). **Fails: selecting the Mesh shows no "Mesh" section**, only Export resolution, Preview resolution and the note, though the node shows 126 ms and the preview chip reads "Preview 0.203 mm", even after waiting. **Re-checked (2026-11-08, PR #55):** macOS, packaged app from main `365eb7ce`: **passes:** selecting the Mesh shows a second "Mesh" section under the settings: Triangles 198,168, Resolution "Preview 0.406 mm", Meshing time 0.01 s, Memory 3.8 MB. **Note:** the viewport's chip reads "Preview 0.203 mm" at the same time, so the section describes the node's own (first, coarser) pass, not the refined mesh on screen; the spec (§5.2) doesn't say which, so this is a polish question.
- [ ] **IM-3 The first pass and the refinement.** Wire the Output and look at the viewport: a rounded, smooth-shaded shell appears at
  once (no faceting, no black patches), a "Preview 0.78 mm"-style badge sits at the lower right with a spinner, and over the next second
  or two the surface gets finer, the badge number falling, until the spinner goes and the badge keeps its last number. Orbit while it
  refines: the view stays smooth. Pinned: `AppMeshPreviewTests`, `MeshBadgeWindowTests`; the feel is human-only. **Observed:**
- [ ] **IM-4 An edit stops the passes.** While the badge shows a spinner, drag the Sphere's radius slider: the old surface is replaced
  by the new one's first pass, never by a finished pass of the old shape arriving late, and the spinner restarts. A dragged radius feels
  live. Pinned: `anEditStopsThePassesForTheOldShapeAndStartsTheNewOne`; the feel is human-only. **Observed:**
- [ ] **IM-5 Blends and fields.** Set the Union's blend radius to 0: the join becomes sharp. Wire a Linear Gradient into the Shell's
  `thickness`: the wall thickens along Z and the Shell shows "“thickness” is below 0 in places; it is held at 0 there." when the
  gradient goes negative. Wire a Distance Field of the bracket (OCCT) through a Clamp into the Union's blend radius: it grades and the
  preview stays interactive. Pinned: `ImplicitCombineNodeTests`, `ImplicitShellOffsetNodeTests`. **Observed:**
- [ ] **IM-6 To Implicit and the bracket.** Build the slice's bracket and wire its solid into a To Implicit (tolerance 0.01), then a
  Shell (1.5, inward) and a Mesh into the Output. The bracket appears hollow with its fillets; the To Implicit inspector shows the bake
  time and memory; editing the Shell's thickness does not bake again (the preview follows within a fraction of a second). An open
  solid (a Loft of one open profile, if the build can make one) says "This solid isn't closed, so inside and outside are undefined."
  Pinned: `ToImplicitNodeTests`, `SignedDistanceMeshTests`. **Observed:**
- [ ] **IM-7 Isosurface.** Wire a Noise Field (scale 12) into an Isosurface (level 0.5, max slope 0.45) with a 60 mm Box as `bounds`
  and the Isosurface into a Mesh: a blobby solid fills the box. Lower max slope to 0.05: the node warns that the field can change by
  more than max slope and the preview shows holes, as the help text says. Pinned: `IsosurfaceNodeTests`. **Observed:**
- [ ] **IM-8 STEP refuses a mesh.** With the Output holding a mesh and named "Insole", File > Export STEP…: an alert reads
  "Output 'Insole' is a mesh; STEP needs solids. Export STL or 3MF, or convert it with Mesh to Solid." and no save panel appears.
  Pinned: `stepRefusesAMeshInTheSpecsWords`. **Observed:**
- [ ] **IM-9 The export sheet and STL.** Set the Mesh's export resolution to 0.2 and choose File > Export STL…: after the save panel a
  card in the middle of the window reads "Exporting “Insole”" with a bar that fills and a Cancel button (Escape too). Let it finish: the
  card goes, the file exists, and Quick Look or a slicer shows the shell at the right size in millimetres with no holes. Export again
  and press Cancel part way: the card says "Cancelling…", then goes, and no file is left. Pinned: `ExportMeshTests`,
  `ExportSheetWindowTests`; the look is human-only. **Observed:**
- [ ] **IM-10 The warnings summary.** Make the Union's blend radius a Linear Gradient (it goes below 0) and export an STL: after the
  file is written an alert reads "Exported with 1 warning" and lists "Union: “blend radius” is below 0 in places; it is held at 0
  there." Pinned: `warningsAreSummarisedAfterTheFile`. **Observed:**
- [ ] **IM-11 Too big for memory.** Set a Sphere's radius to 1,000 and the Mesh's export resolution to 0.01, then export an STL: the
  alert reads "This needs about N GB at 0.01 mm; coarsen to X mm or split the part." (N and X numbers, N above half this Mac's
  memory) and no file is written. Pinned: `aMeshTooBigForMemoryIsRefusedWithTheNodeThatSaysSo`. **Observed:**
- [ ] **IM-12 Files.** Save the document, quit, reopen it: the same graph, the same shape, the same badge. Open a file saved before
  this build (any earlier .mcgraph): it opens unchanged and the next save writes `"formatVersion" : 8`. Pinned: `ImplicitFileTests`,
  `ImplicitDocumentFileTests`. **Observed:**
- [ ] **IM-13 The GPU mesher shows no seams (7c-1g).** On the build above, watch the finished refinement and orbit it: smooth shading
  everywhere, no dark specks (a vertex without a normal), no cracks or doubled lines where bricks meet (a brick is 8 voxels, 6 mm at the
  first pass), no holes. Export an STL at 0.2 and open it in a slicer: no open or non-manifold edges. Export it again: the same triangle
  count and size (the order of triangles in the file may differ from run to run, which is expected). Also watch the Auto preview: it is
  capped (Errata D15) and stops before a pass estimated over about 2,000,000 triangles, so on a part like the benchmark sheet (about
  500,000 triangles in the first pass) it may stop after the first or second pass; check that it stops there, that the badge and the
  look are acceptable at that resolution, and that a fixed preview resolution (the Mesh node's) still goes finer. Pinned:
  `GPUMeshAgreementTests`, `MetalMeshingLimitsTests`, `PreviewScheduleTests`; the look is human-only. **Observed:**
- [ ] **IM-14 Cylindrical cells (7c-4).** Plan `2026-10-21-7c-4-conformal-mappings.md`, spec §3.5 and Errata D20. Build: a Cylinder (radius 20, height 40)
  into a TPMS (cell size 6, thickness 1) into a Mesh into an Output, then set the TPMS `mapping` to Cylindrical. The gyroid's cells wrap
  round the Z axis in rings: no two rings differ in size, the pattern meets itself with no seam where the angle wraps (the half-plane
  towards -X) and no jump in the cell size going round, the cells shrink towards the axis and are left solid within about 1 mm of it,
  and the node warns "The mapping is singular near the axis; cells there are left solid." and, with a stretch over 10, that the preview
  may be slow. Move `axis` to the XZ plane (the inspector's plane picker): the rings turn to wrap the Y axis. Switch the Strut Lattice and
  the Voronoi Lattice to Cylindrical: the struts and cell walls wrap too, the Voronoi cells meet across the cut. Set a graded cell size
  (a Linear Gradient through a Remap into `cell size`): the node warns that the cells may not meet where the angle wraps round, and a
  seam is visible at the cut. Only the active mapping's inputs show in the inspector. Pinned: `LatticeMappingTests`,
  `MappedLatticePropertyTests`, `GPUAgreementTests`, `LatticeMappingNodeTests`, `LatticeMappingInspectorTests`; the look is human-only.
  The canvas node shows `mapping`, `axis` and `centre` rows even when Straight (user decision U12); check that it still looks acceptable.
  **Observed:**
- [ ] **IM-15 Spherical cells (7c-4).** A Sphere (radius 20) into a TPMS set to Spherical about the origin: the cells wrap as a globe, with a
  whole number round the equator and a solid needle along Z (the polar axis) with the singular warning. Move `centre` to (5, 0, 0): the
  pattern moves with it. **Observed:**
- [ ] **IM-16 Face mapping on a cylinder and on a fillet (7c-4).** Build the slice's bracket, or a 40 × 40 × 10 block with its vertical edges
  filleted at 4 mm, into To Implicit, into a TPMS, and set the TPMS to Face. With nothing picked the node says "Pick a face for the mapping:
  use “Pick Face in View…” on the part the region was made from." Press Pick Face in View…: the viewport shows only the solid, the banner
  reads "Click a face of the part to map the lattice to it" with only Cancel, and a click on a fillet sets the mapping and ends the pick
  (Escape cancels it, leaving the graph as it was). The gyroid's cells follow the fillet's curve and keep their size going over the flat
  faces; the inspector reads "Picked". Do the same on a Circle extruded to a cylinder, picking its side: the cells wrap round the side in
  rings of the same size at every depth, solid within a millimetre or two of the axis, with the singular warning for the cylinder's axis.
  Undo (Cmd+Z) once returns the TPMS to its previous mapping and clears the face. Pinned: `FaceMappingOCCTTests`, `MapLatticeToFaceTests`,
  `LatticeFaceMappingNodeTests`, `FaceChartTests`; the look and the feel of the pick are human-only. **Observed:**
- [ ] **IM-17 Face mapping errors (7c-4).** Pick a face on a second, unrelated solid's To Implicit and then change the TPMS's region to the
  first: "The picked face isn't on the solid this region came from. Pick it again on that solid." Put a Place between To Implicit and the
  TPMS: "The region was moved after it left its solid…". Wire a Sphere (an implicit primitive) as the region: "Face mapping needs a region
  made from a solid with To Implicit…". Unite two To Implicit solids into the TPMS's region and press Pick Face in View…: only the first
  solid is shown (a known limit, plan 7c-4 user decision U8). Pinned: `LatticeFaceMappingNodeTests`. **Observed:**
- [ ] **IM-18 The mapping benchmark rows (7c-4).** On an idle Mac run `scripts/bench.sh ImplicitBench` and record rows i-9 (a gyroid wrapped
  round a 90 mm post, first preview pass), i-10c (the first evaluation of a Face-mapped lattice: To Implicit and the face's chart on OCCT)
  and i-10 (a thickness edit on it, chart cached) in `docs/verification/performance.md`. The proposed budgets are 1 s, 10 s and 250 ms;
  the plan's user decision U9 says whether they stand. **Observed:**

## Group IL — implicit lattices: TPMS, Strut Lattice and Voronoi Lattice (7c-2)

**Status: NOT RUN.** Plan `2026-10-14-7c-2-lattices.md`, spec `2026-10-13-implicit-lattices-design.md` §3.4. Run `swift run MetalCreatorApp` on a
Mac with a GPU. The tests pin the values (every surface, every strut cell, the Voronoi distances), the wall thickness, the lipschitz
constants on random pairs, the Metal-against-CPU agreement, the nodes, their warnings and the file; these check only what a real
window and a real GPU show. Build: a Box (40 × 40 × 40) into a TPMS node's `region`, the TPMS into a Mesh, the Mesh into an Output.

- [ ] **IL-0 The benchmark rows, first.** Before anything else, and before merging: on an idle Mac run `scripts/bench.sh ImplicitBench`
  (rows i-1 to i-4 on the gyroid sheet) and replace the lines in `docs/verification/performance.md`, keeping the load lines. The 19.6
  million triangles, about 3 GB and about 55 s are estimates scaled from the 1.0 mm run and 7c-1's noise sheet, against i-4's 60 s and
  4 GB. If peak memory goes over the budget, change `ImplicitBenchFixtures.cellSize` to 50 (U7's option b) and record the miss.
  **Observed:**
- [ ] **IL-1 The library.** The Implicit section lists TPMS, Strut Lattice and Voronoi Lattice after Isosurface. Pinned: `CatalogTests`,
  `OutputNodeTests`. **Observed:**
- [ ] **IL-2 A gyroid.** The viewport shows a gyroid sheet of 8 mm cells cut square by the box, one mm thick, smooth shaded, and the badge
  refines as for any implicit (IM-3). Segment the type through Schwarz P, Diamond, Neovius and Lidinoid and the form through Network: each
  looks like its surface, and a network at thickness 0 fills about half the box. Pinned: `TPMSLatticeTests`, `TPMSNodeTests`.
  **Observed:**
- [ ] **IL-3 Editing does not stall.** Drag the TPMS's `thickness` slider and `cell size` slider: the preview follows live (a number edit
  recompiles nothing). Pinned: `LatticeCompilerTests`; the feel is human-only. **Observed:**
- [ ] **IL-4 A skin.** Set `skin` to 1.5: the box keeps a solid 1.5 mm wall and the gyroid fills the inside. Swap the box for a Sphere
  (radius 20): the same, round. Pinned: `TPMSNodeTests`. **Observed:**
- [ ] **IL-5 Grading by a field.** Wire a Linear Gradient (length 40) through an Add (b 8) into `cell size`: the cells grow along Z and the
  pattern stretches smoothly; the preview stays interactive. Wire a Noise Field into `thickness`: the wall varies and the node warns
  that thickness is below 0 in places where the noise goes negative after a Remap to -0.5 ... 1. Pinned: `TPMSNodeTests`,
  `ImplicitSolidPropertyTests`. **Observed:**
- [ ] **IL-6 Struts.** A Strut Lattice in the same box shows cubic struts of radius 0.6; step the `cell` control through BCC, FCC, Octet,
  Kelvin and Diamond: each is a recognisable truss. Set `node blend` to 1.5: the joints round. Set it to 3: the node says the blend
  can be at most a quarter of the smallest cell (2 mm). Set `cell size` to 2 and `strut radius` to 2: "Struts are thicker than the cells;
  the lattice is solid." Pinned: `StrutLatticeTests`, `StrutLatticeNodeTests`. **Observed:**
- [ ] **IL-7 Voronoi.** A Voronoi Lattice with `count` 100 shows the cell edges as struts 0.8 mm across; Foam shows closed cell walls. Change
  `seed`: the seeds move. Wire a Linear Gradient (length 40) into `density`: the seeds crowd towards +Z, and the -Z half, where the gradient is
  below 0, has none, so it is a solid slab and the node warns "The seeds leave gaps in the region; the lattice is solid there." (U5; the
  radius comes from `count`). Wire a Grid Points list into
  `seeds`: `count` is ignored and the cells follow the grid. Pinned: `VoronoiLatticeTests`, `VoronoiLatticeNodeTests`,
  `VoronoiSeedSourceTests`. **Observed:**
- [ ] **IL-8 Warnings.** Set the TPMS `cell size` to 0.5 in the 40 mm box: it warns "Cells are smaller than the preview resolution; the
  preview may look solid." Set `thickness` to 0.1: "Walls are thinner than the preview resolution; the preview may show gaps." With
  no region wired: "Connect a region to fill." Pinned: `TPMSNodeTests`. **Observed:**
- [ ] **IL-8a Cell stretch.** On the TPMS and on the Strut Lattice set `cell stretch` to (2, 1, 1): the cells are twice as long on X and
  the same on Y and Z (the cell size is unchanged). Set a 0 on any axis: the node says “cell stretch” must be greater than 0 on every
  axis. Pinned: `TPMSNodeTests`, `StrutLatticeNodeTests`. **Observed:**
- [ ] **IL-8b Voronoi Struts are uniform.** A Voronoi Lattice in Struts form shows struts of one thickness along every cell edge, with no gaps
  and none of the thin foam-like walls (they are built from d3 - d1). Pinned: `VoronoiLatticeTests`. **Observed:**
- [ ] **IL-8c Solid where there are no seeds.** Wire a density field that falls to 0 over part of the box: that region is solid, not empty,
  and the node warns "The seeds leave gaps in the region; the lattice is solid there." Pinned: `VoronoiLatticeNodeTests`. **Observed:**
- [ ] **IL-9 A slicer.** Export an STL of the gyroid at 0.2 mm (IM-9): the part opens in a slicer, the sheet is the thickness set, and no
  hole or non-manifold edge is reported. **Observed:**
- [ ] **IL-10 The blended skin join (7c-3f).** In the IL-4 part (skin 1.5) the TPMS inspector shows `blend`, 1 mm on a new node. Orbit to where the gyroid sheet meets the skin's inner face: the join is smooth, a small fillet with no sharp crease or sliver, where `blend` 0 shows the old sharp crease. Drag `blend` from 0 to 3: the fillet grows live and the preview stays responsive. Do the same on a Strut Lattice (its `node blend` rounds the struts' joints, `blend` the skin's) and a Voronoi Lattice. With `skin` 0 `blend` changes nothing. Open a graph saved before 7c-3f that has a lattice with a skin: it looks as it did (its `blend` reads 0). Pinned: `LatticeSkinBlendTests`; the look is human-only. **Observed:**

## Group MT — mesh tools, 3MF, the streamed export and the Section (7c-3)

**Status: NOT RUN.** Plan `2026-10-14-7c-3-mesh-tools.md`, spec `2026-10-13-implicit-lattices-design.md` §3.6, §4.5 to §4.7, §5 and Errata D12.
Run `swift run MetalCreatorApp` on a Mac with a GPU, a slicer (PrusaSlicer, Bambu Studio or Cura) and FreeCAD. The tests pin the maths, the
meshes, the files and the model state; these check what a real window, a real GPU and real programs show. Build: the IM group's part (a
Sphere, radius 20, with a smaller Sphere, radius 8, cut from it by a Subtract, into a Mesh at export resolution 0.2, into an Output
named "Insole").

- [ ] **MT-1 Decimate.** Wire a Decimate (tolerance 0.01) between the Mesh and the Output. The inspector reads "Decimated: N → M
  triangles" with M well under N, the shape looks the same (no flat patches or dents on the curved wall at 0.01), and raising the
  tolerance to 0.5 makes the wall visibly faceted. Pinned: `DecimateNodeTests`, `MeshDecimatorTests`; the look is human-only. **Observed:**
- [ ] **MT-2 The check highlights.** Wire a Check Trapped Volumes after the Mesh: the cavity's wall turns the theme's warning colour (try
  Alucard and Nord too), the node shows the warning "1 enclosed void can't drain.", and on the preview it ends with "(approximate:
  preview resolution)". Replace the cavity by a 0.2 mm shell and wire a Check Thin Walls (0.4): the whole thin wall is highlighted and
  the warning reads "Walls thinner than 0.4 mm in 1 place (thinnest 0.2 mm)." Pinned: `CheckTrappedVolumesNodeTests`,
  `CheckThinWallsNodeTests`, `ViewportClipRenderTests` (the colour on Dracula). **Observed:**
- [ ] **MT-3 Drain Holes.** Wire a Drain Holes (Automatic, diameter 2) between the Subtract and the Mesh: the trapped-volumes warning
  goes, a round hole runs from the cavity's lowest point straight down to the outside, and At Points with a Vector node at (0, 0, -4)
  drills one hole from there. Pinned: `DrainHolesNodeTests`, `DrainHolesTests`. **Observed:**
- [ ] **MT-4 The Cut view.** Replaced by the Section (part A of the section analysis): see group SA-A. **Observed:**
- [ ] **MT-5 3MF in a slicer.** File > Export 3MF… on the Insole: the sheet appears and finishes, and
  the file opens in a slicer as one object named "Insole", in millimetres (20 mm radius means 40 mm across), with no repair prompt. Add a
  second Output with another part: the slicer lists two objects, each with its Output's name. Pinned: `ExportStreamedTests`,
  `ThreeMFWriterTests`. The top bar's Export menu has no 3MF entry (decision 9). **Observed:**
- [ ] **MT-6 The streamed export.** Wire a very fine Mesh (export resolution 0.05, a 60 mm part) and export 3MF or STL while watching
  Activity Monitor: memory stays far below the size of the file, the bar fills steadily, and Cancel part way leaves no file and no
  hidden ".partial" file beside it. Pinned: `cancelStopsTheExportAndLeavesNoFile`, `aCancelledExportLeavesNothingInTheFolder`;
  the memory is human-only until `ImplicitBench` i-4 is run on an idle Mac. A 3MF whose XML passes 4 GB is written as Zip64 (`ImplicitBench` i-4z
  pins the format with the system's `unzip -t`); if you can make one, a slicer should open it. **Observed:**
- [ ] **MT-7 Decimate and the checks in an export.** With a Decimate after the Mesh, export 3MF and open it in the slicer: the part
  has fewer triangles than without, no cracks along the lines where the export's windows meet (look for them across the part, in
  the slicer's x-ray or error view). A check in the graph shows its warning in the export summary ("Exported with 1 warning"). Pinned:
  `decimatingEachWindowKeepsTheWholeClosedAndTheShapeWithinTheTolerance`, `aCheckWarningReachesTheSummary`. **Observed:**
- [ ] **MT-8 Mesh to Solid.** Wire a Decimate (tolerance 0.05) then a Mesh to Solid into the Output: the part shows faceted, File >
  Export STEP… works and the STEP opens in FreeCAD as one solid with the same volume as the mesh. With the Mesh at a fine resolution and
  no Decimate the node says "Mesh has N triangles; Mesh to Solid takes at most 100,000. Decimate it first, or raise the Mesh node's preview resolution (its export resolution when exporting)."
  Pinned: `MeshToSolidTests`, `MeshToSolidNodeTests`. **Observed:**
- [ ] **MT-9 The lightweight bracket.** The slice's bracket into a To Implicit, a TPMS (Gyroid, Sheet, skin 1.5,
  thickness graded by a Distance Field), Drain Holes, Mesh (0.3), the two checks and an Output: export 3MF and open it in the slicer:
  a lattice bracket with a solid skin, drain holes in the bottom, and no warnings in the summary (7c-3f: 0 voids and 0 thin places, at the TPMS's default `blend`). Pinned:
  `LightweightBracketAcceptanceTests`. **Observed:**

## Group XP2 — OpenCascade, packaging and documents on Linux and Windows (xp-2)

**Status: NOT RUN.** Plan `2026-10-21-xp-2-occt-linux-windows.md`; spec `docs/superpowers/specs/2026-10-13-cross-platform-design.md` §3 and
§5 (XP-G5). CI proves the suite (twelve "Test run with" lines), the app's `--self-test` (OpenCascade builds, measures, meshes and
exports a cube) and, for the tarball and the AppImage, a run in a clean Ubuntu (the AppImage with `--appimage-extract-and-run`, no FUSE); these checks are what needs a desktop.

- [ ] **XP-16 Linux tarball, file type, icon and window grouping.** Since the 2026-10-30 VM finding the package bundles a desktop SDL (X11 and Wayland, XP-G33;
  `scripts/check-bundled-sdl.sh` gates the package): the window must open on a real desktop session, on X11 and on Wayland. Unpack `MetalCreator-<version>-linux-<arch>.tar.gz` on a desktop (GNOME and KDE), run
  `./install.sh`, then double-click a `.mcgraph` file in the file manager: MetalCreator opens with that file; with it running, double-click
  a second one: no second window, the running one opens it. Select two `.mcgraph` files and Open With MetalCreator: the last one is
  open. `./MetalCreator --self-test` prints `ok` for the kernel and both exports. Then start MetalCreator from the application grid (not
  from a terminal), on GNOME (Wayland) and in an X11 session (GNOME on Xorg, or KDE): the window must group under the "MetalCreator"
  entry with the placeholder icon (a light square on dark grey), not under a generic icon or the executable's name. The window's
  application id is `com.metalcreator.MetalCreator`: MetalUI sets SDL's `SDL_APP_ID` from the id `launchingSingleInstance` is given
  (MetalUI master `b39d68d6`, gap XP-G13, fixed) and the entry's `StartupWMClass` names the same id. This is MetalUI's own check AP1
  for MetalCreator's entry; if the icon or grouping is wrong, start once with `SDL_APP_ID=com.metalcreator.MetalCreator ./MetalCreator`
  and report both results to MetalUI. `./install.sh --remove` takes the entry, the type and the icon away. **Observed:**
- [ ] **XP-17 Windows zip and file type.** Unzip `MetalCreator-<version>-windows-x64.zip` on a machine with no Swift, SDL or vcpkg,
  run `MetalCreator.exe --self-test` (all `ok`), double-click or run `register-mcgraph.cmd` (it runs the .ps1 past Windows 11's default execution policy; run on its own the .ps1 is blocked), double-click a `.mcgraph` in Explorer: it opens;
  double-click a second: the running instance opens it. Windows warns about an unsigned download (spec section 6). **Observed:**
- [ ] **XP-18 Geometry.** On Linux and on Windows, open the §7.2 bracket, `docs/examples/bracket-7.2.mcgraph` (saved by the Mac app's own save path, format 10; `BracketExampleTests` regenerates it with `MC_WRITE_EXAMPLES=1`): every node evaluates (no
  "Geometry isn't available" badge), Mesh to Solid works on a meshed solid, and Export STEP writes a file that opens in a CAD viewer.
  Pinned: the OCCT conformance suite, `AppAcceptanceTests` and `BracketExampleTests` (the file opens and makes the code-built bracket's part) on Linux (CI) and Windows (CI). **Observed:**
- [ ] **XP-19 Linux AppImage.** Its `lib/libSDL3.so.0` is the same desktop SDL (XP-G33, the 2026-10-30 VM finding), so the window opens on a desktop. Copy `MetalCreator-<version>-linux-<arch>.AppImage` to a desktop with FUSE (GNOME and KDE), `chmod +x`
  it and double-click it (or run it): the window opens with the icon and grouping XP-16 describes (an integration tool such as
  AppImageLauncher may offer to add it to the menu: accept once and check the entry it makes). `./MetalCreator-….AppImage
  --appimage-extract-and-run --self-test` prints `ok` for the kernel, both exports and the shaders. `./MetalCreator-….AppImage
  path/to/part.mcgraph` opens that file. The AppImage does not register the `.mcgraph` type itself (plan decision 2): register it with
  the three commands in `docs/packaging.md` ("Linux: an AppImage") or through the integration tool, then double-click a `.mcgraph`: it
  opens, and a second double-click goes to the running instance. **Observed:**

## Group XP3 — the 3D viewport on SDL GPU, Linux and Windows (xp-3)

**Status: NOT RUN.** Plan `2026-10-21-xp-3-sdl-gpu-viewport.md`; spec `docs/superpowers/specs/2026-10-13-cross-platform-design.md` §4 and
erratum E7. CI renders and picks on Mesa's lavapipe (Linux) and Direct3D 12's WARP (Windows), and the packages' self-tests find the
compiled shaders; these checks are what a real GPU, a real pointer and a person's eye show. Linux: build as for group XP after
`swift build` with shadercross (the plugin compiles the shaders; or use the tarball or AppImage); Windows: the zip.

- [ ] **XP-20 The 3D view draws (Linux and Windows).** On a real desktop GPU (Linux: Vulkan on Mesa or the vendor driver; Windows 11:
  Direct3D 12) the area behind the panels is the theme's gradient with the ground grid fading into the distance, not a card. The §7.2
  bracket (OpenCascade, xp-2) and a Mesh node (a TPMS lattice) show as shaded surfaces with their edges per the View menu's shading, and a
  theme change in the theme editor recolours the gradient, the shading, the grid and the edges. The look is the macOS one: compare with a
  Mac. **Pinned:** `SDLRenderTests` (lavapipe and WARP). **Observed:**
- [ ] **XP-21 Orbit, pan and zoom.** Right-drag orbits, middle-drag and ⇧-drag pan, the wheel and a pinch zoom about the pointer, F frames
  the part, with no tearing, no stale pixels after a resize or a move to a monitor of another scale, and a frame rate you cannot tell from
  the Mac's. MSAA edges are smooth on a scale-2 display. **Pinned:** the model's tests; the feel is the check. **Observed:**
- [ ] **XP-22 Hover and click on the SDL picker.** The face under the pointer tints cyan as it moves; it does not flicker to nothing while you
  orbit and stop (a hover may show the old face for a frame or two after the camera stops, never a stall). A click right after an orbit
  selects the face under the pointer, never empty space and never the face the old camera showed (it renders the ID
  pass of its own view and waits for the GPU), and an Edges by Tag pick made that way names the edge you clicked. In a sketch, clicks on the plane still place
  points. **Until xp-3 task 10 lands** the top-left 96 × 96 points are the scene's, not a cube: hovering there picks the face under it,
  clicking there selects it and does not turn the camera. **Pinned:** `ViewportBackendTests`, `SDLPickerTests`. **Observed:**
- [ ] **XP-23 The widgets (after xp-3 task 10).** The view cube at the top left shows TOP, BOTTOM, FRONT, BACK, LEFT and RIGHT on its faces, upright
  and readable at a slant, the hovered region cyan and the active one cyan; clicking a face, an edge or a corner turns the camera; the triad at the
  bottom left follows the orbit with X red, Y green and Z blue. **Pinned:** `SDLWidgetTests`. **Observed:**
- [ ] **XP-24 Ghosts, the field tint, the slice and the Section.** A ghosted node's preview is one even, dimmed layer (no back faces showing
  through, after task 11); a Field node's tint colours the surface by the ramp; a slice is a translucent quad coloured by the field (after
  task 12); the Section removes one side of a part and shows the inside of its far wall darkened (SA-A); a check's warning faces take the theme's
  warning colour. **Pinned:** `SDLRenderTests` (ghosts), `SDLFieldGuideClipTests`, `SDLSliceTests`. **Observed:**
- [ ] **XP-25 A shipped app finds its shaders.** Unpack the tarball (and run the AppImage, and unzip the zip on Windows) in a folder away from
  any checkout: the viewport draws (its shaders are `MetalUIAppShaders` beside the executable), and `--self-test` says MetalUI's SDL
  shaders and the viewport's were found. Moving the unpacked folder elsewhere keeps both working. **Pinned:** the clean-Ubuntu checks of
  `scripts/linux-test.sh package` and the zip's self-test in `scripts/package-windows.ps1`. **Observed:**
- [ ] **XP-26 macOS cube labels are unchanged.** On a Mac the view cube's six face names look as they did before xp-3: the same weight (semibold),
  size and position, upright and readable at a slant. They are now rasterized through MetalUI's `CoreTextTextSystem` instead of a direct
  `CTLineDraw`, so antialiasing may differ by a hair; anything more (a different weight, size or font) is a bug in
  `CubeLabelAtlas.rasterize(using:)`. **Pinned:** `CubeLabelTests`, `OffscreenRenderTests.theFrontLabelIsPaintedOnTheFrontFace`. **Observed:**

## Group XPC — implicit evaluation and meshing on SDL GPU, Linux and Windows (xp-c)

**Status: NOT RUN.** Specs: cross-platform E8, implicit D21. CI holds the engine to the CPU on
lavapipe and WARP, compiling at run time; these checks are a real GPU, a person's eye and a stopwatch.

- [ ] **XP-27 Lattice previews on a desktop GPU (Linux and Windows).** A graph with a TPMS node filling a 100 mm cube and a Mesh node: the badge says
  "Vulkan" (Linux) or "Direct3D 12" (Windows); the very first preview, which compiles the shape's kernels, appears within about 2 s (x-4, proposed); a
  thickness drag re-meshes within about a tenth of a second a pass (i-2) and never pauses to compile; a new shape (switch the TPMS type) pauses once,
  then not again. The surface looks as on a Mac. For numbers, `METALCREATOR_BENCH=1 swift test -c release --no-parallel --filter "ImplicitBenchHLSL|ImplicitBench/(theFirstPreview|aThicknessEdit)"`
  on that machine, into `docs/verification/performance.md`. **Pinned:** `GPUAgreementTests`, `GPUMeshAgreementTests`, `HLSLRuntimeCompileTests`. **Observed:**
- [ ] **XP-28 The same export twice.** Export the Mesh as STL twice, and as 3MF twice: `cmp a.stl b.stl` (Linux), `fc /b a.stl b.stl` (Windows) say
  identical, as on a Mac. **Pinned:** `StreamingMesherGPUTests.exportingTheSameSolidTwiceGivesTheSameBytes`. **Observed:**
- [ ] **XP-29 A package without its compiler.** Unpack the tarball (or the zip), move
  `lib/libSDL3_shadercross.so.0` (or `SDL3_shadercross.dll` beside the `.exe`) out, and launch it away from any checkout, with no
  `METALUI_SHADERCROSS_LIB` set: the app runs, a Mesh node meshes, its badge says "Running on the CPU"; `--self-test` fails at "implicit compiler"
  naming the paths tried. Put it back: "Vulkan" (or "Direct3D 12") after a relaunch. On Windows, also move only `dxil.dll` out and relaunch: does a Mesh
  node still mesh on the GPU? (MetalUI RC1; we ship it either way.) **Pinned:** `HLSLRuntimeCompileTests.aMissingCompilerLibraryIsBrokenAndNamesWhatItTried`, task 12's package checks,
  `linux-test.sh package`'s and `package-windows.ps1`'s without-the-compiler arms. **Observed:**
- [ ] **XP-30 The packages find their compiler on a real desktop (MetalUI RC2).** On a Linux desktop with a GPU and no SDL_shadercross installed, no
  `LD_LIBRARY_PATH` and no `METALUI_SHADERCROSS_LIB`: unpack the tarball anywhere and run `./MetalCreator --self-test` (the "implicit compiler" line names
  `libSDL3_shadercross.so.0` and a driver other than "none"), then `LD_DEBUG=libs ./MetalCreator --self-test 2>&1 | grep dxcompiler` shows the package's
  own `lib/`; the same for the AppImage (double-clicked, with FUSE), its `usr/metalcreator/lib`. **Pinned:** `linux-test.sh package`'s clean-Ubuntu
  checks (no GPU there). **Observed:**

## Group TIE — cable ties (wire bundling)

**Status: PENDING.** Plan `2026-10-26-cable-ties.md`, spec `2026-10-26-cable-ties-design.md`. The tests pin the model, the
file, the geometry, the gestures and the spring; these check the look and the feel in a real window. Run
`swift run MetalCreatorApp` on a saved bracket with a busy graph, docked at the bottom; TIE-5 docks left.

- [ ] **TIE-1 Slack and settling.** Drag a node with several wires about, fast and slow: its wires bow behind the motion like
  cables, their ends stay on the sockets with no lag, and when you stop they pull taut, settled to the eye in about a third of a
  second, with no wobble at rest. Drag a tie: the wires on both sides bow. If it feels too floppy or too stiff, note which;
  `WireSpring`'s constants are the knobs. **Pinned:** `WireSpringTests`, `EditorWireMotionTests`. **Observed:**
- [ ] **TIE-2 The band's look.** Tie three wires: the band is a small rounded bar across the wires, visible but quiet, in Dracula
  and in Alucard (View ▸ Theme). Select it: it takes the selection colour. Select a wire: it draws wider in the selection
  colour. The band sits over the wires and under nodes and notes. **Pinned:** `TieRenderTests`. **Observed:**
- [ ] **TIE-3 ⌘⇧T end to end.** Click a wire, ⇧-click two more, press ⌘⇧T: a tie appears where you clicked (between the clicks)
  and is the only thing selected. The Edit menu says "Undo Tie Wires". ⌥-drag a box across two other wires and press ⌘⇧T: a tie
  where the box crossed them. Click a tie, ⇧-click a wire, ⌘⇧T: the wire joins ("Undo Add to Tie"). With one wire selected,
  ⌘⇧T says why nothing happened. Drag the tie ("Undo Move Tie"), press an arrow, Delete it ("Undo Remove Tie"), ⌘Z, and ⌥-click
  one wire on the band ("Undo Untie Wire"). Delete a node a tied wire comes from: the wire leaves the tie, and ⌘Z puts it back.
  **Pinned:** `TieKeyTests`, `TieEditingTests`. **Observed:**
- [ ] **TIE-4 Reduce Motion.** Turn on System Settings ▸ Accessibility ▸ Display ▸ Reduce motion and drag a node: the wires
  stay taut throughout. Turn it off again: they bow. **Pinned:** `EditorWireMotionTests.withReduceMotionOnNoSlackIsEverMade`,
  `WireMotionWindowTests`. **Observed:**
- [ ] **TIE-5 The vertical dock.** Dock the panel left: ties sit at the transpose, their bands run across the wires (now
  vertical), lanes are side by side left to right, and clicks, ⌥-boxes, ⌘⇧T and drags work as at the bottom. **Pinned:**
  `inTheVerticalFlowLanesSpreadAcrossXInEndpointOrder`, `theLeftDockHitsTheTransposedRoute`,
  `inTheLeftDockTheTieGoesToTheStoredCentre`. **Observed:**
- [ ] **TIE-6 A busy tie.** Tie about twenty wires into one bundle and drag it about quickly: the canvas stays smooth (no
  visible stutter), and once it stops the canvas is idle again (Activity Monitor shows the app's CPU dropping back).
  **Observed:**
- [ ] **TIE-7 Save and reopen.** Make two ties (one inside a group), save, close and reopen: every tie is where it was, holding
  the same wires. Group the nodes of a tie: it goes inside; Ungroup: it comes back out. **Pinned:** `TieFileTests`,
  `TieGroupTests`. **Observed:**
- [ ] **TIE-8 Linux and Windows.** On a Linux or Windows build, Ctrl+Shift+T ties and Alt-drag box-selects wires.
  **Observed:**

## Group DIM — driving dimensions (DIM-1 to DIM-4)

**Status: PENDING.** Plans `2026-10-27-dim-overview.md`, `2026-10-27-dim-1-foundation.md`, `2026-10-27-dim-2-sketch.md`,
`2026-10-27-dim-3-model.md`, `2026-10-27-dim-4-model-tool.md`; spec `2026-10-27-driving-dimensions-design.md`. The tests pin the
model, the geometry, the file, the gestures and the tool; these check the look and the feel in a real window. Run
`swift run MetalCreatorApp` and build the sketched bracket: a plate (a rectangle sketch, 100 × 60, extruded), a second sketch on its
top face with two holes of diameter 8 sixty apart (the second made equal to the first), extruded as a cut. Open the view with
the Output selected so the part is shown.

- [ ] **DIM-1 The ANSI look.** Look at the sketch dimensions and the model dimensions: arrows are filled and three times as long as
  wide, the text is horizontal and breaks its dimension line, extension lines start with a gap from the part and overshoot the
  line, every line is thin, notation reads Ø for a diameter, R for a radius and 2X for a pair; millimetres read "60", inches
  read ".50" (no leading zero). Compare with an ASME Y14.5 drawing. **Pinned:** `LinearDimensionLayoutTests`,
  `RadialDimensionLayoutTests`, `AngularDimensionLayoutTests`, `DimensionTextTests`, `DimensionRenderTests`,
  `SketchDimensionDrawingTests`, `UnitTextTests`. **Observed:**
- [ ] **DIM-2 Sketch dimensions.** In the sketch editor press D: the tool box shows on placement. Picking two points then moving
  the pointer chooses horizontal, vertical or aligned as the pointer sits; right-click a dimension for Radius/Diameter and
  Driving/Reference; dimension centre to centre and edge to edge of two circles; make two circles equal: "2X Ø8" shows; add a
  dimension that over-defines the sketch: it reads "(70)" as a reference. **Pinned:** `SketchNewDimensionTests`,
  `NewDimensionKindTests`, `SketchDimensionDrawingKindTests`, `SketchDimensionsShownTests`, `MeasuredDimensionAddTests`.
  **Observed:**
- [ ] **DIM-3 Contextual and pinned.** Click the hole pattern: "60" and "2X Ø8" appear; click empty space: they go. Pin the plate's
  length: it stays while you work on the holes, with its pin mark. From the default views no two labels overlap; a dimension
  seen edge-on is hidden. **Pinned:** `FeatureDimensionsShownTests`, `DimensionPinMenuTests`, `DimensionPinTests`,
  `DimensionDeclutterTests`, `DimensionVisibilityTests`, `BracketDimensionOverlapTests`. **Observed:**
- [ ] **DIM-4 No jump.** Double-click "60" and type 70: nothing moves while typing. Return: the holes are 70 apart, the Edit menu
  said one "Undo Change Dimension", nothing else moved, the camera stayed. Esc, and a click elsewhere, change nothing. A value that
  flips the sketch and a value that fails are refused in the box. (The double-click needs the click count of MetalUI gap DIM-a,
  adopted, so this runs.) **Pinned:** `FeatureValueBoxTests`, `FeatureValueBoxFlipTests`, `DimensionValueBoxWindowTests`,
  `DimensionDoubleClickWindowTests`, `DimensionAcceptanceTests`. **Observed:**
- [ ] **DIM-5 Inches.** View ▸ Units ▸ Inches: all dimension texts are in inches; typing "2.75" and "70 mm" are both accepted; the
  precision menu changes the decimals; a new document remembers inches. **Pinned:** `DocumentUnitsTests`, `UnitParsingTests`,
  `AppUnitsTests`. **Observed:**
- [ ] **DIM-6 The model dimension tool.** Hover the view and press D (a banner shows the tool). Click two hole rims of the sketched
  plate: a dimension is added at its measured value (nothing moves) and its box opens. Click two edges that come from different
  features: the chip "These come from different features: a measurement tool is planned" shows. A pair that would over-define the
  sketch adds a grey reference. D while typing in a panel field types a D. D in sketch mode is the sketch's dimension tool. The
  face menu's Dimension starts the tool too. Edit shows "Undo Add Dimension". **Pinned:** `ModelDimensionToolTests`,
  `ModelDimensionTraceTests`, `ModelDimensionKeyWindowTests`, `ModelDimensionKindTests`, `ContextMenuDimensionTests`,
  `SketchTraceTests`. **Observed:**
- [ ] **DIM-7 Files.** Save with inches, a pinned dimension and a placed sketch dimension; reopen: all three are back. An older
  file opens in millimetres with nothing pinned. **Pinned:** `DocumentUnitsFileTests`, `DimensionCodingTests`,
  `DimensionPinRemapTests`. **Observed:**
- [ ] **DIM-8 Linux and Windows.** DIM-1, DIM-3, DIM-4 and DIM-6 on a Linux or Windows build (SDL viewport). **Observed:**

## Group SA-A — Section, placement (section part A)

- [x] **SA-A-1 Toggle.** The top bar's "Section" toggle (macOS, Linux and Windows) cuts the near half of the part away with a handle on the
  plane; switching it off restores the part. View ▸ Show Section / Hide Section does the same. In part A the cut face is still the far wall
  darkened (part B replaces it with a cap), which is what XP-24 looks at. **Pinned:** `SectionGeometryTests`,
  `SectionModelTests`. **Observed:** macOS, packaged app, first pass: as described.
- [x] **SA-A-2 Drag.** Dragging the handle slides the plane through the part; the range spans the part. **Observed:** macOS, packaged app, first pass: as described.
- [x] **SA-A-3 Typed offset.** In the Section panel, type an offset in mm and, with the document in inches, in inches: the plane moves
  there, also beyond the part's range (the handle stretches). **Observed:** macOS, packaged app, first pass: as described.
- [x] **SA-A-4 Flip.** Flip (the panel and View ▸ Flip Section) keeps the plane and cuts the other side. **Observed:** macOS, packaged app, first pass: as described.
- [x] **SA-A-5 Section from Face.** Right-click a flat face > Section from Face: the plane lies on the face, the cut removes the outside
  and a positive offset goes into the material. Edit the part (move or resize it): the plane follows the face. **Observed:** macOS, packaged app: Plate top: plane on the face, offset 3 goes into the material, Wall 6 to 12 and the plane follows.
- [ ] **SA-A-6 A deleted face.** Delete the face's feature: the panel says the face is gone and the section keeps its last plane. **Observed:**
- [x] **SA-A-7 Save and reopen.** Save with a section on, reopen: the plane, offset and side are back. An older file opens with no section. **Observed:** macOS, packaged app: Face plane, offset 3 and side came back; a file without one opens with none.
- [x] **SA-A-8 Sketch mode.** Entering a sketch hides the section; leaving brings it back. **Observed:** macOS, packaged app: Hidden in the sketch, back after Finish.
- [x] **SA-A-9 Panel placement.** The Section panel sits left of the theme editor when both are open and never covers it. **Observed (2026-11-07):** macOS, packaged app from main `d821472`: with the Section open, View ▸ Theme ▸ Edit Themes… opens the theme editor at the top right and the Section panel moves to its left, covering nothing.

## Group SA-B — Section, the cap (section part B)

- [x] **SA-B-1 Bracket cap.** Open the §7.2 bracket, switch the Section on and put the plane on XY through the plate: the cut face is
  filled with the theme's section colour and hatched with 45-degree stripes (plane-space, so they stay on the part when you orbit and
  pan), the outline crisp in the edge colour. **Pinned:** `SectionCapModelTests`, `SDLSectionTests`. **Observed:** macOS, packaged app, first pass: as described.
- [x] **SA-B-2 Two bodies.** With two touching bodies (a Union is one body; use two Output nodes), the section hatches them at different
  angles (45 and 135 degrees). **Observed (2026-11-07):** macOS, packaged app from main `d821472`: a 30 × 20 × 10 mm box under a 20 × 14 × 8 mm box on it, each on its own Output, cut on YZ: the two caps are hatched at different angles (one rising to the right, one falling).
- [ ] **SA-B-3 Section from Face.** Right-click a flat face > Section from Face with the offset at 0: the face shows as a cap, no
  coplanar flicker. **Observed:** macOS, packaged app: The face shows as a cap at offset 0, in a still view; flicker while orbiting not checked.
- [ ] **SA-B-4 Fast drag.** Drag the handle quickly through the part: the view never stutters; the cap may lag and catches up when you stop.
  Also drag a refined lattice part for several seconds and confirm the cap settles within about a second of release. The hatch
  re-spaces while you zoom (by design) and may show moire at grazing angles. **Observed:**
- [ ] **SA-B-5 Lattice.** A TPMS or strut lattice part: the cut cells are capped and hatched (the cap is cut from the preview mesh and
  follows it as the finer passes land). Dragging stays smooth (`sa-2` is about 2 ms and `sa-2b` 5 ms on a 100 mm sheet once the mesh is welded). **Observed (2026-11-07):** macOS, packaged app from main `d821472`: a Strut Lattice (cubic, 12 mm cells, 1.5 mm skin) in a 24 mm box, cut on XY at 4 mm: the skin's walls and the cut vertical strut are capped and hatched. Smoothness while dragging not judged.
- [x] **SA-B-6 Clicking the cap.** A click on the cap selects nothing and opens no face menu (it does not pick the face behind it).
  **Observed:** macOS, packaged app, first pass: as described.
- [x] **SA-B-7 Themes.** Switch to Alucard, then Nord: the cap's fill, hatch and edge follow the theme (and appear in the theme editor's
  Section group). **Observed:** macOS, packaged app, first pass: as described.
- [ ] **SA-B-8 Linux and Windows.** The same on Linux and Windows (the SDL GPU renderer, XP note): the cap, hatch, outline and the
  click behaviour match macOS. **Observed:**
- [x] **SA-B-9 Sketch mode.** Entering a sketch hides the section and its cap; leaving brings both back. **Observed:** macOS, packaged app: Hidden in the sketch, back after Finish.
- [ ] **SA-B-10 No shimmer.** Orbit and zoom a capped part slowly: the hatch has no shimmer or crawling at its edges (it is antialiased). **Observed:**
- [x] **SA-B-11 During a pick.** Starting an Edges by Tag pick leaves the section and its cap as they were, and moving the section during the pick still moves it. **Observed (2026-11-07):** macOS, packaged app from main `d821472`: with the Section on XY at 5 mm and Preview on the Edges by Tag node, Pick edges in view… leaves the section and its cap as they were; typing 8 into Offset during the pick moves the section and the cap. The Section panel overlaps the pick bar, cutting its Done button to "Don".

## Group ME-A — Measure, the tool (measure part A)

- [ ] **ME-A-1 Start and end.** Press M over the viewport, click the top bar's Measure toggle, or choose View > Measure: Measure starts and
  its panel appears under the Section panel. Esc, the panel's Done, the toggle or M again ends it and the panel goes. **Observed:**
- [ ] **ME-A-2 Hover.** Hover an edge: it is drawn over the model in the hover colour. Move within 10 points of one of its ends: the corner
  shows as a point and snaps. A full circle offers its centre instead of an end. Faces keep the viewport's own face hover. **Observed:**
- [x] **ME-A-3 A hole.** Click a hole's edge or wall: Radius and Diameter show in the panel and the view draws the diameter (the reference
  dimension colour), "Ø" for a full circle. **Observed:** macOS, packaged app, first pass: as described.
- [ ] **ME-A-4 Wall thickness.** Click the two opposite faces of a box: the distance is exact (a 5 mm plate reads 5 mm) and is drawn between
  the witness points. **Observed:**
- [ ] **ME-A-5 Corner to face.** Pick a corner, then a face: the shortest distance to the face is shown and drawn. **Observed:**
- [ ] **ME-A-6 Angle.** Pick a chamfer face, then its neighbouring face: the angle shows in 0 to 90 degrees and is drawn between the arms. **Observed:**
- [ ] **ME-A-7 Two parts.** With two separate parts, pick a face of each: the distance between them is the shortest one (zero if they touch). **Observed:**
- [ ] **ME-A-8 Picking rules.** Clicking a picked element removes it; a third pick starts a new measurement holding only that pick; a click on
  empty space clears it. A click on a ghost, a guide or a mesh item does nothing. **Observed:**
- [ ] **ME-A-9 Nodes and handles.** A click in Measure never selects a node. A handle still drags (the Section's, a node's). **Observed:**
- [ ] **ME-A-10 Face menu.** Right-click a flat face while measuring: the menu offers Look At and Section from Face only. **Observed:**
- [ ] **ME-A-11 Edit clears.** Change a value in the inspector that changes a picked part while a measurement is shown: a change to a picked part clears the measurement (an edit to another part leaves it). Measure creates no undo
  step and never marks the document edited. **Observed:**
- [ ] **ME-A-12 Exclusive.** Measure is refused while sketching and during an Edges by Tag pick; starting a sketch, an Edges by Tag pick,
  D (the model dimension tool), New or Open ends a running Measure. **Observed:**
- [ ] **ME-A-14 Large hole centre.** Hover a large hole's rim: its centre snaps and picks (Diameter and Radius read as for the edge); seen end-on, the centre is the near rim's, never the far one's through the part. A small hole still picks as its edge. **Observed:**
- [ ] **ME-A-13 Linux and Windows.** The same on Linux and Windows (hover, snap, picks, drawn dimensions). **Observed:**

## Group ME-B — Measure, keeping measurements (measure part B)

- [x] **ME-B-1 Section edges.** With a Section shown and Measure on, hover the cap's outline: the edge under the pointer is drawn in the hover colour; a click picks it. **Observed:** macOS, packaged app: The cap's hole outline hovers in the hover colour and picks.
- [x] **ME-B-2 Section arc.** Pick an arc of the cap's outline (a hole cut across): Radius and Diameter show and the view draws the diameter. **Observed:** macOS, packaged app: A hole on the cap: Radius 2.5, Diameter 5, and the diameter drawn.
- [ ] **ME-B-3 Wall thickness.** Pick a section edge, then a face of the same part: the distance reads the wall thickness. Change the wall's input in the inspector: the picks follow and the value updates. **Observed:**
- [ ] **ME-B-4 Mesh points.** On a lattice or other mesh item, click the surface: a point is picked and every value reads "≈ … · mesh …" (the mesh's cell size). A mesh with no cell size, such as an imported STL or 3MF, reads "≈ …" alone. The same holds for any measurement with one approximate pick. **Observed:**
- [ ] **ME-B-5 Keep.** The third click keeps the pair and starts a new measurement holding only that pick. The panel lists the kept measurement and the view draws it. **Observed:**
- [x] **ME-B-6 Keep button.** Keep is disabled with no picks and while a pick is lost; otherwise it keeps the current measurement. Keep a hole's diameter: it is listed and drawn. **Observed:** macOS, packaged app, first pass: as described.
- [x] **ME-B-7 Remove.** The row's × removes one kept measurement; Clear All removes every one. **Observed:** macOS, packaged app, first pass: Clear All removes them; the row's × not recorded. **Observed (2026-11-07):** macOS, packaged app from main `d821472`: the row's × removes one kept measurement ("Area 145.5 mm²" on a triangular prism, and a kept joint-edge row on the loft boss).
- [ ] **ME-B-8 Measure off.** Turn Measure off: kept measurements are still drawn and the panel still shows them. In sketch mode and during an Edges by Tag pick they are neither drawn nor listed; they return afterwards. **Observed:** macOS, packaged app: Measure off keeps kept ones drawn and listed; hidden in sketch mode and back after. Pick session not checked. **Observed (2026-11-07):** macOS, packaged app from main `d821472`: **Fails during a pick:** with a kept "Area 190.5 mm²" and Measure off, Pick edges in view… on an Edges by Tag node keeps the Measure panel up, still listing the kept row (the drawn dimensions are hidden: `measureDimensions()` checks `pick`, but `SectionPanelDock`'s `measureShows` doesn't). The panel also covers the pick bar's Done button.
- [x] **ME-B-9 Save and Open.** Save, close and Open the file: the kept measurements come back after the first evaluation. New clears them. **Observed:** macOS, packaged app: Kept measurement back after reopening; New clears it.
- [ ] **ME-B-10 Couldn't measure.** A distance OpenCascade can't make reads "Couldn't measure" instead of a number (try two picks on an awkward shape, such as a lattice's surface against a curved face, or a part that has just failed to evaluate); it stays so, without the view stalling, until you change a pick or the solid under it. **Observed:**
- [x] **ME-B-10 Lost.** Delete the node of a measured part: the row greys and says "No longer found". Undo brings the values back. **Observed (2026-11-07):** macOS, packaged app from main `d821472`: a kept "Area 145.5 mm²" on a filleted prism; deleting the Fillet node greys the row to "No longer found"; Undo Delete brings "Area 145.5 mm²" back.
- [x] **ME-B-11 No edit.** Keeping, removing and clearing add no undo step and do not mark the document edited. **Observed:** macOS, packaged app, first pass: No undo step from keeping and clearing; the edited mark not recorded. **Observed (2026-11-07):** macOS, packaged app from main `d821472`: on a clean document, Keep, the row's × and Clear All each leave Undo disabled and the title without "— Edited".
- [ ] **ME-B-13 Flicker after an edit.** A kept measurement on a section edge may read "No longer found" for a moment after an edit, until the new cap lands (known and accepted). It returns on its own. **Observed:**
- [ ] **ME-B-12 Linux and Windows.** The same on Linux and Windows. **Observed:**

## Group ME-C — Measure, edge continuity (G-b1)

- [x] **ME-C-1 Box edge.** Measure on, pick an edge of a plain box: the Continuity row reads "G0 · 90°". **Observed:** macOS, packaged app, first pass: as described.
- [x] **ME-C-2 Fillet spring edge.** Pick the edge where a fillet meets its flat face: the row reads "G1 · curvature jump 100 %" (a fillet against a flat face always reads 100 %). **Observed:** macOS, packaged app, first pass: as described.
- [ ] **ME-C-3 Coplanar.** Pick the seam between two coplanar faces (a union of two boxes sharing a face plane): the row reads "G2". **Observed:**
- [ ] **ME-C-4 No row.** Pick a face, a corner or a boundary edge that joins one face: no Continuity row. A second pick replaces the single-edge row. **Observed:**
- [x] **ME-C-5 Keep.** Keep a one-edge measurement: its summary ends " · G0 · 90°" (or its grade). Edit the part so the grade changes: the row follows after the evaluation. **Observed:** macOS, packaged app: Keep reads "10 mm · G2". Following a grade change while kept not checked. **Observed (2026-11-07):** macOS, packaged app from main `d821472`: a kept joint edge of the loft boss reads "Length 20 mm · G0 · 21.8°" at Free; switching the loft's Start continuity to Curvature, the kept row reads "Length 20 mm · G2" after the evaluation.
- [ ] **ME-C-6 Linux and Windows.** The same on Linux and Windows. **Observed:**

## Group ZE — Zebra stripes

- [x] **ZE-1 Toggle, menu and key.** The top bar's Zebra toggle, View ▸ Show/Hide Zebra Stripes and Z each turn the stripes on and off; the three agree. The Zebra panel shows below Measure while it is on. **Observed:** macOS, packaged app, first pass: as described.
- [x] **ZE-2 Orbit.** With stripes on, orbit the bracket: the stripes slide over the surface as the reflection changes. **Observed:** macOS, packaged app, first pass: as described.
- [x] **ZE-3 Lock.** Lock pins the stripes to the view they had: orbiting no longer moves them. Save, close and Open: the lock and its pose come back. Unlock frees them. **Observed:** macOS, packaged app: Lock keeps the stripes through a reopen, and the lock and pose are in the file.
- [ ] **ZE-4 Continuity.** On the bracket's fillet and on a loft: a crease breaks the stripes, a plain fillet kinks them, a smooth blend lets them flow straight across. **Observed (2026-11-07):** macOS, packaged app from main `d821472` (MetalUI `b0fa5ae5`): on a triangular prism's G2 fillets (radius 1.5) the side face's reflection runs into the strip as a tapering wedge; switched to G1, the strip's stripes start abruptly at the seam with the side face. On the bracket, the sharp edges break the stripes and the plate's 4 mm rounded corner (a tangent arc) makes them jump at its seams. A loft not checked.
- [ ] **ZE-5 Fine mesh.** A fillet shows no faceting in its stripes once the finer mesh has landed (a moment after switching on). Turning stripes off returns the usual mesh. **Observed (2026-11-07):** macOS, packaged app from main `d821472` (MetalUI `b0fa5ae5`): the bracket's 4 mm corner and a prism's strips show no faceting in the stripes viewed close; switching the stripes off and on again showed no coarse frame (the fine mesh was already made). Whether turning them off returns the usual mesh can't be read from the shading.
- [x] **ZE-6 Section.** With a Section shown, stripes stay on the cut part and the cap is drawn as usual. **Observed:** macOS, packaged app, first pass: as described.
- [x] **ZE-7 Other modes.** Ghosts are never striped; a field tint gives way to the stripes; sketch mode hides them and returns them afterwards. **Observed:** macOS, packaged app: Sketch mode hides the stripes and returns them. Ghosts and a field tint not checked. **Observed (2026-11-07):** macOS, packaged app from main `d821472` (MetalUI `b0fa5ae5`): a fillet set to a radius too large fails, and its last good part shows as a translucent ghost with no stripes while Zebra is on. A Linear Gradient selected over a hexagonal prism tints it (red top, cyan sides) with Zebra off; with Zebra on the tint gives way to the stripes, and off again brings the tint back.
- [ ] **ZE-8 Linux and Windows.** The same on Linux and Windows: the stripes look alike. **Observed:**

## Group G2F — G2 fillets (Continuity on the Fillet node)

- [x] **G2F-1 G1 against G2 under zebra.** On a box, fillet one top edge (radius 3) and switch Zebra on (Z). At Tangent (G1) the stripes kink where the fillet meets each face; set Continuity to Curvature (G2): the stripes flow across both seams without a kink. Switching back restores the kink. **Observed:** macOS, packaged app, first pass: as described.
- [x] **G2F-2 Tangency weight.** At Curvature (G2) the Tangency weight slider shows (hidden at G1). Weight 0.5 gives a tighter, flatter bulge, 1 is close to the circle's, 1.5 a fuller one; the stripes stay unbroken at each of these on a box edge. Weight 2 is refused there with "The tangency weight is too large for this fillet.". **Observed:** macOS, packaged app, first pass: as described.
- [x] **G2F-3 Box corner.** Fillet all three edges at a box corner at G2: the corner is a smooth patch, stripes flow over it from every side, and the node has no warning. **Observed:** macOS, packaged app, first pass: as described.
- [x] **G2F-4 Hexagonal prism corner.** Fillet the three edges meeting at a hexagonal prism's top corner at G2: the corner is one smooth patch (its sides are mitred, so the strips end slightly cut back on the top), the stripes flow over it from every side, the node has no warning and the part is valid. **Observed (2026-11-07):** macOS, packaged app from main `d821472` (MetalUI `b0fa5ae5`): a hexagonal prism (radius 15, height 10), all 18 edges at G2, radius 1.5, weight 1: built in 19.0 s with no warning; with Zebra on, viewed close at a top corner and a side corner, the stripes run from each strip into the corner patch and across its seams without a kink.
- [x] **G2F-5 Rounded loft.** Fillet the edges of a rounded loft at G2: the node warns "N fillet joins are only approximately tangent where the edges kink." and the stripes flow along the chain. **Observed (2026-11-07):** macOS, packaged app from main `d821472` (MetalUI `b0fa5ae5`): a loft between two Rounded Rectangles (30 × 20 r 5 at z 0, 20 × 14 r 4 at z 20), its 16 convex edges (Edge Filter) at G2: radius 1 is refused (G2F-6); radius 0.4 builds and warns "16 fillet joins are only approximately tangent where the edges kink."; the stripes run along the top chain and across its joins.
- [x] **G2F-6 Too large.** A radius the strips can't take reads "The fillet can't be made curvature continuous at this radius." with the largest radius that works; using it succeeds. **Observed:** macOS, packaged app: Radius 11 on a 20 mm box: "Radius 11 mm is too large for the selected edges (max ≈ 9.9 mm).", the general refusal, not this check's sentence; 9.9 builds at G2. **Observed (2026-11-07):** macOS, packaged app from main `d821472` (MetalUI `b0fa5ae5`): the rounded loft of G2F-5 at radius 1 reads "The fillet can't be made curvature continuous at this radius. Radius 1 mm is too large for the selected edges (max ≈ 0.4 mm)."; 0.4 builds at G2. (On a prism, a radius too large for G1 as well still gives only the general sentence, as noted above.)
- [x] **G2F-7 Downstream pick.** Pick the fillet's edges in an Edges by Tag rule feeding a Chamfer, then switch Continuity G1, G2 and G1 again: the pick and the Chamfer survive each switch. **Observed (2026-11-07):** macOS, packaged app from main `d821472` (MetalUI `b0fa5ae5`): a triangular prism with its 3 vertical edges filleted (radius 2) and an Edges by Tag rule picking one fillet's top arc edge (picked in view) feeding a Chamfer of 0.5: switched G1 → G2 → G1, after each switch the rule still reads 1 edge with no warning and the chamfer is still on that edge.
- [x] **G2F-8 Continuity row.** On a G2 fillet's spring edge, the edge readout's Continuity row reads G2 (G1 for a circular fillet). This needs the readout PR (the Continuity row), which is not in this branch: skip until it merges. **Observed:** macOS, packaged app, first pass: as described.
- [ ] **G2F-9 Drag preview.** Drag a G2 fillet's radius, with the slider and with the viewport handle: the part follows the pointer as smoothly as a G1 fillet, and on release the fillet becomes the G2 surface (turn on Zebra stripes: they flow across the seams after the release, not during the drag). A G1 fillet drags as before. **Observed:**
- [x] **G2F-10 Triangular prism corner.** On an equilateral triangular prism (60 degree corners), fillet the three edges at a top corner at G2: the corner is one smooth patch (the strips run a little past their ends into it), the stripes flow over it from every side without a kink, and the node has no warning. Export it as STEP and open the file: the part reads back valid. **Observed:** macOS, packaged app: All nine edges at G2, no warning, 8.95 s, stripes flow over a top corner. STEP export not checked. **Observed (2026-11-07):** macOS, packaged app from main `d821472` (MetalUI `b0fa5ae5`): STEP export of the same part (all nine edges at G2), 266 KB, read back with OpenCascade 7.9.3 (`DRAWEXE`, `stepread` then `checkshape`): "This shape seems to be valid", one solid, 20 faces, 36 edges, 18 vertices, volume 2838.66 mm³.

## Group GA — Implicit blend continuity (G-a)

- [x] **GA-1 G1, G2 and G3 under zebra.** Wire a sphere and a box through a Merge node into a Union with a 3 mm blend and switch on Zebra stripes (Z). Set `continuity` to G1, G2 and G3 in turn: G1's stripes kink where the blend meets the operands, G2's bend smoothly with no kink, G3 is as smooth and as smooth and a touch shallower. New Union, Subtract and Intersect nodes read G2; new TPMS, Strut Lattice and Voronoi Lattice nodes read G1 (the skin join is tuned for printability, and G2 at 1 mm left voids on the lightweight bracket), with G2 and G3 selectable. **Observed:** macOS, packaged app, on a sphere and a box through a Merge into a Union at 3 mm with Zebra on: G1's stripes turn corners at the neck; G2 and G3 bend smoothly and look almost the same at this zoom, so G3 being shallower could not be judged. New Union, Subtract and Intersect read G2; new TPMS, Strut Lattice and Voronoi Lattice read G1, with G2 and G3 offered.
- [ ] **GA-2 Old file.** Open a graph saved before G-a that has a Union, a Subtract, an Intersect and a lattice with a skin: each reads G1 and the geometry is unchanged. **Observed:**
- [ ] **GA-3 Strut joints.** On a Strut Lattice with `node blend` above 0, set `continuity` to G2: the struts' joints and the skin join follow it. At G2 the stripes flow across a joint, at G1 they kink. Check a TPMS and a Voronoi Lattice's skin join the same way. **Observed (2026-11-07):** macOS, packaged app from main `d821472`: a Strut Lattice (cubic, cell 12 mm, strut radius 1.2, node blend 1.5, skin 1.5, blend 1) in a 24 mm box, cut open with the Section: switching `continuity` G1 → G2 → G3 changes the recipe to "cubic(… blend 1.5 mm, G2) … blend 1 mm, G2" (and G3), so the strut joints and the skin join both follow it. Under Zebra the stripes at a strut's foot run into the skin smoothly at G2, while at G1 the blend region's rings meet the floor's stripes with a visible bend. A TPMS and a Voronoi Lattice not checked.
- [x] **GA-4 Blend 0.** With `blend` 0 the join is the sharp one whatever `continuity` says. **Observed:** macOS, packaged app: Two placed spheres at blend 0, continuity G3: sharp join, recipe has no blend.
- [x] **GA-5 Live.** Switching `continuity` re-previews without a stall, on a lattice too. **Observed (2026-11-07):** macOS, packaged app from main `d821472`: on that Strut Lattice, G2 → G3 re-previewed within a second (Mesh 203 ms) and the window stayed responsive; on a Union with a 3 mm blend, G2 → G1 → G3 re-meshed in about 50 ms each.

## Group SP — Sketch splines (G-c)

- [x] **SP-1 Draw a spline.** In sketch mode press S, click four or five points and press Return: a smooth spline passes through every point and the stroke ends (one undo step, "Add Spline"); the Spline tool stays chosen, as the Line tool does, so the next click starts another curve (press Esc with nothing in progress, or choose another tool, to leave it). Esc and a click on the last point finish it the same way. A spline of two points is a gentle curve through them. **Observed:** macOS, packaged app, first pass: as described.
- [x] **SP-2 Drag fit points.** Drag a fit point: the curve changes locally, near that point, and the other points stay put. **Observed:** macOS, packaged app: The curve changes most near the dragged point and the other fit points stay.
- [x] **SP-3 Tangent and curvature handles.** Select the spline: each fit point shows a tangent knob and a curvature knob. Dragging a knob activates it (the curve does not jump when it starts) and reshapes the curve at that point; Release in the inspector returns the handle to automatic and the curve relaxes. Release is refused while a Tangent or Curvature constraint uses the handle. **Observed:** macOS, packaged app: Knobs show; dragging a tangent knob activates it with no jump (DOF 10 to 12); Release returns it. Curvature knob and the refused Release not checked. **Observed (2026-11-07):** macOS, packaged app from main `d821472` (MetalUI `b0fa5ae5`): the curvature knob of an end fit point activates on a drag ("Curvature handle: Active", degrees of freedom 13 to 15). With a line drawn from that end and a Tangent constraint between the spline and the line, Release of the tangent handle is refused: "A constraint uses that handle, so it can't be released."; Release of the curvature handle works ("Automatic", 16 to 14 degrees of freedom) and the curve relaxes.
- [x] **SP-4 Curvature join, extrude, Zebra and Measure.** Draw a line and a spline that meet at a point, select both and press Curvature, close the loop with more curves, extrude the sketch and switch Zebra stripes on (Z): the stripes flow across the joint edge without a kink. Measure (M) the joint edge: its Continuity row reads G2. **Observed:** macOS, packaged app: Line and spline loop with Curvature, extruded: stripes carry across the joint and it reads G2.
- [x] **SP-5 Tangent only.** Replace Curvature with Tangent on the same pair: the stripes bend at the joint and the edge reads G1. **Observed:** macOS, packaged app: Same loop with Tangent (inferred when the spline closes on the line): joint reads "G1 · curvature jump 100 %".
- [x] **SP-6 Crossing itself.** Drag a spline's points so it crosses itself: the sketch inspector shows "Spline N crosses itself, so it isn't part of a region." under the degrees-of-freedom line (and the Sketch node's badge shows it once the node is wired to something evaluated), and the spline is not filled. Undo the drag and the warning goes. **Observed:** macOS, packaged app: dragging a fit point until the spline crossed itself showed "Spline 1 crosses itself, so it isn't part of a region." under the degrees-of-freedom line, with no fill. Undo removed the warning. The Sketch node's badge wasn't checked, because the node wasn't wired to anything.
- [x] **SP-7 Mirror and pattern.** Mirror a spline about a line and make a linear and a circular pattern of one: each copy is a spline of the same shape (reflected for the mirror), with its handles. **Observed (2026-11-07):** macOS, packaged app from main `d821472` (MetalUI `b0fa5ae5`): a 3-point spline mirrored about a vertical line: a reflected spline of the same shape with its own tangent and curvature knobs, and three Symmetric constraints. A linear pattern of it (3 instances, 20 mm along the line) and a circular pattern of the original about a point (3 instances, 120°): each copy is a spline of the same shape, moved or rotated.
- [x] **SP-8 Delete a fit point.** Select an interior fit point of a spline of four or more points and delete it: the spline stays, through the remaining points. Deleting a point of a two-point spline removes the spline. **Observed:** macOS, packaged app: Interior point: the spline stays. Note: a plain click on a fit point of an already selected spline keeps the spline selected, and Delete then removes the whole curve. Two-point case not checked. **Observed (2026-11-07):** macOS, packaged app from main `d821472` (MetalUI `b0fa5ae5`): two-point case: selecting a fit point of a two-point spline and pressing Delete removes the spline ("Nothing drawn yet").
- [x] **SP-9 Save and reopen.** Save a sketch with splines (one with an active tangent and curvature handle and a Curvature constraint), close and Open it: the curves, handles and constraints are unchanged and the solve is identical. **Observed:** macOS, packaged app: Line and spline with a Curvature constraint: geometry and stripes unchanged after a reopen. Active handles not checked. **Observed (2026-11-07):** macOS, packaged app from main `d821472` (MetalUI `b0fa5ae5`): active handles: tangent and curvature handles activated on a spline's end fit point (15 degrees of freedom), Finish, Save, another file opened and this one reopened: 15 degrees of freedom, the same shape, and the point reads Tangent handle Active and Curvature handle Active (the file stores both flags and their values).
- [ ] **SP-10 Linux and Windows.** The same on Linux and Windows: the spline draws, edits, extrudes and the stripes flow alike. **Observed:**

## Group LE — Loft end conditions (G-d)

- [x] **LE-1 Boss from a box face.** Make a 20 x 20 x 10 box and a Rectangle 12 x 12 on a plane 10 mm above its top. Add a Loft: section the Rectangle, `solid` the box, Pick Start Face in View… and click the box's top, then Union the box and the loft. Turn on Zebra stripes (Z). At Free the stripes kink along the four joint edges; at Tangent (G1) they carry across them without a kink; at Curvature (G2) they flow across with no change of curvature. **Observed:** macOS, packaged app, first pass: as described.
- [x] **LE-2 Measure on a joint edge.** With the part from LE-1, start Measure (M) and click a joint edge: Free reads a crease (G0), Tangent reads G1, Curvature reads G2, on all four edges. **Observed:** macOS, packaged app: Curvature on one joint edge reads G2; the other edges and Free and Tangent not checked in this pass. **Observed (2026-11-07):** macOS, packaged app from main `d821472`: all four joint edges of LE-1's boss (a 20 mm box, the loft from its top face to a 12 mm square 20 mm up) read "G0 · 21.8°" at Free, "G1 · curvature jump 100 %" at Tangent and "G2" at Curvature. A measurement left open reads again when the continuity changes.
- [x] **LE-3 Weight.** At Tangent and at Curvature, drag the start weight through 0.1, 1 and 2: the sides bulge out from the box more as the weight grows, the preview follows without a stall, and a weight of 2 still builds. **Observed:** macOS, packaged app, first pass: A weight of 2 builds on one edge; the sweep not recorded. **Observed (2026-11-07):** macOS, packaged app from main `d821472`: at Curvature, weights 0.1, 1 and 2 go from nearly straight sides to a strong bulge, and 2 builds (36 ms); at Tangent the same, and the slider dragged from 0.1 to 1.98 rebuilt in 26 ms. Every value built in 26 to 43 ms.
- [ ] **LE-4 Bridge between two boxes.** Union two boxes 20 mm apart (the second smaller and offset), wire the union into a Loft with no section, pick the first box's top as Start and the second box's bottom as End, both at Curvature. The loft builds a bridge, and a Union with the part reads G2 on all eight joint edges (Measure). **Observed:**
- [ ] **LE-5 Cylinder top to a circle.** A cylinder with a Circle on a plane above it: pick the top as Start at Curvature. The loft builds with no warning, the seam of the circle sits where the section starts, and the stripes flow across the joint. **Observed (2026-11-07):** macOS, packaged app from main `d821472`: a 20 mm cylinder and a 12 mm Circle on a plane 25 mm up, the top picked as Start at Curvature: the loft builds (42 ms) with no warning, the stripes cross the joint without a break, and Measure on the joint circle reads Radius 10 mm, Diameter 20 mm, Continuity G2. Seam edges aren't drawn, so where the circle's seam sits can't be read on screen.
- [x] **LE-6 Curved face refused.** Pick a cylinder's curved wall as the Start face: the Loft says "The loft's end face must be flat." and nothing else changes. With Straight sides (ruled) on and a face picked, it says "Straight sides can't have end conditions." **Observed (2026-11-07):** macOS, packaged app from main `d821472`: a 20 mm cylinder's curved wall picked as the Start face: "The loft's end face must be flat." The flat top picked instead, then Straight sides (ruled) on: "Straight sides can't have end conditions.", and the last good loft shows as a ghost.
- [x] **LE-7 Pick and clear undo.** Each pick and each Clear is one undo step named "Pick Loft Face" / "Clear Loft Face"; Undo and Redo restore the face and the Continuity rows appear and disappear with it. Picking inside a group says it can't. **Observed (2026-11-07):** macOS, packaged app from main `d821472`: Pick Start Face is "Undo Pick Loft Face" and Clear Start Face "Undo Clear Loft Face"; Undo of the clear brings back Picked with its Start continuity and weight rows, Redo ("Redo Clear Loft Face") removes them again. With the Loft grouped (⌘G), Pick Start Face in View… inside the group says "Nothing to pick on: A face can't be picked inside a group yet. Pick it from the top level." A face picked before grouping still builds inside the group.
- [ ] **LE-8 Merged and moved faces.** Pick a face a Union merged, then change the other operand so the face is ambiguous: the Loft warns that the face was merged, in Face Pattern's words except that it says which end it means (\"The loft starts on the closest one…\" for the start face, \"The loft ends on…\" for the end face); with both faces picked and both warning, you get two different warnings. Delete the picked pattern instance: the Loft names the instance that no longer exists. **Observed:**
- [ ] **LE-9 Linux and Windows.** On Linux and on Windows the same boss, bridge and Measure readings (LE-1, LE-2, LE-4) give the same grades. **Observed:**

## Group MI — Mesh import (STL and 3MF)

- [ ] **MI-1 Import a file.** File ▸ Import Mesh… and choose a downloaded STL: an Import Mesh node appears wired to an Output and the mesh shows in the viewport. Repeat with a slicer's 3MF. **Observed:** macOS, packaged app, first pass: STL imports; a slicer's 3MF not recorded (MI-9 is the real-file check).
- [x] **MI-2 Facts and units.** The node's inspector gives the triangle count, the size in millimetres; they match the file. The Size fact makes a file in the wrong unit obvious, and changing the units control rescales it. The 3MF's build items arrive as a list. **Observed:** macOS, packaged app, first pass: Facts and units right on an STL; a 3MF's list not recorded. **Observed (2026-11-07):** macOS, packaged app from main `d821472`: a 3MF of two build items (a sphere and a box, written by File ▸ Export 3MF… from a list of two meshes: objects "Parts 1" and "Parts 2") imports through File ▸ Import Mesh… as one Import Mesh node whose facts read Meshes 2, Triangles 588,608, Size 30 × 20 × 20 mm, Closed Yes. It also warns "480 degenerate triangles were dropped.", so our own 3MF export writes zero-area triangles.
- [x] **MI-3 Hard and smooth.** A CAD part's edges look hard (a box keeps six flat faces) and a sphere is smooth. (The crease angle is fixed at 30 degrees; there is no control for it.) **Observed:** macOS, packaged app, first pass: as described.
- [x] **MI-4 Imperfect meshes.** A file with holes warns "This mesh isn't closed: N open edges." (and the flipped and over-full warnings on files that have them). Check Thin Walls, Check Trapped Volumes and Mesh to Solid each refuse in their words ("… needs a closed mesh."); Section, Measure and STL export still work on it, and a 3MF export warns after writing, naming the Output node. **Observed:** macOS, packaged app, first pass: The open-edges warning shows; the refusals and exports not recorded. **Observed (2026-11-07):** macOS, packaged app from main `d821472`: a 20 mm box STL missing one face (10 triangles, linked) warns "This mesh isn't closed: 4 open edges." (Closed: No). Wired into each tool: "Check Thin Walls needs a closed mesh.", "Check Trapped Volumes needs a closed mesh.", "Mesh to Solid needs a closed mesh.". On it the Section draws its cap at 10 mm, Measure reads a mesh-point distance (≈ 16.2 mm), Export ▸ STL writes a 584-byte binary STL (the 10 triangles) with the open-edges warning, and File ▸ Export 3MF… writes the file and then says "Exported with 2 warnings", the second "Open Box: This mesh isn't closed, so the 3MF may not print." (Open Box is the Output). 3MF is offered in the File menu only, not in the top bar's Export menu.
- [x] **MI-5 Zebra.** Switch Zebra stripes on (Z) for a fine STL and for a coarse one: the fine mesh's stripes flow, the coarse one's show its facets. **Observed:** macOS, packaged app: Coarse sphere (120 triangles) shows facets, fine sphere (16,128) flows.
- [x] **MI-6 Section and Measure.** Section cuts the imported mesh and fills the cap; Measure picks its points and section outline and reads values marked approximate. **Observed:** macOS, packaged app, first pass: as described.
- [x] **MI-7 Link, relink, embed.** Edit the linked file on disk, then make any edit in the document (there is no file watcher; an evaluation notices the changed file): the node re-runs once. Delete it: the node says it can't find the file. Relink it, then Embed, then save, close and reopen: the mesh is unchanged, the embedded copy needs no file, and undo returns to the linked state. **Observed:** macOS, packaged app: Replaced file re-read on the next edit (120 to 12 triangles); deleted file: "File 'mi7.stl' wasn't found … Relink it in the inspector."; relink, Embed, undo back to Linked, redo; saved, reopened with the source deleted: same mesh.
- [ ] **MI-8 Linux and Windows.** On Linux and on Windows the same files read alike: the same triangle counts, size and warnings. **Observed:**
- [ ] **MI-9 3MF from slicers.** Import a Bambu Studio project file (a `.3mf` saved as a project): it reads, with the right size and one mesh per build item, and a project with only generated (tree or normal) supports says nothing about parts, since those are not objects. Add a negative part to a project: it says "This 3MF's support, modifier and negative parts were left out, so the shape may differ." and the part shows uncut. A painted project says "This mesh's color and material data was ignored." Do the same with an Orca Slicer project file. (Nothing in 3MF parts, MI-2b, has seen a real file; this check proves it.) Import a PrusaSlicer 3MF: it reads, one mesh per build item (an object with two instances gives two meshes), the Size fact in millimetres and the meshes in the list, with summary facts (Meshes, Triangles, Size, Closed) for the list. Exporting an Output holding the list as 3MF writes one object per mesh. Then export a generic 3MF from Bambu Studio (not the project file): it imports. **Observed:**
- [ ] **MI-10 A 10,000,000-triangle mesh.** Import a binary STL of about 10,000,000 triangles (a scanned or generated height field; the benchmark's `Fixture.field` makes one). The first display takes a few seconds and the node warns the view may be slow. Orbit, pan and zoom: is it usable (a few frames a second or better)? Switch Zebra on and cut it with Section. Activity Monitor shows the app's memory: note the peak (the benchmark's 2.4 GB excludes the GPU buffers). If orbiting is not smooth, lower `MeshImportLimits.maxTriangles` and its message together (spec Errata 11). **Observed:**

## Group CU — Convert Units node

- [x] **CU-1 Add and wire.** Add a Convert Units node from the library (Values): with its defaults (Length, in to mm) and a value of 1 it reads 25.4. Wire its output into a Box's width: the box is 25.4 mm wide, whatever the document's display units are. **Observed:** macOS, packaged app, first pass: as described.
- [x] **CU-2 Switch quantity.** Set Quantity to Angle: the inspector swaps the two length controls for deg and rad (default deg to rad) and 180 reads 3.14159. Switch back to Length: the length controls return with the choices you left. The help line about millimetres shows under both. **Observed:** macOS, packaged app, first pass: as described.
- [x] **CU-3 A list broadcasts.** Wire a Series (1, 2, 3) into Convert Units' value: the output is the list 25.4, 50.8, 76.2, and a Box fed from it makes three boxes. **Observed:** macOS, packaged app, first pass: as described.

## Group HU — Inspector and panel fixes (from driving the packaged app)

- [x] **HU-1 Wide choices fit the inspector.** Select a Loft with a picked start face, an Import Mesh and a Fillet: "Start continuity", "Units" and "Continuity" show their label on one line, and the options are a pop-up when the segments would not fit the 280-point panel (a short choice such as Add / Cut keeps its segments in the row). Every option can be chosen, and nothing runs past the panel's right edge. **Observed:** macOS, packaged app: Loft "Start continuity" and Import Mesh "Units" are one line with a pop-up, all options there; Placement keeps its segments; Fillet's Continuity shows its segments under the label inside the panel.
- [ ] **HU-2 Panels take their clicks.** With a measurement shown, click the Measure panel's title, an empty part of it and a row: the picks stay. Click the Section panel, the Zebra panel, the inspector (a label, its padding, "Document Parameters") with a tool active: nothing happens in the viewport (no selection cleared, no point picked). A drag on the top bar's padding beside its controls still orbits, as before. **Observed:** macOS, packaged app: Measure, Section, Zebra and inspector clicks keep the picks. Not checked: the drag on the top bar's padding.
- [x] **HU-3 Import Mesh lists Triangles once.** Select an Import Mesh node: its Mesh section lists Triangles one time, then Vertices, Size, Closed, File and Memory. A Mesh, Decimate and a check node list no fact twice either. **Observed:** macOS, packaged app: Triangles once, then Vertices, Size, Closed, File, Memory.
- [ ] **HU-4 No negative zero.** Section on, plane XZ, default offset on the example bracket: the handle reads "0 mm", not "-0 mm", and the Section panel's Offset field reads 0, whatever the system language (Swedish, Persian and Arabic regions write their own minus and digits). **Observed:** macOS, packaged app: English: handle "0 mm", Offset 0. Other languages only by `HandleLabelTests`.
- [x] **HU-5 Convert Units shows its result.** Select a Convert Units node: below its controls a Result row reads 25.4 for the defaults (1 in to mm), 3.14159 for 180 deg to rad, and "25.4, 50.8, 76.2" for a Series of 1, 2, 3 wired in (a list over eight values is cut with its count; a result under 0.000005 reads in scientific notation, "1E-6", never "0" or "-0"). The row fills in without an Output node and without anything else changing in the viewport. It reads "No result yet" before the node has run. This is where CU-1 and CU-2 read their numbers. **Observed:** macOS, packaged app: 25.4; 3.14159 for 180 deg to rad; "25.4, 50.8, 76.2" from a Series; in Final preview with the viewport unchanged.
- [x] **HU-6 Alucard's selected segment.** In the Alucard theme the selected segment of a segmented control (the inspector's Plane: XY, a Section panel's plane) stands out as the lightest of the control, a raised pill on a darker track; the unselected segments look recessed. Dracula and Nord look as before. **Observed:** macOS, packaged app: Alucard: the selected XZ is the lightest segment on a darker track. Nord and Dracula as before.

## Group MG — Merge node

- [x] **MG-1 Different shapes into Union and Subtract.** Add a Sphere and a Box, wire both into a Merge node (sockets `a` and `b`), wire the Merge into a Union with a 3 mm blend, and the Union into Mesh into Output. The blended part shows. Wire the same Merge into a Subtract instead: the result is the sphere minus the box. **Observed:** macOS, packaged app: the Union shows the blended sphere and box; the Subtract shows the sphere with the box's channel cut through it.
- [x] **MG-2 A solid and an implicit.** Merge a Solid (for instance an Extrude) and an implicit Sphere and wire the Merge into a Union's `shapes`. The Union fails with “shapes” needs an implicit solid. To Implicit makes one from a solid., in plain words, on the Union node, and nothing crashes or silently drops a shape. **Observed:** macOS, packaged app: a Merge of an Extrude and a Sphere into a Union fails on the Union with “shapes” needs an implicit solid. To Implicit makes one from a solid. Nothing crashed.
- [x] **MG-3 Library and palette.** Merge sits under Lists & Trees in the node library and in the add-node palette (search "merge"), with four inputs a to d and one output. **Observed:** macOS, packaged app: Merge is under Lists & Trees in the library and found by "merge" in the palette, with inputs A to D and one List output.

## Group SE — Slow evaluation chip

- [x] **SE-1 A slow fillet shows the chip.** Build a box with a G2 fillet on a large radius (or any node that takes seconds), scroll the fillet out of view in the graph panel (or hide the panel), then change the radius. After about half a second a chip at the viewport's lower right reads "Building Fillet…" with a spinner, with no "and 1 more" for the Output downstream; it goes the moment the preview updates. **Observed before the naming fix (PR #40):** macOS, packaged app, a 12-sided part with all 36 edges at G2 (about 34 s), panel hidden: the chip appears within 2 s at the viewport's lower right and goes when the preview updates; it read "Building Fillet and 1 more…". **Observed after the fix:** macOS, packaged app, 2026-11-06, the same part with the panel hidden: the chip read "Building Fillet…" with no "and 1 more", and went when the preview updated (37 s).
- [x] **SE-2 Quick edits never flash it.** Change a Box's width a few times and drag a slider on a simple part: the chip never appears. **Observed:** macOS, packaged app: three edits of an Extrude and a slider drag showed no chip in a screenshot taken 1 s after each. A shorter flash can't be ruled out this way, though a chip that waits 0.5 s can't show on a build of a few milliseconds.
- [x] **SE-3 Several nodes.** Make two or three slow nodes run at once (edit an upstream node of several fillets), after each has run once so it has a last duration: the chip names the node that took longest last time and counts the rest ("Building Fillet and 2 more…"), with Output nodes left out. A node with no last duration sorts after those that have one, by name. The names stay approximate: a node marked as evaluating may already be done. **Observed before the naming fix (PR #40):** macOS, packaged app: with two slow fillets downstream of one Extrude, the chip read "Building All Edges and 5 more…", naming a node that finished at once, and wiring a new fillet to an Output read "Building Output 2…". **Observed after the fix:** macOS, packaged app, 2026-11-06: with Fillet (35 s last time) and Fillet 2 (36 s) each wired to an Output below one Extrude, an edit of the Extrude read "Building Fillet 2 and 3 more…" (the Outputs left out; the three are Fillet, Extrude and All Edges, approximate as above). The next edit read "Building Fillet and 3 more…", since Fillet 2's last run had ended with a warning, which carries no duration. Wiring Fillet 2 to an Output for the first time read "Building…": a node that has never run is not named.
- [x] **SE-4 Failure and cancel.** Make the slow node fail (a radius too large), and edit again while it is still building: the chip goes when the node shows its error, and a second edit mid-build does not make it vanish and reappear. **Observed:** macOS, packaged app: a second edit mid-build kept the chip steady in three screenshots a second apart, and it went when the build finished. A radius of 40 mm ended with the node's error and no chip.
- [x] **SE-5 Scrubbing.** Drag the fillet's radius slider: while dragging, the fillet builds as a plain (G1) one, so the chip rarely shows; after release, the G2 build shows it. **Observed:** macOS, packaged app: no chip while dragging (the G1 build took 68 ms), and the chip after release. It reads "Building…" here, not the fillet's name, and the node's badge still shows the G1 time during the G2 build.
- [x] **SE-6 Beside the mesh badge.** With a Mesh preview showing "Preview … mm" and a slow node running, the chip stands above the badge and they do not overlap, with the panel docked left, at the bottom and hidden. A click or drag where the chip stands reaches the viewport (it takes no pointer); in sketch mode it still shows. **Observed:** macOS, packaged app: the chip stands above "Preview 0.078 mm" without overlapping with the panel left, at the bottom and hidden, and a right click where it stood opened the face menu of the part beneath. The badge goes away while the mesh itself is rebuilding. In sketch mode (2026-11-06), with two fillets building, the chip read "Building Fillet and 3 more…" at the same place. **Bug found:** see the long wire note in SE-7.
- [x] **SE-7 Opening a heavy file.** Open a file with a slow G2 fillet: after about half a second the chip reads "Building…" (no node is named yet), and goes when the first preview lands. **Observed:** macOS, packaged app: opening the file showed "Building…" and it went when the first preview landed, about 34 s later. Opening any file while a slow fillet still runs shows the chip until that fillet ends, since OCCT work is serialized and can't be cancelled (a one-Extrude file waited about 30 s). **Bug found:** in a file with an Output about 1,900 canvas points past the Fillet, a wire long enough running off the panel stretches the panel and viewport below the window. The chip, the status line and half the view are then off-screen, until that wire is panned out of view or the panel is hidden.
- [ ] **SE-8 Themes.** The chip reads clearly in Dracula, Alucard and Nord, and with Reduce Transparency on. **Observed:** macOS, packaged app: reads clearly in Dracula, Alucard and Nord. Not checked: Reduce Transparency, a system setting.

## Group UP — UI polish (from the human checks of the sketch editor, top bar, face menu and Measure)

- [x] **UP-1 Deleting a fit point.** Draw a spline through four points, select the Select tool, click the curve between two points (the spline is selected, its fit points and knobs show), then click one fit point: only that point is highlighted, the knobs stay shown, and Delete removes that point and keeps the curve (now through three). Click the curve and press Delete: the whole curve goes. Shift-click the curve, then Shift-click a fit point: both stay selected, as before. **Observed:** macOS, packaged app: all of it as written. One fit point highlighted with the knobs still shown, Delete left the curve through three points, Delete on the curve removed it, and Shift kept both selected.
- [ ] **UP-2 Sketch toolbar labels and the More menu.** Open a sketch in the default window (1440 points wide) with 3-Point Arc active and Construction on, the widest state: every toolbar label reads in full ("Dimension", "Construction ✓", "3-Point Arc ✓") and there is no More menu. Narrow the window toward the 1000-point minimum: tools move into a "More" menu from the end of the list (Project first), one or a few at a time as the window narrows, with no label cut ("Dimensi…") at any width, and Construction, Delete and Finish stay in the row. The More menu lists exactly the tools missing from the row, each with its own label. Press the keys of tools that are in More (L, A, C, S, D, T, P): each selects its tool once (A switches Arc to 3-Point Arc and back, one step per press). Make a tool that is in More active (choose it from the menu, or press its key): the menu's title reads "More ✓" and its item is marked ✓. Drag the window by the "Sketch" label and by the gap before Finish. On Linux and Windows, next to the drawn window buttons, the same holds with more tools in More (the fonts are wider). **Observed before the More menu:** macOS, packaged app. **Fails at 1440 pt in the widest state:** with 3-Point Arc active and Construction on, the label is cut to "Constructio…" and its ✓ goes with it. Every label reads in full with Line active and Construction off, and with 3-Point Arc active alone. `SketchToolbarFitTests` passes this state with a 56 pt clearance, but the bar's label starts about 76 pt from the window's edge, so the test may be too generous (not confirmed). At about 1,090 pt only Line and Arc read in full ("Sel…", "3-P…", "Fi…"), so Finish is cut too. The "More" menu (gap TB-a) is the fix. **Observed with the More menu (PR #43):** macOS, packaged app, 2026-11-06. Works: tools leave the row from the end into "More" as the window narrows (1300, 1200, 1100 and 1000 pt), the menu lists exactly the missing tools, a tool chosen from it makes the title "More ✓" with its item marked ✓, L, A, C, S, D, T and P each select their tool once with the menu closed (A: Arc, 3-Point Arc, Arc), and the label drags the window. While the menu is open a key does nothing (AppKit's menu takes it). **Fails:** labels are cut at every width ("Construction…" at 1440 pt in the widest state and even with Circle active and Construction off; "3-Point Ar…", "Dimensi…", "Construc…" below) while 100 to 150 pt stays empty before Finish: the drag gap took an equal share of the row before the buttons were sized. Fixed by giving the gap the lowest layout priority (PR #44), with a test that every button is as wide as its label; still to be seen on screen. Not checked: the drag by the gap before Finish (the test tool's click there reached the window behind). **Observed after the fix (PR #44):** macOS, packaged app, 2026-11-06, widest state (3-Point Arc active, Construction on): every label reads in full at 1440 pt with no More menu, and at 1300, 1200, 1100 and 1000 pt tools leave from the end into More (Pattern and Project at 1300; at 1000 Dimension, Trim, Extend, Fillet, Mirror, Pattern and Project) with no label cut at any width; Construction, Delete and Finish stay in the row; the menu lists exactly the missing tools; Pattern chosen from it makes the title "More ✓"; the "Sketch" label drags the window. Esc does not close the open menu (AppKit's menu). Still not checked on macOS: the drag by the gap before Finish (the test tool refuses the click there, naming the window behind, though the window list puts MetalCreator in front at that point). **Observed on Linux:** aarch64 in Docker under Xvfb with MetalUI's drawn window buttons, main `b1dca61`, 2026-11-06, widest state: no label cut at 1440, 1300, 1200, 1100 or 1000 pt; Pattern and Project are already in More at 1440 (the fonts are wider), and at 1000 More lists Point, Dimension, Trim, Extend, Fillet, Mirror, Pattern and Project, exactly the tools missing from the row; Construction, Delete and Finish stay in the row and the window buttons overlap nothing. No drag (no window manager). **Observed on Windows:** the CI zip of PR #44 (x64) on Windows 11 ARM in a UTM VM (x64 emulation, WARP), 2026-11-06, widest state: every label in full and no More menu at 1440 pt; Pattern and Project in More at 1300, then Fillet and Mirror at 1200, Trim and Extend at 1100 and Dimension at 1000, no label cut at any width; the menu lists exactly the missing tools; the "Sketch" label and the gap before Finish both drag the window; L and D select their tools (D, in More, makes the title "More ✓"). **Fails on Windows:** a mouse click on an item of the open More menu does nothing (no hover highlight, the menu stays open, twice), while ↓ and Return choose it (Pattern: "More ✓" and its settings shown); the Preview menu's items take the click in the same session, so it is the toolbar's `Menu`, not the VM's pointer. `SketchToolbarFitTests` (all nine) pass on Linux x86_64, Linux aarch64 and Windows in #44's CI.
- [x] **UP-3 Top bar with a long step title.** Make a step with a long name (rename an input to a long label and edit it, or change a Lattice mapping), so the top bar reads "Undo Change …" and "Redo Change …": the Preview menu keeps its width and its chevron, the Undo and Redo titles stay on one line and are cut short, nothing overlaps, and the bar stays one line high. **Observed:** macOS, packaged app, at about 1,090 pt: with "Undo Change…" and "Redo Change…" both long, the Preview menu keeps its width and chevron, both titles stay on one line and are cut short, nothing overlaps, and the bar is one line high. At 1440 pt "Undo Change Continuity" fits in full.
- [x] **UP-4 Show Producing Node, once each.** Right-click a face that two features made (the join of two Extrudes through a Union, or a face of a pattern instance): the menu lists one "Show Producing Node" entry per node. Two different nodes with the same name read "(Extrude 1 of 2)" and "(Extrude 2 of 2)"; each selects its own node in the graph. A face made inside a group lists the group once. **Observed:** macOS, packaged app: on a face two Extrudes through a Boolean made, the menu lists "(Extrude 1 of 2)" and "(Extrude 2 of 2)", and each selects its own node. With one Extrude grouped, it lists "(Extrude)" and "(Group)", once each.
- [x] **UP-5 Kept measurements name their number.** Keep a measurement of a hole's edge, a face's area, a distance and an angle: each kept row reads every value the live Measure panel shows, in the panel's words, joined by " · " with continuity last: "Radius 2.5 mm · Diameter 5 mm · G0 · 90°", "Area 120 mm²", "Distance 5.7 mm · Angle 90°". A mesh pair (picks on a mesh are points, so it has a distance and no angle) marks the value and names the mesh once: "Distance ≈ 15.9 mm · mesh 0.1 mm". A distance that can't be made reads "Couldn't measure · Angle 0°". **Observed before the fix (PR #40):** macOS, packaged app: radius, area and distance read as written, but two edges showing Distance 5.7 mm and Angle 90° kept as "Distance 5.7 mm", and a pair of parallel holes lost its centre distance. **Observed after the fix:** macOS, packaged app, 2026-11-06, on the bracket's underside: kept rows read "Radius 2.5 mm · Diameter 5 mm · G0 · 90°", "Area 2310.7 mm²", "Distance 25.6 mm" (two hole centres) and "Distance 60 mm · Angle 0°" (two parallel edges), each what the live panel showed. Not checked: a mesh pair and a distance that can't be made. **Observed, mesh pair:** macOS, packaged app, 2026-11-06, on a Mesh of an implicit 40 × 30 × 20 mm box: two picks on the mesh (top and side face) are mesh points, so the panel shows a distance only, "Distance ≈ 24.3 mm · mesh 0.2 mm", and the kept row reads exactly that. Its section outline picks as one whole loop, so a section gives no angle on a mesh either. **A distance that can't be made** is not reachable on screen: every clickable pair measures (points, polylines and mesh points in Swift, which never fails; faces and edges through OpenCascade, which refuses only degenerate input), so "Couldn't measure · Angle 0°" is covered by `MeasureBookFailureTests.aKeptFailedDistanceSaysSo` only.
- [x] **UP-6 The shapes refusal.** Wire a solid (an Extrude) into a Union's `shapes` through a Merge: the Union says "“shapes” needs an implicit solid. To Implicit makes one from a solid." Other nodes that refuse a wire keep their old sentence without the To Implicit line. **Observed:** macOS, packaged app: through a Merge, the Union says the sentence as written. Wired directly, the wire is refused as it is made, in the canvas's words: "A solid can't connect to an implicit solid input." (2026-11-06). Through a Merge into a Mesh's `implicit`, the Mesh says ""implicit" needs an implicit solid." with no To Implicit line.

## Group MCP — the MCP server (MCP-1)

- [x] **MCP-1 Turn it on.** Launch the app; choose MetalCreator ▸ Allow AI Connections (File menu on Linux and Windows). In a terminal run `claude mcp add metalcreator -- /Applications/MetalCreator.app/Contents/MacOS/metalcreator-mcp`, then start Claude Code and ask it to list the document's nodes. An "AI connected" chip appears in the window while it is connected and goes when the client exits. The choice is still on after relaunching. **Observed:** macOS, packaged app, main 5454bef5, 2026-11-10: Allow AI Connections in the app menu made `~/Library/Application Support/MetalCreator/Connection/mcp.sock` (folder 0700, socket 0600); the client (Claude Code 2.1.319, started as `claude -p --mcp-config` pointing at the bundle's `metalcreator-mcp`, so the user's config was not changed) listed the empty document. The "AI connected" chip showed bottom-right of the viewport while a raw JSON-RPC client was connected and went when it exited. After quitting and relaunching, the menu item was still ticked, the socket was back, and the same still-running client reconnected by itself (`notifications/tools/list_changed`, then its requests answer). **Seen too (known follow-up "a second client hangs silently"):** while the raw client was connected, a second client (Claude Code) waited 30 s on initialize and gave up with CONNECT_TIMEOUT, with no message saying another client was connected.
- [x] **MCP-2 Build a part.** Ask Claude for "a 60 × 40 × 5 plate with four 4 mm holes 5 mm from the corners". The nodes appear in the graph and the part in the viewport as it works. **Observed:** macOS, packaged app, main 5454bef5, 2026-11-10: asked for "a 60 × 40 × 5 plate with four 4 mm holes 5 mm from the corners", the client built Rectangle, Extrude, Plane and Grid Pattern 2 × 2 at 50 × 30, then Hole Pattern 4 mm through, marked output; the nodes appeared in the graph and the plate with four holes in the viewport. It used one `batch`, so the whole build is one undo step named after its first edit: "Undo Add Rectangle" (by design: a batch takes its first edit's name; it reads oddly for a six-node build).
- [x] **MCP-3 Undo from Claude.** Ask Claude to undo what it did, step by step: each step leaves the graph, one per undo, and redo brings them back. The Edit menu names each step. **Observed:** macOS, packaged app, main 5454bef5, 2026-11-10: undo took the batch back in one step (graph empty, "Redo Add Rectangle" in the bar and the Edit menu); redo restored it. Two separate edits (Change Width, Rename Node) then undid one per call, newest first, the bar and Edit menu naming each ("Undo Change Width" / "Redo Rename Node" after the first). The tool replies' `changed` list is empty when no node's state changed (by design; the client found that confusing).
- [x] **MCP-4 Your step is yours.** Make an edit yourself (move a node), then ask Claude to undo. It refuses, naming your step ("The last step is yours, not mine: Undo Move."), and nothing changes. **Observed:** macOS, packaged app, main 5454bef5, 2026-11-10: after the user dragged a node (bar: "Undo Move"), the client's undo was refused with exactly "The last step is yours, not mine: Undo Move." and nothing changed.
- [x] **MCP-5 Refused while sketching.** Open a sketch (Edit sketch) and ask Claude to add a node. It refuses, saying the sketch is open and to click Finish in the sketch toolbar; after Finish the same request works. **Observed:** macOS, packaged app, main 5454bef5, 2026-11-10: with a Sketch node open in the editor, add_node was refused "MetalCreator is editing a sketch. Finish it with Done, then try again." The toolbar's button is labelled Finish, so the sentence is now "MetalCreator is editing a sketch. Click Finish in the sketch toolbar, then try again." (PR mcp-checks); after Finish the same request added the node.
- [x] **MCP-6 Switch off.** Turn Allow AI Connections off: the chip goes, and the client's next request says MetalCreator isn't running or AI connections are off. Turn it on again: the client's tools return without restarting it. **Observed:** macOS, packaged app, main 5454bef5, 2026-11-10: turning it off removed the chip; the connected client's next tools/call answered "MetalCreator isn't running, or AI connections are off: turn them on in MetalCreator ▸ Allow AI Connections." (isError) and tools/list was empty. Turning it on: the client got `notifications/tools/list_changed` and `notifications/resources/list_changed` and its next calls worked without restarting (a raw JSON-RPC client over the bridge's stdio).
- [ ] **MCP-7 Quit with Claude's changes.** Have Claude make an edit to a document, then quit (⌘Q): the usual Save / Don't Save / Cancel question appears. A request in flight when the app quits is answered "MetalCreator closed the connection before answering." **Observed:** macOS, packaged app, main 5454bef5, 2026-11-10: with the client's unsaved edits, ⌘Q showed "Do you want to save the changes to “Untitled”?" with Save / Don't Save / Cancel; while it was up, an edit was refused "MetalCreator is asking you something. Answer it, then try again."; Cancel kept the app; Don't Save quit it and removed the socket, and the client's next request answered "MetalCreator isn't running…". **Not seen:** a request in flight at the moment of quitting ("MetalCreator closed the connection before answering."): no evaluation was slow enough to quit during it (pinned headless only).
- [ ] **MCP-8 App opens after the client.** Quit MetalCreator, start Claude Code with the bridge configured (`/mcp` shows no tools), then launch MetalCreator with Allow AI Connections on: without `/mcp` reconnect, within a few seconds Claude's tool list fills in and the "AI connected" chip appears when the client first connects or asks something (a tools list, a ping), not only when it calls a tool.
- [ ] **MCP-9 App restarts under a connected client.** With Claude connected, quit and relaunch MetalCreator: Claude's next call works without reconnecting.
- [ ] **MCP-10 Second client.** With Claude Code connected, start a second client (the Claude desktop app or `claude` in another terminal): it shows "MetalCreator is already connected to another AI client…" within about two seconds, not a 30 s timeout; quit the first and the second's tools appear without a manual reconnect.
- [ ] **MCP-11 Switch off from an error state.** Run two MetalCreator windows (or a second instance): the second's menu reads "AI Connections: in use by another window" with "Turn Off AI Connections" under it; choosing it clears the state and the item reads "Allow AI Connections"; the first window's connection is unaffected.
- [ ] **MCP-12 Refused behind the export window and file panels.** Start an export (File ▸ Export… and keep the destination panel open, then confirm into a slow export if available) and ask Claude to add a node while the panel and then the sheet are up: it is refused with the matching sentence each time; after dismissing, the same request works. Repeat with File ▸ Open… and Choose Image….
- [ ] **MCP-13 Names and facts.** Ask Claude to build the plate with holes in one batch: the bar and Edit menu read "Undo Build" (not "Undo Add Rectangle"); ask "how big is the plate?" and Claude answers from the Extrude's face count and bounds without a second tool.

## Group TI — Toolbar icons

- [ ] **TI-1 Top bar and graph header icons.** On macOS and on Linux or Windows (SDL): the top bar shows Undo and Redo as arrow icons and Export as a share icon, all borderless; hovering each shows its tooltip ("Undo Add Note", "Redo", "Export"); a disabled Undo or Redo is dimmed. The Export icon opens a menu with STEP… and STL…. The graph panel's header shows, right of the path, borderless icons in three groups: Add (a plus icon) and Library (a sidebar icon, lit while the library shows), the two zoom magnifiers, and the dock switch (two segments, left and bottom half-filled panels, with the current one selected) beside Hide (an eye with a slash). Each has its tooltip; the row stays one line at the default width and the path truncates first when the panel is narrow.
- [ ] **TI-2 The dock switch.** Click the bottom-panel segment: the graph docks at the bottom and the segment shows selected; click the left one: it returns. After Hide, neither segment is selected and Tab brings the graph back. The segments read clearly on screen (no clipped glyph, no stray border). Hovering the whole of a segment, not only the glyph, shows its tooltip ("Dock left: the graph flows down"); if only the glyph does, record "tooltip over the glyph".
- [ ] **TI-3 View cube icons.** Under the view cube a house icon (Home view) and a camera icon (View options, a menu with Perspective, Orthographic, the shading modes and Set Home View) sit in one row; the house still returns to the home view.
- [ ] **TI-4 Hit boxes.** Every icon is a 24 x 24 target: press just above, below or beside a glyph (inside the 24-point square) on Undo, Redo, Export, each header icon and the cube's house and camera: the control acts (or opens its menu), the viewport does not orbit or pick, and on Linux or Windows the window does not start to drag. A press just outside the square is the viewport's again. Pinned: `ToolbarIconsWindowTests` (Undo and Home).
- [ ] **TI-5 App menu order.** Check on screen that the app menu keeps its order with Services and Settings (MetalUI #276 and #278). **Observed:**

## Group KI — KiCad board import (KI-1, KI-2, KI-3, KI-4)

- [ ] **KI-1 Import a board.** File ▸ Import KiCad Board… and choose each keyboard board in turn: an Import KiCad Board node appears wired to an Output and the board shows in the viewport. Compare the outline and every hole with KiCad's 3D viewer. **Observed:**
- [ ] **KI-2 Facts.** The node's Board section lists the KiCad version, size, thickness, copper layers, holes and components; they match KiCad's board statistics and the board setup's thickness. **Observed:**
- [ ] **KI-3 Edit in KiCad.** Change the board in KiCad (move a mounting hole, resize the outline) and save: the node's result changes at the next evaluation with no relink. **Observed:**
- [ ] **KI-4 Standoffs from mounting holes.** Wire the node's mounting holes and diameters into a Hole Pattern or Boss / Pin Pattern: the standoffs line up with the board's mounting holes. **Observed:**
- [ ] **KI-5 Origin choices.** Switch the origin between board centre, page and drill/place: the board moves as KiCad's origin does, and a board with no drill/place origin warns and falls back to its centre. **Observed:**
- [ ] **KI-6 Components.** With the `components` toggle on, each footprint's model appears on the board from the library (KiCad's 3D folders) and from the project (`${KIPRJMOD}/3dmodels`), in KiCad's place and turn, scaled and offset as the footprint's model settings say. A footprint with no model, a missing file and an unreadable one each warn. **Observed:**
- [ ] **KI-7 Back side.** A part on the back copper layer sits under the board, turned over (rotated 180° about the board's x axis), as KiCad's 3D viewer shows it; not mirrored. **Observed:**
- [ ] **KI-8 Model edited on disk.** Change a model file (replace its STEP) and save: the node's components change at the next evaluation with no relink. **Observed:**
- [ ] **KI-9 Against KiCad's STEP.** With KiCad installed, `kicad-cli pcb export step` the same board and compare with the imported board and components (File ▸ export STEP of the node's output): x and y positions match within 0.01 mm; top parts sit about the copper thickness (≈0.035 mm) lower here than in KiCad's STEP export (ruling R7). **Observed:**
- [ ] **KI-10 VRML with no STEP twin.** Put a project VRML model (`.wrl`, no STEP beside it) on a footprint with `${KIPRJMOD}`: the part appears on the node's `component meshes` output, in the same place and turn as a STEP of it would. The facts line counts it "as meshes". **Observed:**
- [ ] **KI-11 VRML scale.** A VRML exported from KiCad with a top-level `scale` (a VRML 2 `Transform` scale other than 1) lands at the right size (compare with KiCad's 3D viewer and with the library's STEP), while a library VRML without one is multiplied by 2.54 and also fits. **Observed:**
- [ ] **KI-12 IDF part.** A footprint whose model is an IDF file appears as an extruded outline of the stated height on `components`, with its holes; a THOU file is the right size. **Observed:**
- [ ] **KI-13 Stored models.** Save a KiCad 9 board with its 3D models embedded (Board Setup ▸ Embedded Files, embed the models), then move or rename the project folder and library folders away from it and import it: every footprint's model appears on `components` (or `component meshes`) as with the folders in place, with no "not found" warning; a model embedded in a footprint of a library saved into the board shows too. **Observed:**

## Group NS-1 — Curves, sheets and Import Model

- [ ] **NS-1 Open sketch curve to sheet.** Draw an open curve in a sketch (a line and an arc, not closed) and wire it to Extrude Curve: a sheet appears, shaded, not a solid; the node's facts read "sheet". **Observed:**
- [ ] **NS-2 Sweep along a 3D curve.** Make a Curve through Points with at least four points not in a plane, and Sweep a small profile along it: the sweep follows the curve with no kinks; changing a point moves it live. **Observed:**
  Note (NS-3): a degree-5 Curve through Points of seven or more points is now a true quintic interpolation, so such a curve changed shape from before NS-3. Rebuild Curve (NS-3) also gives a periodic C2 alternative for a closed degree-3 curve.
- [ ] **NS-3 Sheet back colour.** Orbit a sheet: the side facing away shows the `sheetBack` colour (blue-violet in Dracula), the front the normal shading; in Alucard and Nord too, and a ghosted sheet stays ghosted. **Observed:**
- [ ] **NS-4 Pick a sheet edge.** Pick a boundary edge of a sheet in the viewport, then change a parameter upstream (a width, a distance): the pick stays on the same edge. **Observed:**
- [ ] **NS-5 Import a supplier STEP.** File > Import Model... on a supplier's STEP with surfaces (a sheet body, loose faces and a curve if available): the node arrives wired to an Output's solid and curve inputs (wire `sheets` yourself to see a sheet-only file); solids, sheets (a file's loose faces as one sheet) and curves appear, units are right (check a known dimension), and the facts say picks last until the file changes. **Observed:**
- [ ] **NS-6 Export STEP and reopen.** Export a sheet and a curve as STEP and open the file in another CAD tool (FreeCAD, Fusion or KiCad's viewer): the shell and wire arrive intact. Exporting a sheet as 3MF is refused before the save panel; STL warns. **Observed:**

## Group NS-2 — Surfaces from curves

- [ ] **NS2-1 Network of splines.** Sketch four splines each way (a 4 x 4 grid of curves that cross) and wire the curves to Network Surface, in a shuffled order and with some reversed: one smooth sheet appears whose edges follow the outer curves, and changing a spline moves it live. **Observed:**
- [ ] **NS2-2 Patch a hole at G1 and G2.** Make a sheet with a four-sided opening: add a Rectangle (say 20 x 20 mm) and wire its `profile` to an Extrude Curve's `curve` input (`distance` 20 mm); the result is a four-walled sheet tube open at both ends. Add an Edges by Tag node wired from the Extrude Curve's `surface`, press "Pick edges in view…" and click the four edges of the top opening. Add a Boundary Patch, wire the Edges by Tag's `edges` to its `edges`, and wire both `surface` outputs to an Output: the opening is filled. Set `continuity` to G0, G1 and G2 in turn (G2 needs a four-sided opening with corners near 90 degrees, which this is; a round opening says to use G1). Turn on zebra stripes (Z): at G1 the stripes meet across the seam without a kink, at G2 they also carry on with the same curvature, at G0 they break. A Boundary Patch wired only from loose curves (no sheet edge) says "No bounding edge is a sheet's open edge, so the patch is only G0." **Observed:**
- [ ] **NS2-3 Twisted sweep.** Sweep a rectangle along a Curve through Points with `twist` 90: the section turns steadily along the path; with Rail orientation and a nonzero twist the node refuses in words and the twist control stays visible so it can be set to 0. **Observed:**
- [ ] **NS2-4 Two-rail sweep.** Sweep a profile along one rail with a second rail wired in (orientation Rail): the sections stay on both rails, and a straight-line profile is refused in words. **Observed:**


## Group NS-3 — Control points

- [ ] **NS3-1 Drag a point and undo it.** Make a Rectangle (60 x 40 mm), Profile to Curves, Planar Surface, Rebuild Surface (3 x 3 spans, degree 3), then an Edit Surface wired to an Output, and press "Edit Control Points" (or double click the node): the net shows as dashed lines and points over the sheet. Drag an inner point: the sheet bends live, the node's facts stay sensible, and one Undo ("Undo Move Control Points") puts it back; Redo moves it again. **Observed:**
- [ ] **NS3-2 Box select and an axis lock.** Drag a box on empty space round several points: they are selected and a drag moves them together; a ⌘-drag toggles points in or out. Press Z, drag: the points move along Z only (the inspector shows the lock; pressing Z again releases it); try X and Y; press N: the drag follows the surface normal at the grabbed point; on an Edit Curve node N does nothing. **Observed:**
- [ ] **NS3-3 Esc.** Start a drag and press Esc before releasing: the points snap back to where they were, the mode stays on, and Undo does not list a "Move Control Points" step for it. Press Esc with no drag: the mode ends. **Observed:**
- [ ] **NS3-4 A stale move after Rebuild changes the net.** Move a point of an Edit Surface fed by a Rebuild Surface, then change the Rebuild's spans to a smaller count: the Edit Surface warns "N control point moves no longer fit the surface's A × B net." and applies the rest; the setting keeps them, and returning to the old span count applies them again. **Observed:**
- [ ] **NS3-5 Rebuild's deviation.** Rebuild Surface on a curved sheet at a low span count: the facts show "Deviation" in millimetres and, over the node's `tolerance`, the node warns; at more spans the deviation falls and the warning goes. A Rebuild of a sheet with two faces and of a closed solid refuse in words. **Observed:**
- [ ] **NS3-6 Edit Curve on a sketch spline.** Wire a Sketch's spline (a one-piece curve) to Rebuild Curve and then Edit Curve: the net of poles shows as a polyline, dragging a pole bends the curve live; a curve of several pieces says "Edit Curve takes a curve of one piece; this one has 3. Rebuild it first." **Observed:**
- [ ] **NS3-7 The read-only net.** Select an Edit Surface node and leave the mode: its net is shown but cannot be dragged; select another node and the net goes. **Observed:**
- [ ] **NS3-8 Folds.** Drag one point of a flat net right through its neighbours until the sheet folds over itself: the node warns "The moved surface folds over itself; zebra stripes, thickening and offsets will misbehave there." Raise one point into a steep bump without folding: no warning. **Observed:**
- [ ] **NS3-9 Keys do not clash.** In the mode, X, Y, Z, N and Esc act with the pointer over the viewport and over the graph panel, and no key deletes, frames or selects nodes in the graph; outside the mode, Z still toggles zebra stripes. **Observed:**
- [ ] **NS3-10 Esc and the export sheet.** In the mode, start an export of a big model so the export sheet is up and press Esc: the export is cancelled (its Cancel) and the mode stays on. **Observed:**
- [ ] **NS3-11 Exclusivity.** While the mode is on, Measure, sketching and the model dimension tool refuse or are unavailable; a connected AI client's edits are refused with "MetalCreator is editing control points. Click Done, then try again."; New and Open end the mode; a node that gets a list says "Edit Control Points works on one surface; this node gets 3." **Observed:**

## Group NS-4 — Editing surfaces

- [ ] **NS4-1 Trim a disk and change the radius.** Make a Rectangle, Profile to Curves, Planar Surface, and a circle's curves (Profile to Curves); wire the sheet and the circle into Trim Surface (direction along the sheet's normal), choose "Pick regions in view…" and click the disk inside the circle, then Done: the preview shows the disk only (the node's `pieces` output is hidden). Change the circle's radius: the kept region follows it with no warning. Then pick the ring instead: it is kept. Keep Inside keeps the disk and Outside the ring, with no picks needed. **Observed:**
- [ ] **NS4-2 Region picks and undo.** Pick a region, then Undo ("Pick Trim Regions" is the step) and Redo; "Clear regions" is one step ("Clear Trim Regions"). Move the circle right off the sheet: the cutter divides nothing, so the node fails with "The cutter doesn't cut the surface." and "Pick regions in view…" says the same. Move it back and the picks work again. To make every pick vanish, wire the Trim's sheet input from a Planar Surface that faces the opposite way (the same profile on a plane with its normal flipped): each pick's origin is found again through the Trim's own cut tags, but the new disk faces the other way, so no candidate passes the normal check and the node fails with "None of the picked regions exist any more; pick the regions to keep again.", while "Pick regions in view…" still works and shows the pieces. Rewiring to a different Planar Surface that faces the same way instead keeps the nearest piece with "A picked region no longer matches exactly, …". A pick whose names no longer match but whose origin does (for example the cutter changes from a closed curve to an open one) keeps the nearest piece with "A picked region no longer matches exactly, …". A circle crossing a strip leaves two Outside pieces: a pick on either keeps that piece without a warning. **Observed:**
- [ ] **NS4-3 Inside on a holed profile.** Cut a sheet with a profile that has a hole (a rectangle with a round hole) and keep Inside: the band between outline and hole is kept, the hole's disk is not; Outside keeps the rest. An open curve as cutter refuses Inside and Outside in words. **Observed:**
- [ ] **NS4-4 Split a revolved sheet and zebra-check the pieces.** Revolve Curve a profile 360 degrees, Split Surface it with a plane's curves or a second sheet: the list outputs one sheet per piece, in a stable order, and each piece shows in the preview; turn on zebra stripes (Z) and the stripes run unbroken across a piece. Moving the cutter a little keeps the order; the cut edges can be picked as Edges by Tag. **Observed:**
- [ ] **NS4-5 Extend Natural and Linear.** Make a curved sheet (Loft Surface or Revolve Curve), Extend Surface one free edge by 10 mm in Natural, then Linear, with zebra stripes on: Natural carries the stripes across the old edge smoothly (G2); Linear shows a stripe bend (G1 only) but no kink in the shading. A trimmed or multi-face sheet says so in words. **Observed:**
- [ ] **NS4-6 Match G1 and G2, with zebra stripes.** Match Surface a sheet's edge to a part's edge at G0, G1 and G2 ("Pick target edge in view…"), with zebra stripes on (Z): the stripes break at the join for G0, bend but stay joined for G1 and run smoothly through for G2. (Measure's Continuity row needs an edge between two faces of one body, and a Match result is a separate sheet, so it shows no row here.) Ends more than 0.01 mm apart refuse in words. **Observed:**
- [ ] **NS4-7 Blend two sheets at G2 with two bulges.** Blend Surface between two sheets' facing edges ("Pick other edge in view…") at G2 and bulge 1, then 2: the bridge sheet bulges more, still joins both sheets, and zebra stripes run smoothly through both joins (Measure shows no Continuity row for a separate sheet's join). One closed edge and one open edge say "Blend Surface needs both edges closed, or both open." (closed edges blend: NSG-4). **Observed:**
- [ ] **NS4-8 Scrubbing.** With a G2 Match or Blend downstream of a slider-driven sheet, drag the slider: the join builds at G1 (stripes show a bend) while dragging with no warning, and after release the G2 build replaces it. **Observed:**
- [ ] **NS4-9 An apex typed as one point.** Edit Control Points on a cone's or sphere's apex: the poles on that point select together on a click, and typing a coordinate moves them as one ("Change Control Point"); a drag on a partly selected group selects the whole group first. **Observed:**
- [ ] **NS4-10 Intersection Curves and a partial periodic Rebuild.** Two crossing sheets give their intersection as curves (open ones from the smaller end, closed ones in a stable order); wire a curve to an Output. Rebuild Surface a face that covers only part of a periodic sheet: it rebuilds without "A closed surface needs at least N spans…". **Observed:**

## Group NS-5 — Back to solids

- [ ] **NS5-1 Sew an imported loose box.** Import Model a STEP or IGES file of a box written as six loose faces (one sheet of six faces), wire it into Sew at the default 0.01 mm: it becomes one solid and Boolean accepts it. With one face moved away by more than the tolerance, Sew leaves two sheets, the free edges draw in the warning colour (selection wins) and the warning counts them; raise the tolerance until the gap closes and the solid appears. **Observed:**
- [ ] **NS5-2 Thicken Front, Back and Both, with a pick.** Thicken a Planar Surface plate by 2 mm Front, Back and Both: a solid each time, the sheet's own face at the start or end as R3 says. Pick a face of the result (the top, then a wall), change the distance and the side: the pick follows its face by name (by design a pick on the sheet's own face moves between the start and end face when Front becomes Back). **Observed:**
- [ ] **NS5-3 Thicken past a curve's radius.** Thicken a Revolve Curve quarter cylinder toward its axis by more than its radius: the node refuses and names the largest distance that works; entering that distance builds. **Observed:**
- [ ] **NS5-4 Offset a sheet both ways.** Offset Surface a curved sheet by +3 mm and -3 mm: a sheet each way, on opposite sides, with zebra stripes unbroken. A folded sheet (drag a control point across) is refused in words. **Observed:**
- [ ] **NS5-5 Cap a lofted tube and section it.** Loft Surface two circles into a tube, Cap Planar Holes: a closed solid; Section it and the cap fills with hatching; an STL export works. A tube with a non-flat end stays open with a warning. **Observed:**
- [ ] **NS5-6 Split a box with a sheet and a cylinder.** Split Solid a box by a Planar Surface through its middle: two solids, in a stable order. Split it by a cylinder solid: the inside and the outside pieces. Use a sheet that crosses only half the box alone: "The tools don't cut the solid into pieces." is the refusal. Pair that dangling sheet with a second tool that does divide the box: the dangling sheet's unreached face is dropped with a warning. **Observed:**
- [ ] **NS5-7 Boolean points to Split Solid.** Wire a sheet into a Boolean's tools: the sentence says to use Split Solid (or Thicken or Sew it first). **Observed:**
- [ ] **NS5-8 A fold refusal after a control point drag.** Edit Control Points on a sheet and drag one point across the surface so it folds, then wire it to Thicken: it is refused for the fold, not built; a steep but smooth spike (one pole raised) is not called a fold. **Observed:**

## Group NS-G — NURBS gaps

- [ ] **NSG-1 Measure a thickened hole.** Make a Planar Surface plate with a round hole, wire it to Thicken (2 mm, try Front, Back and Both), then Measure the hole's wall: it shows the hole's diameter, as a cylinder does. **Observed:**
- [ ] **NSG-2 Separate Solids and Split Solid.** Sew a box's surfaces (or Thicken a plate) together with a loose Planar Surface so one value holds a solid and a sheet. Wire it to Split Solid: it refuses, "Split Solid takes a closed solid; “solid” also holds a surface. Use Separate Solids to take the solid out first." Wire it to Separate Solids instead (library: Surfaces ▸ Solids): the `solids` output lists the solid and `surfaces` the sheet, with their picks intact. Wire `solids` item 0 into Split Solid with a plane as its tool: it splits. **Observed:**
- [ ] **NSG-3 Match a tube's rim to another tube's rim.** Revolve a line 10 mm from the Z axis, 20 mm tall, 360 degrees into a tube, and a second tube of radius 12 mm that starts 5 mm below it and runs down. Wire both to Match Surface, picking the first tube's lower rim and the second tube's top rim, at G2. The first tube's rim grows to the second's with no twist in the surface and no crease at the seam; turn zebra stripes on and the stripes run unbroken across the seam and across the join. Wire the same tube to one open sheet's edge instead: Match Surface says "Match Surface can't match a closed edge to an open one." Pinned by `MatchClosedEdgeTests`. **Observed:**
- [ ] **NSG-4 Blend two tube rims at G2.** Revolve a line 10 mm from the Z axis, 20 mm tall, 360 degrees into a tube, and a second tube of radius 14 mm from z = 30 to 50. Wire both to Blend Surface, picking the first tube's top rim and the second tube's bottom rim, at G2. The bridge is one smooth ring with no twist and no crease at its seam; turn zebra stripes on and the stripes run unbroken across both joins and across the seam. Rotate the second tube's seam by 90 degrees (or revolve it the other way): the bridge still does not twist. Wire the first tube to one open sheet's edge instead: Blend Surface says "Blend Surface needs both edges closed, or both open." Pinned by `BlendSurfaceClosedEdgeTests`. **Observed:**

## Group TX — Surface textures (7d-1, 7d-2)

Build the knurled handle: Circle (diameter 20) → Extrude (40, symmetric) → Edge Filter (minimum length 50: the two circles) → Chamfer (1) → To Implicit → Texture → Mesh (export resolution 0.05) → Output. In the Texture node press "Pick Faces in View…", click the side of the handle and press Return; set Knurl to Diamond, size 1, angle 30, depth -0.4, margin 1.

- [ ] **TX-1 The knurl prints and feels like a knurl.** Export an STL at 0.05 mm and print it (or open it in a slicer and look at the grooves). Two families of grooves 0.4 mm deep cross at 30 degrees, about a millimetre apart, and a fingernail dragged along the print catches on them as on a knurled knob. **Observed:**
- [ ] **TX-2 No seam round the handle.** Turn the handle in the preview and look along the line where the cylinder's seam is, and again on the export: the grooves run on through it with no step, no gap and no doubled groove. **Observed:**
- [ ] **TX-3 The chamfered ends stay smooth.** The two chamfers and the end faces carry no groove, and the grooves fade out over the 1 mm margin before the chamfer rather than stopping at a step. Set the margin to 0.2 mm and then 3 mm: the fade follows. **Observed:**
- [ ] **TX-4 Picking feels right.** "Pick Faces in View…" tints the faces already picked and the banner reads "Click the faces to texture · N picked". Clicking adds a face, clicking it again removes it, Return (Done) writes one undo step "Pick Texture Faces", Escape writes nothing, and "Clear Faces" is one step "Clear Texture Faces". Inside a group the pick is refused in words. **Observed:**
- [ ] **TX-5 The Wrap note and the warnings read right.** On the handle the inspector's Facts shows the Wrap note ("The pitch is … mm so the pattern closes round the face."). Texture a cone (Revolve a line) and a lofted face: the cone's apex fades the texture out with the singular warning, and a stretched lofted face warns of the stretch with its figure (the spec's sentence names the stretch and gives no way out). Each warning says what is wrong, and no warning shows on the plain handle. **Observed:**
- [ ] **TX-6 A hex skin looks and prints like a hex skin.** On the texture-2 plate (60 × 40 × 10 mm, Hex Ridges on the top face, size 4, wall 0.6, depth +0.5, flank 45, margin 1), the walls are even and 0.6 mm wide, the flanks slope, and the skin fades out over the margin before the edges. Cells raises the cells instead. **Observed:**
- [ ] **TX-7 Hex round a cylinder.** Texture a cylinder's side with Hex: there is no seam. The Wrap note gives the size, and a rotation of 25° snaps to 90° with its note ("The rotation is 90° so the hexes close round the face."). **Observed:**
- [ ] **TX-8 Voronoi.** The cells look organic and about `size` across. A new seed reshuffles them. There is no seam round a cylinder. **Observed:**
- [ ] **TX-9 Image.** A logo raised on a box's top, on its bottom and on a cylinder reads the right way round from outside, not mirrored. Offset moves it, rotation turns it counter-clockwise, Tile repeats it without seams, and a picture too wide for a cylinder is refused in words. Choose, Link, Relink and Embed work as on Image Field. **Observed:**
- [ ] **TX-10 Field.** A Noise Field makes an even organic skin, and a Linear Gradient fades the texture across a face. Unwiring the field says "Wire a field into Field.". **Observed:**
- [ ] **TX-11 The inspector follows the pattern.** Switching the pattern shows only its rows, keeps the faces, depth and margin, and re-previews without a pause for a bake. **Observed:**

## Group DR-1 — Drawings: sheets, views and PDF

- [x] **DR1-1 Enter Drawing and place views.** Switch to Drawing (the top bar's switch, then ⌘⇧D back and forth), add a sheet, place a base view and drag out right, above and below views in first angle, then switch to ASME and see them mirror. **Observed:** macOS, packaged app, main a44f206e, 2026-11-27, bracket-7.2: Front base view; dragged right, above and below in first angle: right is the view from the left, below the top view, above the bottom view. ASME mirrors each projected view across the parent (the side view lands left of the front view) and flips the zone numbering and letters. The top bar's switch and ⌘⇧D both toggle.
- [ ] **DR1-2 A graph edit redraws the views.** Change a width in the graph with the drawing showing: the views redraw, faded while pending, alignment kept. **Observed:** macOS, packaged app, main a44f206e, 2026-11-27, bracket-7.2: width 60 to 90 redrew every view wider, alignment kept, the side view unchanged; undo with the drawing showing redrew at once (cached), so the 40 % pending fade was too brief to see. A graph value can't be edited from Drawing (its inspector shows drawing pages only), so the edit was made in Model.
- [ ] **DR1-3 Hidden lines and tangent edges.** Turn hidden lines and tangent edges on and off per view: dashed thin hidden lines, thin tangent lines. **Observed:** macOS, packaged app, main a44f206e, 2026-11-27, bracket-7.2: hidden lines dashed and thin, tangent edges toggle per view. Found and fixed (PR dr-check-fixes): the wall's outline in the Front view was classed as tangent edges, drawn thin and gone with tangent edges off; with the fix it stays thick. Recheck on the merged build.
- [x] **DR1-4 Sheet scale and an override.** Change the sheet's scale, then give one view a 2:1 override: it draws at 2:1 with its label. **Observed:** macOS, packaged app, main a44f206e, 2026-11-27, bracket-7.2: sheet 2 : 1 to 1 : 1 rescales the views about their centres; a 2 : 1 override on Front draws at 2 : 1 labelled "Front (2 : 1)".
- [ ] **DR1-5 PDF.** Export a PDF, open it in Preview, a browser and Acrobat Reader, print a 1:1 view at 100 % and measure it with a ruler. **Observed:** macOS, packaged app, main a44f206e, 2026-11-27, bracket-7.2: exported PDF of the sheet rendered correctly (filled arrows, text above the line, title block filled). Preview, a browser, Acrobat, printing and the ruler are left for a person.
- [ ] **DR1-6 DXF of the sheet.** Export DXF of the sheet and open it in LibreCAD or QCAD, and in AutoCAD or Autodesk's free DWG TrueView: layers, dashed hidden lines, true arcs and circles, and no repair or audit prompt in AutoCAD (R24: a prompt is a DR-1 bug). **Observed:**
- [ ] **DR1-7 DXF of a view at 1:1.** Export DXF of a plate's Top view at 1:1 and open it in laser or CAM software: true size, model coordinates. **Observed:**
- [x] **DR1-8 Title block.** Fill the title block fields, check the date and the mass with a density, and give a title with "Ω": the export warns that it is written as "?". **Observed:** macOS, packaged app, main a44f206e, 2026-11-27, bracket-7.2: title "Bracket Ω test" shows "Bracket ? test" on screen and in the PDF; the export alert reads "Exported with 1 warning" naming "Bracket Ω test"; owner, material and date filled; mass 198 g with density 7.85. Note: the save panel suggested the name "Bracket", cut at the Ω.
- [x] **DR1-9 Tabs.** Add, rename, duplicate, delete, move left and move right: each is one undo step with its name. **Observed:** macOS, packaged app, main a44f206e, 2026-11-27, bracket-7.2: New Sheet, Duplicate ("Sheet 1 copy" after Sheet 1), Rename, Move Left and Delete are each one undo step: "Undo Duplicate Sheet", "Undo Rename Sheet", "Undo Move Sheet", "Undo Delete Sheet"; Move Left is off on the first tab and Move Right on the last.
- [ ] **DR1-10 A deleted Output.** Delete the Output a view shows: the frame and sentence appear, then undo brings the view back; a mesh Output shows its warning. **Observed:**
- [ ] **DR1-11 Linux and Windows.** Drawing mode and both exports work, and the PDF's SHA-256 equals the Mac's for the same document. **Observed:**
- [ ] **DR1-12 Pan, zoom and F on a full A3 sheet.** Smooth, text crisp, line weights readable, and text sitting on the same baselines as in the exported PDF opened beside it (R13). **Observed:**
- [ ] **DR1-13 The window in Drawing.** The field legend, mesh badge and the Section, Measure and Zebra panels are gone and the slow-evaluation chip still shows; back in Model they return as they were (R28). **Observed:** macOS, packaged app, main a44f206e, 2026-11-27, bracket-7.2: in Drawing the field legend, mesh badge and Section, Measure and Zebra panels are absent and the Document Parameters return in Model; no slow evaluation happened, so the chip wasn't seen.

## Group DR-2 — Drawings: dimensions and notes

- [ ] **DR2-1 Dimension a plate.** In Front and Top with the Dimension tool: a length, two corners horizontal and vertical by where you place, ⇧ aligned, a hole's diameter, a fillet's radius, an angle. ISO text is above and parallel to the line; switch to ASME and the text is unidirectional, in breaks. **Observed:** macOS, packaged app, main a44f206e, 2026-11-27, bracket-7.2: D picks the Dimension tool; an edge and a click below placed a horizontal 52 (the straight part of the plate's bottom edge) with ISO text above the line and filled arrows in the PDF. The other kinds and ASME are not yet checked.
- [ ] **DR2-2 Moving dimensions.** Drag a dimension line and its text, nudge it with the arrows, see a short dimension's arrows go outside and a small hole's diameter on a leader. **Observed:** macOS, packaged app, main a44f206e, 2026-11-27, bracket-7.2: dragging the dimension line moves it and it stays on its edge; text drag, nudges and short-dimension arrows not yet checked. Esc: computer-use's Esc key is not delivered, so check Esc with a physical keyboard (DrawingEscapeWindowTests pin it).
- [ ] **DR2-3 Baseline, chain and ordinate.** On a row of holes. **Observed:**
- [ ] **DR2-4 Hole callouts.** On a through, a blind, a counterbored and a countersunk hole. **Observed:**
- [ ] **DR2-5 Tolerances.** ±, deviations, limits, reference, basic, and "Ø20 H7 (+0.021/0)", "Ø20 g6"; the general ISO 2768 class and the ASME table in the title block. **Observed:**
- [ ] **DR2-6 Units and decimal sign.** An inch document in ASME (".250") and a comma decimal sign in ISO. **Observed:**
- [ ] **DR2-7 Model edits.** Change a width: dimensions follow. Add a chamfer on a dimensioned edge: it turns warning-coloured with "?" and is listed with its reason; select it and click another edge to re-attach. **Observed:**
- [ ] **DR2-8 Save with a lost dimension.** Reopen: its last value shows with "?"; the save did not mark the document edited. **Observed:**
- [ ] **DR2-9 Refusals.** An isometric view refuses dimensions with its sentence and takes a note with a leader; a slanted edge refuses with decision 4's sentence. **Observed:**
- [ ] **DR2-10 Centre marks and lines.** Centre marks on face-on holes (and the view's toggle), a Centre Line on a side-on pin. **Observed:**
- [ ] **DR2-11 PDF and DXF.** Export both of the sheet and open them in Preview, Acrobat, LibreCAD and AutoCAD or TrueView: filled arrows, rotated ISO text, centre dashes, the DIMENSION and TEXT layers, no audit prompt. The DXF of a view at 1:1 with annotations opens true size in laser or CAM software. **Observed:**
- [ ] **DR2-12 Grouping.** Group the feature under a dimension: it stays held. **Observed:**
- [ ] **DR2-13 Linux and Windows.** The PDF's SHA-256 equals the Mac's for the same annotated document. **Observed:**
- [ ] **DR2-14 Tool keys.** D, H, M, L and N over the sheet pick their tools. **Observed:**

## Group DR-3 — Drawings: sections, details and auxiliary views

- [ ] **DR3-1 A straight section.** Through a plate's holes, in ISO and in ASME: the cutting line (thin chain with thick ends in ISO, thick in ASME), arrows the right way, "SECTION A-A" with its scale, the view on the side the standard puts it, hatch at 45 degrees and the holes empty. **Observed:**
- [ ] **DR3-2 A stepped section.** Through two holes at different heights: no line at the step, the hatch continuous across it. **Observed:**
- [ ] **DR3-3 Several parts and a sheet.** A section of a two-solid Output (two hatch angles) and of a sheet (its cut edge, no hatch). **Observed:**
- [ ] **DR3-4 A detail.** Of a fillet at 5 : 1: "DETAIL B (5 : 1)", the circle and letter on the parent, arcs smooth; a detail of a section clips the hatch. **Observed:**
- [ ] **DR3-5 An auxiliary view.** Of an inclined face: "VIEW C", its arrow, the face true size, a dimension on it reading true, a hole drilled square to the face reading its true diameter there and refused in Front, and a detail of the auxiliary view taking dimensions too. **Observed:**
- [ ] **DR3-6 Dimensions on a cut.** Dimension a cut edge and change the width: it follows. On a stepped section dimension an edge of its last cut, then drag the cutting line until that cut leaves the part: "?" in the warning colour, listed, never moved onto another cut's edge; undo holds it again. **Observed:**
- [ ] **DR3-7 Moving marks and parents.** Drag the cutting line and the detail circle; move the parent and the derived views come along; delete the parent and read the notices, then undo. **Observed:**
- [ ] **DR3-8 Standard switch.** Switch the standard: aligned sections move to the other side, arrows unchanged. **Observed:**
- [ ] **DR3-9 Keys.** S, E, U and Return over the sheet. **Observed:**
- [ ] **DR3-10 PDF and DXF.** Export both of the sheet: hatch on the HATCH layer, cutting lines on CENTER, letters on TEXT, opening in Preview, Acrobat, LibreCAD and AutoCAD or TrueView with no audit prompt. **Observed:**
- [ ] **DR3-11 Linux and Windows.** The hatched page's PDF SHA-256 equals the Mac's. **Observed:**

## Group DR-4 — Drawings: GD&T and manufacturing symbols

- [ ] **DR4-1 The glyphs.** The fourteen characteristic glyphs side by side against ISO 1101's table, and Ⓜ Ⓛ Ⓟ Ⓕ Ⓣ, on screen and in the PDF at 400 %. **Observed:**
- [ ] **DR4-2 Datum symbols.** Datum A on a line, on an extension line and on a dimension line, in ISO and ASME. **Observed:**
- [ ] **DR4-3 Position frames.** A position frame on a hole's Ø with A | B | C and Ⓜ; a composite position frame in ISO (two frames) and in ASME (one spanning symbol). **Observed:**
- [ ] **DR4-4 Surface symbols.** A surface symbol standing on a top line and on a leader, removal required and prohibited, Ra 1.6 and lay ⊥, in a millimetre and an inch document (µin). **Observed:**
- [ ] **DR4-5 The rules.** Flatness with a datum, perpendicularity without, position without basic dimensions, an undefined letter, a duplicated letter, concentricity after switching to ASME: each in the inspector, the CHECKS list and the export's warnings. **Observed:**
- [ ] **DR4-6 Model edits.** Change the part's width: every symbol follows. Delete the edge a datum stands on: "?" in the warning colour, listed; reattach it by a click. **Observed:**
- [ ] **DR4-7 Moving symbols.** Drag and nudge symbols, with and without their dimension; delete a dimension with a frame on it, then undo. **Observed:**
- [ ] **DR4-8 Sheet notes.** Notes, an edge break and a general surface requirement above the title block, ISO and ASME. **Observed:**
- [ ] **DR4-9 Keys.** A, G and R over the sheet pick their tools. **Observed:**
- [ ] **DR4-10 PDF and DXF.** Export both: symbols on DIMENSION, notes on TEXT, opening in Preview, Acrobat, LibreCAD and AutoCAD or TrueView with no audit prompt. **Observed:**
- [ ] **DR4-11 Linux and Windows.** The symbols page's PDF SHA-256 equals the Mac's. **Observed:**

## Group DR-5 — Drawings: assemblies, balloons, parts lists and revisions

- [ ] **DR5-1 Assembly view.** An assembly of three parts in Front and isometric: parts hide each other, hidden lines on. **Observed:**
- [ ] **DR5-2 Two copies.** Two copies of one part ballooned, then a width change: each balloon stays on its copy. **Observed:**
- [ ] **DR5-3 Lost parts.** Untick a part, delete a part's Output, break a part: the view's words and the "?" balloons. **Observed:**
- [ ] **DR5-4 Parts list.** The parts list on the title block and free, ISO and ASME columns, material and part number typed, Move Up and Down, a part with no balloon listed. **Observed:**
- [ ] **DR5-5 Isometric balloons.** Balloons in an isometric view, dragged and nudged. **Observed:**
- [ ] **DR5-6 Revision table.** New Revision A, B, … H then J, typed dates, the title block's revision following, Remove Last Revision. **Observed:**
- [ ] **DR5-7 Templates and logo.** A template saved with a logo, a new sheet from it after relaunch, the logo in the owner field, a transparent PNG's background white. **Observed:**
- [ ] **DR5-8 Bad logo and template.** A 3,000-pixel logo and a broken template file: the sentences. **Observed:**
- [ ] **DR5-9 Exports.** Export PDF of All Sheets, PDF of Sheet, SVG of Sheet: open the SVG in a browser and Inkscape (layers named, lettering the PDF's width), the PDF in Preview and Acrobat, the logo grey; the DXF in LibreCAD with the logo's rectangle. **Observed:**
- [ ] **DR5-10 Copy and paste.** Copy, cut and paste views with sections and symbols across sheets, then undo. **Observed:**
- [ ] **DR5-11 MCP.** An AI client lists the drawings, reads a sheet with a lost dimension, exports a PDF, and is refused while a sketch is open. **Observed:**
- [ ] **DR5-12 Keys.** The keys B and P over the sheet pick their tools. **Observed:**
- [ ] **DR5-13 Linux and Windows.** The assembly page's PDF and SVG SHA-256 equal the Mac's. **Observed:**
- [ ] **DR5-14 Drag speed.** On a ten-part sheet with its balloons and parts list, drag a dimension, a balloon and a view: each follows the pointer without lag, and on release the dragged item's figure (a dimension's number, a balloon's part number) is unchanged. **Observed:**
- [ ] **DR5-15 Drawing inspector height.** In a drawing, select nothing (the sheet's page), then a view, then a dimension: the inspector's glass is only as tall as the page it shows (`HuggingScroll`, gap DH-b), not the window's full height, and a page taller than the room (a dimension's, in a 1440 × 900 window) scrolls inside glass that ends at the window's foot margin instead of being cut off; nothing else in the window moves when a dimension is pressed. In the model editor, select a node with few settings and then one with many (or add many parameters): the inspector's glass hugs the first and scrolls the second the same way. **Observed:**
- [ ] **DR5-16 Sheet zoom, sharp and steady.** On the ten-part assembly sheet, zoom from 1x to 20x and back with the wheel, a pinch and the + and - keys, slowly and then fast. Upright dimension and note text, lines and arrowheads, and rotated text (a vertical dimension's figure) all stay sharp and steady: no shimmer, no pop or shift of a glyph or a line when the zoom crosses a power of two (0.7, 1.4, 2.8, 5.7, 11.3) and no line thinner than a pixel or vanishing at 0.25x. Between powers of two an edge may be a little softer than at 1x, 2x, 4x (MetalUI's resample of at most 4.4 %; gap DZ-b). Text taller than 256 px em (a 3.5 mm text past about 22x) is sharp too. The pan, the hover and a click still land on the line under the pointer at every zoom (`SheetCanvasInputTests`). On a 1x and a 2x display. **Observed:**
