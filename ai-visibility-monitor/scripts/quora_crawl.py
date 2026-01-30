#!/usr/bin/env python3
"""
Quora crawler for AI Visibility Monitoring.

Crawls Quora for questions matching keywords using Google site search.
Uses Playwright for browser automation with stealth measures.
"""

import argparse
import json
import re
import sys
import time
from dataclasses import dataclass
from datetime import datetime, timezone
from pathlib import Path
from typing import Any
from urllib.parse import quote_plus, unquote

# Check for Playwright at import time
try:
    from playwright.sync_api import sync_playwright, Page
except ImportError:
    print("Error: Playwright is not installed.", file=sys.stderr)
    print("Install with: pip install playwright", file=sys.stderr)
    print("Then run: playwright install chromium", file=sys.stderr)
    sys.exit(1)


STEALTH_SCRIPT = """
// Remove webdriver property
Object.defineProperty(navigator, 'webdriver', {
    get: () => undefined,
});

// Mock chrome object
window.chrome = { runtime: {} };

// Override permissions
const originalQuery = window.navigator.permissions.query;
window.navigator.permissions.query = (parameters) => (
    parameters.name === 'notifications' ?
        Promise.resolve({ state: Notification.permission }) :
        originalQuery(parameters)
);
"""


@dataclass
class QuoraQuestion:
    """Represents a Quora question found via search."""

    title: str
    url: str
    source: str = "google_site_search"

    def to_dict(self) -> dict[str, Any]:
        return {
            "title": self.title,
            "url": self.url,
            "source": self.source,
        }


def is_question_url(url: str) -> bool:
    """Check if URL looks like a Quora question page."""
    question_patterns = [
        r"quora\.com/[A-Z]",  # Starts with capital (questions)
        r"quora\.com/What-",
        r"quora\.com/How-",
        r"quora\.com/Why-",
        r"quora\.com/Is-",
        r"quora\.com/Are-",
        r"quora\.com/Can-",
        r"quora\.com/Should-",
        r"quora\.com/Which-",
        r"quora\.com/Do-",
        r"quora\.com/Does-",
    ]
    return any(re.search(pattern, url) for pattern in question_patterns)


def extract_title_from_url(url: str) -> str:
    """Extract a readable title from Quora URL."""
    # URLs are like: quora.com/What-is-the-best-portable-monitor
    match = re.search(r"quora\.com/([A-Za-z0-9-]+)", url)
    if match:
        slug = match.group(1)
        # Convert hyphens to spaces and clean up
        title = slug.replace("-", " ")
        return title
    return ""


def clean_google_url(url: str) -> str:
    """Remove Google redirect wrapper from URLs."""
    # Google sometimes wraps URLs, extract the actual Quora URL
    if "/url?q=" in url:
        match = re.search(r"/url\?q=(https?://[^&]+)", url)
        if match:
            return unquote(match.group(1))
    return url


def extract_quora_links_from_google(
    page: Page,
    keyword: str,
    limit: int = 20,
) -> list[QuoraQuestion]:
    """Extract Quora question links from Google search results."""
    questions: list[QuoraQuestion] = []
    encoded_query = quote_plus(f"{keyword} site:quora.com")
    google_search_url = "https://www.google.com/search"
    search_url = f"{google_search_url}?q={encoded_query}&num={limit}"

    try:
        page.goto(search_url, wait_until="domcontentloaded", timeout=30000)
        page.wait_for_timeout(2000)

        # Extract search result links
        links = page.query_selector_all("a[href*='quora.com']")

        for link in links:
            try:
                href = link.get_attribute("href") or ""
                if not href or "quora.com" not in href:
                    continue

                # Filter for actual question URLs
                if not is_question_url(href):
                    continue

                # Get the visible text (title)
                title_element = link.query_selector("h3")
                if title_element:
                    title = title_element.inner_text().strip()
                else:
                    # Fallback: extract from URL
                    title = extract_title_from_url(href)

                if title and href:
                    # Clean up the URL (remove Google redirect wrapper if present)
                    clean_url = clean_google_url(href)
                    questions.append(
                        QuoraQuestion(
                            title=title,
                            url=clean_url,
                        )
                    )
            except Exception as e:
                # Skip individual link parsing errors, continue with next link
                continue

    except Exception as e:
        # Return what we have so far, error will be reported at higher level
        pass

    return questions


def crawl_quora(
    keywords: list[str],
    limit: int,
    delay: float,
    headless: bool,
) -> tuple[list[QuoraQuestion], list[str]]:
    """Crawl Quora for questions matching keywords."""
    all_questions: dict[str, QuoraQuestion] = {}  # Dedupe by URL
    errors: list[str] = []

    with sync_playwright() as p:
        browser = p.chromium.launch(
            headless=headless,
            args=[
                "--disable-blink-features=AutomationControlled",
                "--no-sandbox",
            ],
        )
        context = browser.new_context(
            user_agent="Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36",
            viewport={"width": 1920, "height": 1080},
            locale="en-US",
            timezone_id="America/New_York",
        )
        page = context.new_page()
        page.add_init_script(STEALTH_SCRIPT)

        print("Warming up browser...")
        try:
            page.goto("https://www.google.com", timeout=30000)
            time.sleep(1)
        except Exception as e:
            error_msg = f"Failed to warm up browser: {e}"
            print(f"  {error_msg}")
            errors.append(error_msg)

        for i, keyword in enumerate(keywords):
            print(f"Searching Quora for '{keyword}'...")

            try:
                questions = extract_quora_links_from_google(page, keyword, limit)
                print(f"  Found {len(questions)} questions")

                for question in questions:
                    if question.url not in all_questions:
                        all_questions[question.url] = question

            except Exception as e:
                error_msg = f"Error searching '{keyword}': {e}"
                print(f"  {error_msg}")
                errors.append(error_msg)

            # Rate limiting between requests
            if i < len(keywords) - 1:
                time.sleep(delay)

        browser.close()

    return list(all_questions.values()), errors


def main() -> int:
    """Main entry point for the Quora crawler."""
    parser = argparse.ArgumentParser(
        description="Crawl Quora for questions matching keywords using Google site search",
        formatter_class=argparse.RawDescriptionHelpFormatter,
    )

    parser.add_argument(
        "--brand",
        required=True,
        help="Brand name for metadata",
    )

    parser.add_argument(
        "--keywords",
        required=True,
        help="Comma-separated search keywords",
    )

    parser.add_argument(
        "--output",
        required=True,
        help="Output JSON file path",
    )

    parser.add_argument(
        "--limit",
        type=int,
        default=20,
        help="Max questions per keyword (default: 20)",
    )

    parser.add_argument(
        "--delay",
        type=float,
        default=3.0,
        help="Seconds between requests (default: 3)",
    )

    parser.add_argument(
        "--headless",
        action=argparse.BooleanOptionalAction,
        default=True,
        help="Run browser in headless mode (default: True, use --no-headless to show)",
    )

    args = parser.parse_args()

    # Parse comma-separated keywords
    keywords = [k.strip() for k in args.keywords.split(",") if k.strip()]

    if not keywords:
        print("Error: At least one keyword is required", file=sys.stderr)
        return 1

    # Ensure output directory exists
    output_path = Path(args.output).expanduser().resolve()
    output_path.parent.mkdir(parents=True, exist_ok=True)

    print(f"Quora Crawler")
    print(f"  Brand: {args.brand}")
    print(f"  Keywords: {keywords}")
    print(f"  Limit: {args.limit} per keyword")
    print(f"  Headless: {args.headless}")
    print()

    try:
        questions, errors = crawl_quora(
            keywords=keywords,
            limit=args.limit,
            delay=args.delay,
            headless=args.headless,
        )

        output_data = {
            "platform": "quora",
            "brand": args.brand,
            "collected_at": datetime.now(timezone.utc).isoformat(),
            "search_keywords": keywords,
            "questions": [q.to_dict() for q in questions],
            "summary": {
                "total_questions": len(questions),
            },
            "errors": errors,
        }

        output_path.write_text(json.dumps(output_data, indent=2))

        print()
        print(f"✓ Crawl complete")
        print(f"  Total questions: {len(questions)}")
        print(f"  Errors: {len(errors)}")
        print(f"  Output: {output_path}")

        return 0

    except Exception as e:
        print(f"✗ Crawl failed: {e}", file=sys.stderr)
        return 1


if __name__ == "__main__":
    sys.exit(main())
