export type WasmSource =
  | WebAssembly.Module
  | WebAssembly.Instance
  | SanguineEngine
  | ArrayBuffer
  | ArrayBufferView
  | Response
  | URL
  | string
  | Promise<
      | WebAssembly.Module
      | WebAssembly.Instance
      | SanguineEngine
      | ArrayBuffer
      | ArrayBufferView
      | Response
      | URL
      | string
    >;

export type SanguineDialect = "pipe" | "sanguine-pipe" | "a" | "default" | "compact" | "dsl" | "sanguine-dsl" | "b";
export type SanguineUnit = "m" | "cm" | "mm" | "um" | "in" | "ft";
export type SanguineExportFormat =
  | "glb" | "gltf" | "obj" | "stl" | "3mf" | "ply" | "off" | "usda" | "usdz" | "dae" | "amf" | "x3d" | "wrl"
  | "vox" | "dxf" | "pdf" | "step" | "stp" | "svg" | "png";
/**
 * `camera` is the last camera a script made with `camera()`, `camera:NAME` the one of that name. Cameras go with the
 * modes `shaded`, `wire` and `photo`.
 */
export type SanguineView = "quad" | "front" | "back" | "right" | "left" | "top" | "iso" | "camera" | `camera:${string}`;
export type SanguineRenderView = SanguineView;
export type SanguineRenderMode = "shaded" | "section" | "wire" | "scale" | "photo";
export type SanguineTopic = "patterns" | "look" | "deform" | "curves" | "forms" | "hair" | "rig" | "uv" | "remesh" | "scene" | "stdlib" | "limits" | "functions";

export interface SanguineSyncStatus {
  rev: number;
  stale_render: boolean;
  stale_export: boolean;
  parts: number;
  instances: number;
  last_part: string | null;
  /** The objects that a file of the last part alone leaves out: the first six names, and how many there are. */
  omitted_parts: string[];
  omitted_count: number;
  text: string;
  consumed_helpers: string[];
}

export interface SanguineLintFinding {
  severity: "warn" | "info";
  code: string;
  part: string;
  message: string;
}

export interface SanguinePartContact {
  a: string;
  b: string;
  kind: "Intersecting" | "FlushContact" | "NearGap" | "Disjoint";
  min_distance: number;
}

export interface SanguineLintReport {
  clean: boolean;
  findings: SanguineLintFinding[];
  contacts: SanguinePartContact[];
  text: string;
  critique: string | null;
}

export interface SanguineInvariants {
  verts: number;
  edges: number;
  faces: number;
  tris: number;
  watertight: boolean;
  non_manifold_edges: number;
  non_manifold_verts: number;
  boundary_edges: number;
  euler: number;
  genus: number;
  consistent_winding: boolean;
  degenerate_faces: number;
  nan_verts: number;
  components: number;
  signed_volume: number;
  volume: number;
  surface_area: number;
  bbox_min: [number, number, number];
  bbox_max: [number, number, number];
  size: [number, number, number];
  tags: Record<string, number>;
}

export interface SanguinePlanarRegion {
  orientation: string;
  normal: [number, number, number];
  offset: number;
  area: number;
  centroid: [number, number, number];
  bbox_min: [number, number, number];
  bbox_max: [number, number, number];
  span: [number, number, number];
  face_count: number;
}

export interface SanguineCylindricalFeature {
  kind: "bore" | "boss" | string;
  axis_label: string;
  axis: [number, number, number];
  center: [number, number, number];
  radius: number;
  diameter: number;
  height: number;
  arc_deg: number;
  face_count: number;
}

export interface SanguineWallThickness {
  min: number;
  /** One sample in a hundred is thinner. */
  p01: number;
  median: number;
  samples: number;
}

export interface SanguineMeshFeatures {
  bbox_min: [number, number, number];
  bbox_max: [number, number, number];
  size: [number, number, number];
  center: [number, number, number];
  surface_area: number;
  symmetry: [boolean, boolean, boolean];
  wall_thickness: SanguineWallThickness | null;
  planes: SanguinePlanarRegion[];
  cylinders: SanguineCylindricalFeature[];
}

export interface SanguineFeaturesResult {
  part: string;
  unit: SanguineUnit | string;
  text: string;
  features: SanguineMeshFeatures;
}

export interface SanguineSectionNote {
  part: string;
  z: number;
  area: number;
  perimeter: number;
  loops: number;
  bbox_min: [number, number];
  bbox_max: [number, number];
  size: [number, number];
}

export interface SanguineChordFeature {
  part: string;
  kind: "bore" | "shaft" | string;
  radius: number;
  target_tol: number;
  achieved_dev: number;
  met: boolean;
}

export interface SanguineObservation {
  ok: boolean;
  /** A shifted Boolean was accepted in the current scene history. Undo and rollback restore this flag. */
  boolean_approximate: boolean;
  elapsed_ms: number;
  parts: Record<string, SanguineInvariants>;
  diff: string;
  warnings: string[];
  /** What `section()` found, when the script called it. */
  sections?: SanguineSectionNote[];
  /** How round bores and shafts are, when a chord tolerance was asked for. */
  chord_features?: SanguineChordFeature[];
  text: string;
}

export interface SanguineIndexedTriangles {
  vertexCount: number;
  indexCount: number;
  /** x, y and z of each vertex. */
  positions: Float32Array;
  /** Three vertex numbers for each triangle. */
  indices: Uint32Array;
}

export interface LoadSanguineOptions {
  /** Create a fresh WebAssembly.Instance instead of reusing the cached engine. */
  fresh?: boolean;
}

export interface SessionEvalOptions {
  /** Modeling notation: `"pipe"` (default) or `"compact"`. */
  dialect?: SanguineDialect;
  /** Roll back on strict manifold/invariant checks or known Boolean perturbation (default `true`). */
  strict?: boolean;
  /** Model unit (`m|cm|mm|um|in|ft`; defaults to current scene unit / `"m"`). */
  unit?: SanguineUnit | string;
}

export interface EvalOptions extends SessionEvalOptions {
  /** Optional WASM module/bytes/Response/URL for edge & browser runtimes. */
  wasm?: WasmSource;
}

export interface ExportOptions extends EvalOptions {
  /** Named part to export (defaults to the last assigned part). Cannot be combined with scene: true. */
  part?: string;
  /** Export all named scene parts. Omit `part` when this is true. */
  scene?: boolean;
  /** Render resolution in pixels for PNG exports (default `512`). */
  size?: number;
  /** View of PNG renders (`quad|front|back|right|left|top|iso|camera|camera:NAME`, default `"quad"`). */
  view?: SanguineRenderView | string;
  /** Render mode of PNG renders (`shaded|section|wire|scale|photo`, default `"shaded"`). */
  mode?: SanguineRenderMode | string;
  /** Write PNG renders on a transparent background (default `false`). */
  transparent?: boolean;
  /** Draw view names and quad dividers on PNG renders (default `true`). */
  labels?: boolean;
  /** Throw instead of warn when a file of one part leaves out other objects (default `false`). */
  completeScene?: boolean;
}

export interface EngineSpecOptions {
  dialect?: SanguineDialect;
  gbnf?: boolean;
}

export interface SpecOptions extends EngineSpecOptions {
  /** Optional WASM module/bytes/Response/URL for edge & browser runtimes. */
  wasm?: WasmSource;
}

export interface TopicOptions {
  /** Optional WASM module/bytes/Response/URL for edge & browser runtimes. */
  wasm?: WasmSource;
}

/** Stateful transactional modeling session backed by the WASM engine. */
export class SanguineSession {
  /** Set the session model unit (`m`, `cm`, `mm`, `um`, `in`, `ft`). */
  setUnit(unit: SanguineUnit | string): string;
  /** Attach a file from memory for `load("name")` calls in WASM. The ending of the name tells its format. */
  insertAsset(name: string, bytes: Uint8Array): string;
  /** Evaluate a modeling script transactionally and return invariants + diff. */
  eval(code: string, opts?: SessionEvalOptions): SanguineObservation;
  /** Inspect current scene invariants without mutating state. */
  inspect(): SanguineObservation;
  /** Inspect a single named part's invariants, tags, and sync status. */
  inspectPart(part: string): string;
  /** Return revision & render/export staleness status. */
  syncStatus(): SanguineSyncStatus;
  /** Run deterministic Layer A geometric craftsmanship lint & assembly contact graph. */
  lint(opts?: { includeRawBox?: boolean; profile?: "general" | "mechanical" | "print" | "visual" }): SanguineLintReport;
  /** Copy-on-write snapshot control: `checkpoint`, `rollback`, `undo`, or `reset`. */
  tx(action: "checkpoint" | "rollback" | "undo" | "reset", tag?: string): string;
  /** Export a part as the bytes of a file. All options but `part` are for `png`. */
  exportBytes(
    format: SanguineExportFormat,
    opts?: {
      part?: string;
      size?: number;
      view?: SanguineRenderView | string;
      mode?: SanguineRenderMode | string;
      transparent?: boolean;
      labels?: boolean;
    }
  ): Uint8Array;
  /** Export a part as compact indexed triangles for direct WebGL/WebGPU upload. `normalize` fits it into a box of size 1. */
  exportIndexedTriangles(opts?: { part?: string; normalize?: boolean }): SanguineIndexedTriangles;
  /** Export all named scene parts as the bytes of one file (default `"glb"`). */
  exportSceneBytes(format?: SanguineExportFormat): Uint8Array;
  /** Render a studio PNG preview (`quad|front|back|right|left|top|iso|camera|camera:NAME`) of all named scene parts combined. */
  exportScenePngBytes(size?: number, view?: SanguineView | string): Uint8Array;
  /** Render a named view (`quad|front|back|right|left|top|iso|camera|camera:NAME`) PNG for a part or the full scene. */
  exportViewPngBytes(opts?: {
    part?: string;
    size?: number;
    view?: SanguineView | string;
    scene?: boolean;
    markRendered?: boolean;
    /** Write RGBA pixels on a transparent background. Defaults to false. */
    transparent?: boolean;
    /** Draw view names and quad dividers. Defaults to true. */
    labels?: boolean;
    /** Render mode (`shaded|section|wire|scale|photo`). Defaults to `"shaded"`. */
    mode?: SanguineRenderMode | string;
  }): Uint8Array;
  /** Whether the loaded engine can record that a scene was looked at. */
  canMarkRendered(): boolean;
  /** Record that the current scene revision has been visually rendered (e.g. after writing a PNG). */
  markRendered(): void;
  /** Render a 1200x900 dimensioned SVG blueprint of all named scene parts combined. */
  exportSceneSvg(): string;
  /** Compute topological & spatial invariants for the current or named part. */
  invariants(part?: string): SanguineInvariants;
  /** Compile (lazily cached) geometric features (planes, bores/bosses, symmetry, wall thickness). */
  features(part?: string): SanguineFeaturesResult;
  /** Release this session's memory from the WASM heap. */
  free(): void;
}

/** Loaded Sanguine WebAssembly engine instance. */
export class SanguineEngine {
  constructor(instance: WebAssembly.Instance);
  /** Return the compact language reference or formal GBNF grammar. */
  spec(opts?: EngineSpecOptions): string;
  /** Return an on-demand domain spec (`patterns|look|deform|curves|forms|hair|rig|uv|remesh|scene|stdlib|limits|functions`). */
  specTopic(topic: SanguineTopic | string): string;
  /** Create a new stateful modeling session. */
  createSession(): SanguineSession;
}

/** Load and instantiate the Sanguine WASM engine (cached by default). */
export function loadSanguine(wasmSource?: WasmSource, opts?: LoadSanguineOptions): Promise<SanguineEngine>;
/** One-shot helper: evaluate a script and return the parsed Observation. */
export function evalPipe(code: string, opts?: EvalOptions): Promise<SanguineObservation>;
/** Exports bytes only if no known Boolean shift occurred. Use a session to review approximations. */
export function exportMesh(
  code: string,
  format?: SanguineExportFormat,
  opts?: ExportOptions
): Promise<Uint8Array>;
/** One-shot helper: evaluate a script and render a 4-view studio PNG. */
export function renderPng(code: string, size?: number, opts?: ExportOptions): Promise<Uint8Array>;
/** One-shot helper: evaluate a script and render a 1200x900 dimensioned SVG blueprint string. */
export function drawSvg(code: string, opts?: ExportOptions): Promise<string>;
/** Return the compact language reference or formal GBNF grammar. */
export function getSpec(opts?: SpecOptions): Promise<string>;
/** Return an on-demand domain spec (`patterns|look|deform|curves|forms|hair|rig|uv|remesh|scene|stdlib|limits|functions`). */
export function getSpecTopic(topic: SanguineTopic | string, opts?: TopicOptions): Promise<string>;
