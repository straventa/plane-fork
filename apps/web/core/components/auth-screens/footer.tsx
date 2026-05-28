/**
 * Straventa auth footer. Upstream showed "Join 10,000+ teams building with
 * Plane" + Plane's customer logos (Zerodha/Sony/Dolby/Accenture) — removed,
 * as those are not Straventa references.
 */

import React from "react";

export function AuthFooter() {
  return (
    <div className="flex flex-col items-center gap-6">
      <span className="text-13 whitespace-nowrap text-tertiary">Project management by Straventa</span>
    </div>
  );
}
