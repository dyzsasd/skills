#!/usr/bin/env python3
"""
Reddit crawler for AI Visibility Monitoring.

Crawls Reddit for posts matching keywords, optionally filtered by subreddit.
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
from urllib.parse import quote_plus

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
class RedditPost:
    post_id: str
    subreddit: str
    title: str
    url: str
    score: str
    num_comments: str
    created_text: str
    author: str

    def to_dict(self) -> dict[str, Any]:
        return {
            "post_id": self.post_id,
            "subreddit": self.subreddit,
            "title": self.title,
            "url": self.url,
            "score": self.score,
            "num_comments": self.num_comments,
            "created_text": self.created_text,
            "author": self.author,
        }


def build_search_url(query: str, time_filter: str, subreddit: str | None = None) -> str:
    """Build Reddit search URL for old.reddit.com."""
    encoded_query = quote_plus(query)
    if subreddit:
        return f"https://old.reddit.com/r/{subreddit}/search?q={encoded_query}&restrict_sr=on&sort=relevance&t={time_filter}"
    return f"https://old.reddit.com/search?q={encoded_query}&sort=relevance&t={time_filter}"


def extract_post_id(url: str) -> str | None:
    """Extract post ID from Reddit URL."""
    match = re.search(r"/comments/([a-z0-9]+)/", url)
    return match.group(1) if match else None


def parse_posts(page: Page, limit: int) -> list[RedditPost]:
    """Parse posts from search results page."""
    posts = []
    containers = page.query_selector_all("div.search-result-link")

    for container in containers[:limit]:
        try:
            # Title and URL
            title_el = container.query_selector("a.search-title")
            if not title_el:
                continue
            title = title_el.inner_text().strip()
            url = title_el.get_attribute("href") or ""

            # Post ID
            post_id = extract_post_id(url)
            if not post_id:
                continue

            # Subreddit
            sub_el = container.query_selector("a.search-subreddit-link")
            subreddit = sub_el.inner_text().strip() if sub_el else ""
            # Remove r/ prefix if present
            if subreddit.startswith("r/"):
                subreddit = subreddit[2:]

            # Score
            score_el = container.query_selector("span.search-score")
            score = score_el.inner_text().strip() if score_el else "0"

            # Comments
            comments_el = container.query_selector("a.search-comments")
            num_comments = comments_el.inner_text().strip() if comments_el else "0 comments"

            # Time
            time_el = container.query_selector("span.search-time")
            created_text = time_el.inner_text().strip() if time_el else ""

            # Author
            author_el = container.query_selector("a.author")
            author = author_el.inner_text().strip() if author_el else "[deleted]"

            posts.append(
                RedditPost(
                    post_id=post_id,
                    subreddit=subreddit,
                    title=title,
                    url=url,
                    score=score,
                    num_comments=num_comments,
                    created_text=created_text,
                    author=author,
                )
            )
        except Exception as e:
            print(f"  Warning: Failed to parse post: {e}")
            continue

    return posts


def crawl_reddit(
    keywords: list[str],
    subreddits: list[str] | None,
    time_filter: str,
    limit: int,
    delay: float,
    headless: bool,
) -> tuple[list[RedditPost], list[str]]:
    """Crawl Reddit for posts matching keywords."""
    all_posts: dict[str, RedditPost] = {}  # Dedupe by post_id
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
        page.goto("https://old.reddit.com", timeout=30000)
        time.sleep(2)

        search_targets: list[tuple[str, str | None]] = []
        for keyword in keywords:
            if subreddits:
                for sub in subreddits:
                    search_targets.append((keyword, sub))
            else:
                search_targets.append((keyword, None))

        for i, (keyword, subreddit) in enumerate(search_targets):
            target_desc = f"r/{subreddit}" if subreddit else "global"
            print(f"Searching '{keyword}' in {target_desc}...")

            url = build_search_url(keyword, time_filter, subreddit)

            try:
                page.goto(url, timeout=30000, wait_until="networkidle")

                if "blocked" in page.title().lower() or "whoa there" in page.content()[:500].lower():
                    error_msg = f"Blocked by Reddit for '{keyword}' in {target_desc}"
                    print(f"  {error_msg}")
                    errors.append(error_msg)
                    continue

                try:
                    page.wait_for_selector("div.search-result-link", timeout=10000)
                except Exception:
                    page.wait_for_selector("div.search-result", timeout=5000)

                posts = parse_posts(page, limit)
                print(f"  Found {len(posts)} posts")

                for post in posts:
                    if post.post_id not in all_posts:
                        all_posts[post.post_id] = post

            except Exception as e:
                error_msg = f"Error searching '{keyword}' in {target_desc}: {e}"
                print(f"  {error_msg}")
                errors.append(error_msg)

            # Rate limiting between requests
            if i < len(search_targets) - 1:
                time.sleep(delay)

        browser.close()

    return list(all_posts.values()), errors


def main() -> int:
    """Main entry point for the Reddit crawler."""
    parser = argparse.ArgumentParser(
        description="Crawl Reddit for posts matching keywords",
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
        "--subreddits",
        default=None,
        help="Comma-separated subreddits (optional, global search if omitted)",
    )

    parser.add_argument(
        "--output",
        required=True,
        help="Output JSON file path",
    )

    parser.add_argument(
        "--time-filter",
        default="month",
        choices=["hour", "day", "week", "month", "year", "all"],
        help="Time filter for search (default: month)",
    )

    parser.add_argument(
        "--limit",
        type=int,
        default=30,
        help="Max posts per keyword/subreddit combo (default: 30)",
    )

    parser.add_argument(
        "--delay",
        type=float,
        default=2.0,
        help="Seconds between requests (default: 2)",
    )

    parser.add_argument(
        "--headless",
        action=argparse.BooleanOptionalAction,
        default=True,
        help="Run browser in headless mode (default: True, use --no-headless to show)",
    )

    args = parser.parse_args()

    # Parse comma-separated values
    keywords = [k.strip() for k in args.keywords.split(",") if k.strip()]
    subreddits = None
    if args.subreddits:
        subreddits = [s.strip() for s in args.subreddits.split(",") if s.strip()]

    if not keywords:
        print("Error: At least one keyword is required", file=sys.stderr)
        return 1

    # Ensure output directory exists
    output_path = Path(args.output).expanduser().resolve()
    output_path.parent.mkdir(parents=True, exist_ok=True)

    print(f"Reddit Crawler")
    print(f"  Brand: {args.brand}")
    print(f"  Keywords: {keywords}")
    print(f"  Subreddits: {subreddits or 'global search'}")
    print(f"  Time filter: {args.time_filter}")
    print(f"  Limit: {args.limit} per search")
    print(f"  Headless: {args.headless}")
    print()

    try:
        posts, errors = crawl_reddit(
            keywords=keywords,
            subreddits=subreddits,
            time_filter=args.time_filter,
            limit=args.limit,
            delay=args.delay,
            headless=args.headless,
        )

        # Build output structure
        unique_subs = set(p.subreddit for p in posts)

        output_data = {
            "platform": "reddit",
            "brand": args.brand,
            "collected_at": datetime.now(timezone.utc).isoformat(),
            "search_config": {
                "keywords": keywords,
                "subreddits": subreddits or [],
                "time_filter": args.time_filter,
                "limit": args.limit,
            },
            "posts": [p.to_dict() for p in posts],
            "summary": {
                "total_posts": len(posts),
                "unique_subreddits": len(unique_subs),
            },
            "errors": errors,
        }

        output_path.write_text(json.dumps(output_data, indent=2))

        print()
        print(f"✓ Crawl complete")
        print(f"  Total posts: {len(posts)}")
        print(f"  Unique subreddits: {len(unique_subs)}")
        print(f"  Errors: {len(errors)}")
        print(f"  Output: {output_path}")

        return 0

    except Exception as e:
        print(f"✗ Crawl failed: {e}", file=sys.stderr)
        return 1


if __name__ == "__main__":
    sys.exit(main())
