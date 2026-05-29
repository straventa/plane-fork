# SPDX-FileCopyrightText: 2026-present Straventa
# SPDX-License-Identifier: AGPL-3.0-only
# See the LICENSE file for details.
#
# Clean-room reimplementation of the HTML-to-plain-text helper. The original
# upstream file at this path was distributed under a proprietary "Plane
# Commercial License" and is intentionally NOT included in this fork; this
# replacement is original work licensed under AGPL-3.0 like the rest of the
# repository so the fork can be published and used without a commercial grant.

# Python imports
import re

# Django imports
from django.utils.html import strip_tags


def generate_plain_text_from_html(html_content):
    """
    Convert an HTML email body into clean plain text.

    Strips <style> blocks and their contents, removes the remaining HTML tags,
    collapses runs of blank lines, and pads the result with a leading/trailing
    blank line.

    Args:
        html_content (str): The HTML content to convert to plain text.

    Returns:
        str: Plain text with markup and excess whitespace removed.
    """
    if not html_content:
        return "\n\n\n\n"

    # Drop <style>...</style> sections entirely so their CSS does not leak.
    without_styles = re.sub(
        r"<style[^>]*>.*?</style>",
        "",
        html_content,
        flags=re.DOTALL | re.IGNORECASE,
    )

    # Remove all remaining HTML tags.
    text = strip_tags(without_styles)

    # Collapse three-or-more consecutive (whitespace-only) newlines into two.
    text = re.sub(r"\n\s*\n\s*\n+", "\n\n", text)

    # Pad with a leading and trailing blank line.
    return "\n\n" + text.strip() + "\n\n"
