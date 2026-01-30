# Data Collection Guide

Best practices for collecting community discussions from Reddit and Quora for brand visibility monitoring.

## Overview

This skill collects data in this order:

```
1. Brand Research → 2. Crawl Reddit → 3. Crawl Quora → 4. Analyze Data → 5. Generate Questions
```

**IMPORTANT**: Community data is collected BEFORE generating questions. This ensures questions are based on real user language and concerns.

## Reddit Data Collection (Playwright)

Reddit blocked API access, so we use Playwright browser automation instead.

### Setup

No API credentials needed. Just ensure Playwright is installed:

```bash
pip install playwright
playwright install chromium
```

Optional environment variables:
```bash
export BROWSER_HEADLESS=true
export BROWSER_EXECUTABLE_PATH=""  # Uses Playwright default
```

### Usage

```python
from crawlers.reddit import RedditCrawler

async with RedditCrawler() as crawler:
    # Search a single subreddit
    posts = await crawler.search_subreddit(
        subreddit="digitalnomad",
        query="portable monitor",
        sort="relevance",
        time_filter="year",
        limit=50
    )
    
    # Comprehensive search across multiple subreddits and keywords
    all_posts = await crawler.comprehensive_search(
        keywords=["Arzopa", "portable monitor", "USB-C display", "travel monitor"],
        subreddits=["digitalnomad", "battlestations", "monitors", "SteamDeck", "remotework"],
        time_filter="year",
        limit_per_subreddit=100
    )
```

### Output Format

```json
{
  "platform": "reddit",
  "collected_at": "2026-01-29T21:00:00Z",
  "search_config": {
    "keywords": ["Arzopa", "portable monitor"],
    "subreddits": ["digitalnomad", "battlestations"],
    "time_filter": "year"
  },
  "posts": [
    {
      "post_id": "abc123",
      "subreddit": "digitalnomad",
      "title": "Best portable monitor for travel?",
      "url": "https://reddit.com/r/digitalnomad/comments/abc123",
      "score": 45,
      "num_comments": 23,
      "created_utc": "2026-01-15T10:00:00Z",
      "author": "username"
    }
  ],
  "summary": {
    "total_posts": 690,
    "unique_subreddits": 12
  }
}
```

### Rate Limiting

- Add 2-3 second delays between page loads
- Reddit may serve CAPTCHAs for aggressive scraping
- Run during off-peak hours for better reliability
- If blocked, wait and retry with longer delays

## Quora Data Collection (Playwright)

Since Quora has no public API, we use Google site search:
1. Search `"keyword site:quora.com"` via Google
2. Extract Quora question URLs and titles
3. Return list of relevant discussions

### Usage

```python
from crawlers.quora import QuoraCrawler

async with QuoraCrawler() as crawler:
    result = await crawler.search_questions(
        keywords=["best portable monitor", "Arzopa monitor", "travel display"],
        limit_per_keyword=30
    )
```

### Output Format

```json
{
  "platform": "quora",
  "collected_at": "2026-01-29T21:30:00Z",
  "search_keywords": ["best portable monitor", "Arzopa"],
  "questions": [
    {
      "title": "What is the best portable monitor for remote work?",
      "url": "https://www.quora.com/What-is-the-best-portable-monitor-for-remote-work",
      "source": "google_site_search"
    }
  ],
  "summary": {
    "total_questions": 89
  }
}
```

### Considerations

- Quora explicitly prohibits scraping in robots.txt
- This approach uses Google as an intermediary
- Rate limit requests to avoid blocks (2-3 second delays)
- For production use, consider third-party services like Apify

## File Organization

Save collected data in the session folder:

```
monitoring_sessions/{session_id}/
├── community_data/
│   ├── reddit/
│   │   └── comprehensive_crawl.json  # All Reddit posts
│   └── quora/
│       └── comprehensive_crawl.json  # All Quora questions
├── analysis/
│   ├── brand_research.md             # Products, competitors, audiences
│   ├── community_analysis.md         # Themes and patterns extracted
│   └── summary.md                    # Executive summary
└── questions/
    └── monitoring_questions.yaml     # Generated AFTER analysis
```

## Best Practices

### 1. Search Strategy

**Keywords to include:**
- Brand name (e.g., "Arzopa")
- Product category (e.g., "portable monitor")
- Use case terms (e.g., "travel monitor", "gaming display", "Steam Deck screen")
- Feature terms (e.g., "USB-C display", "144Hz portable")
- Competitor names (for comparison context)

**Example keyword list:**
```python
keywords = [
    "Arzopa",                    # Brand name
    "portable monitor",          # Category
    "travel monitor",            # Use case
    "USB-C portable display",    # Feature
    "Steam Deck external screen" # Use case + platform
]
```

### 2. Subreddit Selection

**Start with:**
- Category subreddits (r/monitors, r/laptops)
- Use-case communities (r/digitalnomad, r/remotework, r/WorkFromHome)
- Platform-specific (r/SteamDeck, r/NintendoSwitch)
- Lifestyle/showcase (r/battlestations, r/homeoffice)
- General tech (r/gadgets, r/buildapc)

**Typical list for portable monitors:**
```python
subreddits = [
    "monitors",        # Technical discussions
    "digitalnomad",    # Remote work travelers
    "remotework",      # Remote workers
    "WorkFromHome",    # WFH professionals
    "SteamDeck",       # Gaming handheld
    "NintendoSwitch",  # Console gaming
    "battlestations",  # Desk setups
    "laptops",         # Laptop accessories
    "buildapc",        # PC builders
    "gadgets",         # Consumer electronics
    "homeoffice",      # Home office setup
    "pcmasterrace"     # PC enthusiasts
]
```

### 3. Time Filters

| Filter | Use When |
|--------|----------|
| `year` | Default - captures seasonal trends |
| `month` | Recent discussions only |
| `week` | Very current topics |
| `all` | Comprehensive historical data |

### 4. Rate Limiting

- **Reddit**: 2-3 second delay between page loads
- **Quora**: 3-5 second delay between Google searches
- Run during off-peak hours (early morning or late night)
- If CAPTCHAs appear, wait 10+ minutes before retrying

### 5. Error Handling

- Errors are logged and returned in the result
- Partial results are still usable
- Retry failed searches manually if needed
- If consistently blocked, try from a different network

## Troubleshooting

**Reddit: "Page not loading" or "Timeout"**
- Check network connectivity
- Increase page timeout in crawler config
- Try running in non-headless mode: `BROWSER_HEADLESS=false`
- Clear browser cache

**Reddit: "CAPTCHA detected"**
- Add longer delays between requests (5+ seconds)
- Wait 10-30 minutes before retrying
- Try from a different IP/network
- Use VPN if available

**Quora: "No results found"**
- Try different keyword variations
- Google may be blocking automated requests
- Add longer delays between searches
- Try from a different IP

**Browser crashes**
- Check available system memory
- Reduce concurrent operations
- Clear Playwright cache: `playwright install --clean`
- Restart with fresh browser instance

**General: "Element not found"**
- Reddit/Quora may have updated their page structure
- Check if selectors in crawler code need updating
- Try running in non-headless mode to see what's happening
