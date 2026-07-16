/**
 * Copyright (c) 2023-present Plane Software, Inc. and contributors
 * SPDX-License-Identifier: AGPL-3.0-only
 * See the LICENSE file for details.
 */

export const API_BASE_URL = process.env.VITE_API_BASE_URL || "";
export const API_BASE_PATH = process.env.VITE_API_BASE_PATH || "";
export const API_URL = encodeURI(`${API_BASE_URL}${API_BASE_PATH}`);
// God Mode Admin App Base Url
export const ADMIN_BASE_URL = process.env.VITE_ADMIN_BASE_URL || "";
export const ADMIN_BASE_PATH = process.env.VITE_ADMIN_BASE_PATH || "";
export const GOD_MODE_URL = encodeURI(`${ADMIN_BASE_URL}${ADMIN_BASE_PATH}`);
// Publish App Base Url
export const SPACE_BASE_URL = process.env.VITE_SPACE_BASE_URL || "";
export const SPACE_BASE_PATH = process.env.VITE_SPACE_BASE_PATH || "";
export const SITES_URL = encodeURI(`${SPACE_BASE_URL}${SPACE_BASE_PATH}`);
// Live App Base Url
export const LIVE_BASE_URL = process.env.VITE_LIVE_BASE_URL || "";
export const LIVE_BASE_PATH = process.env.VITE_LIVE_BASE_PATH || "";
export const LIVE_URL = encodeURI(`${LIVE_BASE_URL}${LIVE_BASE_PATH}`);
// Web App Base Url
export const WEB_BASE_URL = process.env.VITE_WEB_BASE_URL || "";
export const WEB_BASE_PATH = process.env.VITE_WEB_BASE_PATH || "";
export const WEB_URL = encodeURI(`${WEB_BASE_URL}${WEB_BASE_PATH}`);
// straventa website url
export const WEBSITE_URL = process.env.VITE_WEBSITE_URL || "https://straventa.com";
// support email
export const SUPPORT_EMAIL = process.env.VITE_SUPPORT_EMAIL || "support@straventa.com";
// ---------------------------------------------------------------------------
// AGPL-3.0 §13 source offer
// ---------------------------------------------------------------------------
// This app is a network service built on AGPL software, so the COMPLETE
// CORRESPONDING SOURCE of the DEPLOYED code must be offered to its users. A
// bare repo URL is not sufficient: it drifts the moment the fork advances, so
// the offer would point at source that is not what is running.
//
// SOURCE_COMMIT is the full git SHA baked in at image-build time (see
// apps/web/Dockerfile.web -> ARG SOURCE_COMMIT -> ENV VITE_SOURCE_COMMIT).
// The image build FAILS if it is unset, so on any CI-built artifact this is
// always populated; the `||` fallback only ever applies to local dev servers,
// which are not a network service offered to third parties.
export const SOURCE_REPO_URL = "https://github.com/straventa/plane-fork";
export const SOURCE_COMMIT = process.env.VITE_SOURCE_COMMIT || "";
export const SOURCE_URL = SOURCE_COMMIT ? `${SOURCE_REPO_URL}/tree/${SOURCE_COMMIT}` : SOURCE_REPO_URL;

// marketing links
export const MARKETING_PRICING_PAGE_LINK = "https://straventa.com/pricing";
export const MARKETING_CONTACT_US_PAGE_LINK = "https://straventa.com/contact";
export const MARKETING_PLANE_ONE_PAGE_LINK = "https://straventa.com/one";
