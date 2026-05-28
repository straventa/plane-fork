/**
 * Straventa mark — exact geometry from straventa-mark-line.svg. STROKED outline
 * (pinwheel), never filled. Square viewBox; uses currentColor for theming.
 */

import * as React from "react";

import type { ISvgIcons } from "../type";

export function PlaneLogo({ width = "52", height = "52", className, color = "currentColor" }: ISvgIcons) {
  return (
    <svg
      width={width}
      height={height}
      viewBox="-130 -130 260 260"
      fill="none"
      stroke={color}
      strokeWidth="9"
      strokeLinecap="round"
      strokeLinejoin="round"
      xmlns="http://www.w3.org/2000/svg"
      className={className}
    >
      <rect x="0" y="-112" width="26" height="92" rx="13" transform="rotate(0)" />
      <rect x="0" y="-112" width="26" height="92" rx="13" transform="rotate(60)" />
      <rect x="0" y="-112" width="26" height="92" rx="13" transform="rotate(120)" />
      <rect x="0" y="-112" width="26" height="92" rx="13" transform="rotate(180)" />
      <rect x="0" y="-112" width="26" height="92" rx="13" transform="rotate(240)" />
      <rect x="0" y="-112" width="26" height="92" rx="13" transform="rotate(300)" />
    </svg>
  );
}
