/**
 * Straventa auth footer. Upstream showed "Join 10,000+ teams building with
 * Plane" + Plane's customer logos (Zerodha/Sony/Dolby/Accenture) — removed,
 * as those are not Straventa references.
 */

import React from "react";

export function AuthFooter() {
  return (
    <div className="flex flex-col items-center gap-2">
      <span className="text-13 whitespace-nowrap text-tertiary">Project management by Straventa</span>
      {/* AGPL-3.0 §13 source offer: this app is a network service built on AGPL
          software, so the complete corresponding source must be offered to users. */}
      <a
        href="https://github.com/straventa/plane-fork"
        target="_blank"
        rel="noopener noreferrer"
        className="text-11 whitespace-nowrap text-tertiary underline underline-offset-2 hover:text-secondary"
      >
        Source code (AGPL-3.0)
      </a>
    </div>
  );
}
