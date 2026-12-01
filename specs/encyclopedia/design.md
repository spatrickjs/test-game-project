# Encyclopedia design

The existing field presenter registers BookButton as a UI input root. Add an encyclopedia open intent there and wire the book view through exported references. The view keeps its selection and carousel position locally. Its navigation offers tutorials and the disease catalog independently. Locked entries can be listed, with profile access gated by discovery.

## Session integration

Track discovered catalog disease IDs with the live field session in Logic. Observe the initial committed field and every subsequent successful field commit that can introduce disease, including manual seeding and simulated turns. Read the authoritative disease identity and presence from the committed field state. Publish discoveries after commit and expose a detached read-only-by-convention snapshot to the presenter. A rejected action cannot unlock a page. Initialize a fresh set when starting a new game.

Treat the open book as a modal overlay. Route touch, mouse and keyboard interaction to the book and block background field and turn actions. Coordinate opening with pending farmer arrivals so background commits cannot change the field while the book is open. Verify that closing restores field interaction without committing a gameplay action.

## Content format

See [content.example.json](content.example.json) for the proposed version 1 format. It is a standalone authoring example with one tutorial and one profile. Production content uses the same format and supplies all tutorials and all nine profiles.

| Field | Contract |
| --- | --- |
| `schema_version` | Required integer. The loader accepts version 1. |
| `pages` | Ordered array of page records with unique stable string IDs. Array order determines navigation order within each kind. |
| `kind` | `tutorial` or `disease`. Selects the reusable page layout and navigation group. |
| `title` | Required display title. |
| `disease_id` | Required only for disease pages. Matches the existing integer catalog ID. Each catalog ID has exactly one production profile. |
| `panels` | Required `left` and `right` arrays. Blocks render in array order and each panel supports vertical overflow. |
| Block `type` | `text` uses `heading` and `body`. `stage_carousel` uses `heading` and an ordered `slides` array with a visible `label` and a Godot texture `image` path per slide. A disease page requires a carousel. |

A presentation loader validates structure, catalog references, and texture paths before rendering. Keep texture paths and JSON rendering concerns in Presentation. Build the view from reusable text and carousel blocks, with a disease header that reflects the catalog entry and its status. Check full catalog coverage and stage coverage against the gameplay assets when authoring production content. Report invalid content with the offending field or path and keep the field accessible if the book cannot load.

The JSON example illustrates the layout and links to existing Rice Blast textures. Its text is sample copy. Confirm the intended book panel asset and verify final stage labels, signs, and management copy against the playable build during implementation.

## Export and verification

Expose configurable encyclopedia assets through typed exported Inspector fields. Use a reusable presentation resource to map JSON image paths to texture slots that authors can fill or replace by dragging textures from the FileSystem dock. Keep the JSON path as the lookup key when replacing a texture so the page data stays valid. Wire the book scene and its art through the same Inspector authoring workflow. Validate that each production image path resolves to an assigned texture.

Include production JSON, the book scene and artwork, carousel textures, and all other encyclopedia dependencies in the Android export. Explicitly include production JSON in the export filters and ensure assets loaded only through JSON paths are included even when they lack scene references. In the exported build, verify that the book opens and that every production page and carousel asset loads.

Write and register tests before feature implementation. Run the registered suite once in final verification after implementation is complete. Follow the [testing guidelines](../../.agents/testing-guidelines.md) for failure follow-up.
