import { StrictMode } from "react";
import { createRoot } from "react-dom/client";
import App from "./App.tsx";
import ErrorBoundary from "./components/ErrorBoundary";
import DebugHarness from "./DebugHarness";
import "./index.css";
import { API_BASE } from "./lib/api";

console.info("[Sentient] main.tsx loaded");
console.info("[Sentient] API_BASE =", API_BASE);

const rootEl = document.getElementById("root");
const banner = document.getElementById("boot-banner");
const isDebug = new URLSearchParams(location.search).has("debug");

if (!rootEl) {
  const msg = document.createElement("div");
  msg.style.cssText = "position:fixed;top:8px;left:8px;background:#300;color:#fff;padding:6px 10px;border-radius:6px;z-index:9999";
  msg.textContent = "Error: #root not found. Check index.html";
  document.body.appendChild(msg);
} else {
  try {
    createRoot(rootEl).render(
      <StrictMode>
        <ErrorBoundary>
          {isDebug ? <DebugHarness /> : <App />}
        </ErrorBoundary>
      </StrictMode>
    );
    banner?.remove();
    console.info("[Sentient] React mounted (debug:", isDebug, ")");
  } catch (e) {
    console.error("React mount error:", e);
    if (banner) {
      banner.style.background = "#300";
      banner.style.color = "#fff";
      banner.textContent = "Mount error — see console";
    }
  }
}