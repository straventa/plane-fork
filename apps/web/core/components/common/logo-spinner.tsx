/**
 * Straventa loading spinner — the bare Straventa mark, spinning per the brand
 * spec (straventa-mark-spin.svg): one rotation / 26s, linear infinite, about
 * centre. Honors prefers-reduced-motion. currentColor + text-primary for theme.
 */

export function LogoSpinner() {
  return (
    <div className="flex items-center justify-center">
      <svg
        viewBox="-130 -130 260 260"
        className="h-6 w-auto text-primary sm:h-11"
        role="img"
        aria-label="Loading"
      >
        <style>{`
          .sv-spin { animation: sv-spin 26s linear infinite; transform-box: fill-box; transform-origin: center; }
          @keyframes sv-spin { to { transform: rotate(360deg); } }
          @media (prefers-reduced-motion: reduce) { .sv-spin { animation: none; } }
        `}</style>
        <g
          className="sv-spin"
          fill="none"
          stroke="currentColor"
          strokeWidth={9}
          strokeLinecap="round"
          strokeLinejoin="round"
        >
          <rect x="0" y="-112" width="26" height="92" rx="13" transform="rotate(0)" />
          <rect x="0" y="-112" width="26" height="92" rx="13" transform="rotate(60)" />
          <rect x="0" y="-112" width="26" height="92" rx="13" transform="rotate(120)" />
          <rect x="0" y="-112" width="26" height="92" rx="13" transform="rotate(180)" />
          <rect x="0" y="-112" width="26" height="92" rx="13" transform="rotate(240)" />
          <rect x="0" y="-112" width="26" height="92" rx="13" transform="rotate(300)" />
        </g>
      </svg>
    </div>
  );
}
