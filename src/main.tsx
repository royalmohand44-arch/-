import { StrictMode } from "react";
import { createRoot } from "react-dom/client";
import "./index.css";
import App, { ErrorBoundary } from "./App";

import { init } from "./data";

function mount() {
  const root = document.getElementById("root");
  if (!root) return;
  createRoot(root).render(
    <StrictMode>
      <ErrorBoundary>
        <App />
      </ErrorBoundary>
    </StrictMode>,
  );
}

init().catch(() => {}).finally(mount);
