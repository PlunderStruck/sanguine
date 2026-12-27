/**
 * sanguine-3d/workerd — Zero-boilerplate Cloudflare Workers entrypoint.
 *
 * Selected automatically via the `workerd` export condition in package.json.
 * Statically imports `../wasm/sanguine.wasm` (matching Wrangler's default `.wasm`
 * CompiledWasm bundling rule) so `evalPipe`, `exportMesh`, `renderPng`,
 * `drawSvg`, `getSpec`, and `loadSanguine()` work with zero setup.
 */

import sanguineWasm from "../wasm/sanguine.wasm";
import { _setDefaultWasmModule } from "./edge.mjs";

_setDefaultWasmModule(sanguineWasm);

export {
  SanguineEngine,
  SanguineSession,
  loadSanguine,
  evalPipe,
  exportMesh,
  renderPng,
  drawSvg,
  getSpec,
  getSpecTopic,
} from "./edge.mjs";
