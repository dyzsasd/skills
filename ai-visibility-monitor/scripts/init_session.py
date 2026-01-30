#!/usr/bin/env python3
"""
Session initialization script for AI Visibility Monitoring.

Creates a monitoring session with the required folder structure and metadata.
"""

import argparse
import json
import sys
from datetime import datetime, timezone
from pathlib import Path


def slugify(text: str) -> str:
    """Convert text to a URL-safe slug."""
    return text.lower().replace(" ", "_").replace("-", "_")


def get_iso_timestamp() -> str:
    """Get current timestamp in ISO 8601 format with UTC timezone."""
    return datetime.now(timezone.utc).isoformat()


def get_session_id(brand: str) -> str:
    """Generate session ID in format: brand_slug_YYYYMMDD_HHMMSS."""
    brand_slug = slugify(brand)
    timestamp = datetime.now(timezone.utc).strftime("%Y%m%d_%H%M%S")
    return f"{brand_slug}_{timestamp}"


def create_folder_structure(session_dir: Path) -> None:
    """Create the complete folder structure for a monitoring session."""
    subdirs = [
        "questions",
        "ai_responses/chatgpt",
        "ai_responses/gemini",
        "ai_responses/perplexity",
        "community_data/reddit",
        "community_data/quora",
        "analysis",
    ]

    for subdir in subdirs:
        (session_dir / subdir).mkdir(parents=True, exist_ok=True)


def create_session_metadata(
    session_id: str, brand: str, website: str = "", category: str = ""
) -> dict:
    """Create the session metadata structure."""
    return {
        "session_id": session_id,
        "brand": brand,
        "website": website or "",
        "category": category or "",
        "created_at": get_iso_timestamp(),
        "status": "initialized",
        "platforms": {"ai": ["chatgpt", "gemini", "perplexity"], "community": ["reddit", "quora"]},
        "workflow_progress": {
            "brand_research": False,
            "reddit_crawl": False,
            "quora_crawl": False,
            "community_analysis": False,
            "question_generation": False,
        },
        "data_collection": {
            "reddit": {
                "posts_collected": 0,
                "subreddits": [],
                "file": "community_data/reddit/comprehensive_crawl.json",
                "status": "pending",
            },
            "quora": {
                "questions_found": 0,
                "file": "community_data/quora/comprehensive_crawl.json",
                "status": "pending",
            },
        },
        "outputs": {
            "brand_research": "analysis/brand_research.md",
            "community_analysis": "analysis/community_analysis.md",
            "monitoring_questions": "questions/monitoring_questions.yaml",
            "summary": "analysis/summary.md",
        },
        "question_stats": {
            "total_questions": 0,
            "awareness_stage": 0,
            "interest_stage": 0,
            "purchase_stage": 0,
            "competitor_stage": 0,
        },
    }


def create_readme(session_dir: Path, brand: str) -> None:
    """Create a README.md file with basic instructions."""
    readme_content = f"""# {brand} - AI Visibility Monitoring Session

## Overview
This session monitors the visibility and perception of {brand} across AI systems (ChatGPT, Gemini, Perplexity) and community platforms (Reddit, Quora).

## Folder Structure

- **questions/**: Generated monitoring questions for each stage
  - `monitoring_questions.yaml`: All generated questions by funnel stage

- **ai_responses/**: AI model responses to monitoring questions
  - `chatgpt/`: ChatGPT responses
  - `gemini/`: Google Gemini responses
  - `perplexity/`: Perplexity AI responses

- **community_data/**: Community platform data collection
  - `reddit/`: Reddit posts and discussions (comprehensive_crawl.json)
  - `quora/`: Quora questions and answers (comprehensive_crawl.json)

- **analysis/**: Analysis and reporting outputs
  - `brand_research.md`: Initial brand research findings
  - `community_analysis.md`: Community sentiment and trends analysis
  - `summary.md`: Executive summary of findings

## Workflow

1. **Brand Research**: Gather initial information about the brand
2. **Reddit Crawl**: Collect relevant Reddit discussions
3. **Quora Crawl**: Collect relevant Quora questions and answers
4. **Community Analysis**: Analyze community sentiment and trends
5. **Question Generation**: Generate monitoring questions by funnel stage
6. **AI Monitoring**: Test AI system responses to generated questions

## Metadata

Session configuration and progress tracking is stored in `session_metadata.json`.

## Getting Started

The session is now initialized and ready for use. Follow the workflow steps above to begin monitoring {brand}'s visibility.
"""
    (session_dir / "README.md").write_text(readme_content)


def main() -> int:
    """Main entry point for the session initialization script."""
    parser = argparse.ArgumentParser(
        description="Initialize an AI visibility monitoring session",
        formatter_class=argparse.RawDescriptionHelpFormatter,
    )

    parser.add_argument(
        "--brand",
        required=True,
        help="Brand name to monitor",
    )

    parser.add_argument(
        "--output-dir",
        default="./monitoring_sessions",
        help="Base directory for sessions (default: ./monitoring_sessions)",
    )

    parser.add_argument(
        "--website",
        default="",
        help="Brand website URL (optional)",
    )

    parser.add_argument(
        "--category",
        default="",
        help="Product category (optional)",
    )

    args = parser.parse_args()

    # Generate session ID
    session_id = get_session_id(args.brand)

    # Create session directory
    output_base = Path(args.output_dir).expanduser().resolve()
    session_dir = output_base / session_id

    try:
        # Create folder structure
        create_folder_structure(session_dir)

        # Create metadata file
        metadata = create_session_metadata(
            session_id=session_id,
            brand=args.brand,
            website=args.website,
            category=args.category,
        )

        metadata_file = session_dir / "session_metadata.json"
        metadata_file.write_text(json.dumps(metadata, indent=2))

        # Create README
        create_readme(session_dir, args.brand)

        print(f"✓ Session initialized successfully")
        print(f"  Session ID: {session_id}")
        print(f"  Location: {session_dir}")
        print(f"  Brand: {args.brand}")
        if args.website:
            print(f"  Website: {args.website}")
        if args.category:
            print(f"  Category: {args.category}")

        return 0

    except Exception as e:
        print(f"✗ Error creating session: {e}", file=sys.stderr)
        return 1


if __name__ == "__main__":
    sys.exit(main())
