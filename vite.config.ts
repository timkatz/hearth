import { svelte } from "@sveltejs/vite-plugin-svelte";
import { defineConfig } from "vite";

export default defineConfig({
  root: "web",
  plugins: [svelte()],
  // The Fire tablet's browser engine lags current Chrome, so build for an older baseline.
  build: { outDir: "../dist", emptyOutDir: true, target: "es2020" },
  server: {
    host: true,
    port: 5173,
    proxy: {
      "/api": "http://localhost:8787",
      "/ws": { target: "ws://localhost:8787", ws: true },
    },
  },
});
