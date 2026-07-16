/**
 * Straventa auth footer. Upstream showed "Join 10,000+ teams building with
 * Plane" + Plane's customer logos (Zerodha/Sony/Dolby/Accenture) — removed,
 * as those are not Straventa references.
 */

import React from "react";
import { SOURCE_COMMIT, SOURCE_URL } from "@plane/constants";

export function AuthFooter() {
  return (
    <div className="flex flex-col items-center gap-2">
      <span className="text-13 whitespace-nowrap text-tertiary">Project management by Straventa</span>
      {/* AGPL-3.0 §13 source offer: this app is a network service built on AGPL
          software, so the complete corresponding source of the DEPLOYED code
          must be offered to its users. SOURCE_URL deep-links to /tree/<sha> of
          the exact commit this bundle was built from — the bare repo URL would
          drift away from what is actually running. The SHA is baked in at image
          build time and the build FAILS if it is missing, so it cannot silently
          regress to an untraceable offer. */}
      <a
        href={SOURCE_URL}
        target="_blank"
        rel="noopener noreferrer"
        title={SOURCE_COMMIT ? `Source at commit ${SOURCE_COMMIT}` : undefined}
        className="text-11 whitespace-nowrap text-tertiary underline underline-offset-2 hover:text-secondary"
      >
        Source code (AGPL-3.0){SOURCE_COMMIT ? ` — ${SOURCE_COMMIT.slice(0, 7)}` : ""}
      </a>
    </div>
  );
}
