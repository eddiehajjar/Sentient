#!/usr/bin/env python3
"""
Seed script to generate and post baseline + target day data.
"""
import argparse
import os
import requests
from datetime import datetime, timedelta, timezone
from typing import List, Dict, Any


def generate_baseline_data(person_id: str, base_date: datetime) -> List[Dict[str, Any]]:
    """Generate 4 days of baseline data with normal values."""
    points = []

    # Generate 4 baseline days (date-4 to date-1)
    for day_offset in range(-4, 0):
        target_date = base_date + timedelta(days=day_offset)

        # Heart rate data (normal range)
        for hour in range(24):
            timestamp = target_date.replace(
                hour=hour, minute=0, second=0, microsecond=0, tzinfo=timezone.utc
            )
            points.append(
                {
                    "person_id": person_id,
                    "timestamp": timestamp.isoformat(),
                    "signal_type": "RESTING_HR",
                    "value": 65 + (hour % 12) * 2,  # 65-89 bpm, slight variation
                    "unit": "bpm",
                    "source": "wearable_device",
                    "provenance": "baseline_generation",
                }
            )

            # Heart rate variability
            points.append(
                {
                    "person_id": person_id,
                    "timestamp": timestamp.isoformat(),
                    "signal_type": "HRV_RMSSD",
                    "value": 45 + (hour % 8) * 3,  # 45-69 ms, good HRV
                    "unit": "ms",
                    "source": "wearable_device",
                    "provenance": "baseline_generation",
                }
            )

        # Sleep efficiency (normal)
        for hour in range(22, 24):  # Night hours
            timestamp = target_date.replace(
                hour=hour, minute=0, second=0, microsecond=0, tzinfo=timezone.utc
            )
            points.append(
                {
                    "person_id": person_id,
                    "timestamp": timestamp.isoformat(),
                    "signal_type": "SLEEP_EFFICIENCY",
                    "value": 0.88 + (hour % 4) * 0.02,  # 0.88-0.94, good sleep
                    "unit": "ratio",
                    "source": "sleep_tracker",
                    "provenance": "baseline_generation",
                }
            )

        # Skin temperature (normal)
        for hour in range(0, 24):
            timestamp = target_date.replace(
                hour=hour, minute=30, second=0, microsecond=0, tzinfo=timezone.utc
            )
            points.append(
                {
                    "person_id": person_id,
                    "timestamp": timestamp.isoformat(),
                    "signal_type": "SKIN_TEMP",
                    "value": 36.2 + (hour % 8) * 0.3,  # 36.2-38.6, normal temp
                    "unit": "celsius",
                    "source": "wearable_device",
                    "provenance": "baseline_generation",
                }
            )

        # Activity load (normal)
        for hour in range(6, 22):  # Active hours
            timestamp = target_date.replace(
                hour=hour, minute=15, second=0, microsecond=0, tzinfo=timezone.utc
            )
            points.append(
                {
                    "person_id": person_id,
                    "timestamp": timestamp.isoformat(),
                    "signal_type": "ACTIVITY_LOAD",
                    "value": 200 + (hour % 12) * 50,  # 200-800, normal activity
                    "unit": "counts",
                    "source": "activity_tracker",
                    "provenance": "baseline_generation",
                }
            )

    return points


def generate_target_data(person_id: str, target_date: datetime) -> List[Dict[str, Any]]:
    """Generate target day data with stressed values."""
    points = []

    # Heart rate data (elevated - stressed)
    for hour in range(24):
        timestamp = target_date.replace(
            hour=hour, minute=0, second=0, microsecond=0, tzinfo=timezone.utc
        )
        points.append(
            {
                "person_id": person_id,
                "timestamp": timestamp.isoformat(),
                "signal_type": "RESTING_HR",
                "value": 85 + (hour % 6) * 5,  # 85-115 bpm, elevated
                "unit": "bpm",
                "source": "wearable_device",
                "provenance": "target_generation",
            }
        )

        # Heart rate variability (reduced - stressed)
        points.append(
            {
                "person_id": person_id,
                "timestamp": timestamp.isoformat(),
                "signal_type": "HRV_RMSSD",
                "value": 25 + (hour % 4) * 2,  # 25-33 ms, poor HRV
                "unit": "ms",
                "source": "wearable_device",
                "provenance": "target_generation",
            }
        )

    # Sleep efficiency (poor - stressed)
    for hour in range(22, 24):  # Night hours
        timestamp = target_date.replace(
            hour=hour, minute=0, second=0, microsecond=0, tzinfo=timezone.utc
        )
        points.append(
            {
                "person_id": person_id,
                "timestamp": timestamp.isoformat(),
                "signal_type": "SLEEP_EFFICIENCY",
                "value": 0.75 + (hour % 4) * 0.03,  # 0.75-0.84, poor sleep
                "unit": "ratio",
                "source": "sleep_tracker",
                "provenance": "target_generation",
            }
        )

    # Skin temperature (elevated - stressed)
    for hour in range(0, 24):
        timestamp = target_date.replace(
            hour=hour, minute=30, second=0, microsecond=0, tzinfo=timezone.utc
        )
        points.append(
            {
                "person_id": person_id,
                "timestamp": timestamp.isoformat(),
                "signal_type": "SKIN_TEMP",
                "value": 37.8 + (hour % 8) * 0.4,  # 37.8-39.8, elevated temp
                "unit": "celsius",
                "source": "wearable_device",
                "provenance": "target_generation",
            }
        )

    # Activity load (high - stressed)
    for hour in range(0, 24):  # All hours
        timestamp = target_date.replace(
            hour=hour, minute=15, second=0, microsecond=0, tzinfo=timezone.utc
        )
        points.append(
            {
                "person_id": person_id,
                "timestamp": timestamp.isoformat(),
                "signal_type": "ACTIVITY_LOAD",
                "value": 650 + (hour % 12) * 80,  # 650-1010, high activity
                "unit": "counts",
                "source": "activity_tracker",
                "provenance": "target_generation",
            }
        )

    return points


def main():
    parser = argparse.ArgumentParser(description="Seed data for Sentient Health Monitor")
    parser.add_argument("--person", required=True, help="Person ID (e.g., U001)")
    parser.add_argument("--date", required=True, help="Target date (YYYY-MM-DD)")
    parser.add_argument("--port", type=int, default=8000, help="API port (default: 8000)")

    args = parser.parse_args()

    try:
        target_date = datetime.strptime(args.date, "%Y-%m-%d")
    except ValueError:
        print(f"Error: Invalid date format '{args.date}'. Use YYYY-MM-DD")
        exit(1)

    # Generate data
    baseline_points = generate_baseline_data(args.person, target_date)
    target_points = generate_target_data(args.person, target_date)
    all_points = baseline_points + target_points

    # Post to API
    api_url = f"http://127.0.0.1:{args.port}/v1/ingest"

    try:
        response = requests.post(
            api_url,
            json=all_points,
            headers={
                "Content-Type": "application/json",
                "Authorization": f"Bearer {os.environ.get('API_TOKEN', 'devtoken')}",
            },
            timeout=30,
        )

        if response.status_code == 200:
            result = response.json()
            print(f"✅ Successfully posted {result['accepted']} points")
            print(f"   Rejected: {result['rejected']}")
            if result["reasons"]:
                print(f"   Reasons: {result['reasons']}")
            print(f"   API URL: {api_url}")
            print(
                f"   Debug URL: http://127.0.0.1:{args.port}/v1/debug/day?person_id={args.person}&date={args.date}"
            )
        else:
            print(f"❌ HTTP {response.status_code}: {response.text}")
            exit(1)

    except requests.exceptions.ConnectionError:
        print(f"❌ Connection failed to {api_url}")
        print("   Make sure the API is running with: make api PORT={args.port}")
        exit(1)
    except requests.exceptions.Timeout:
        print(f"❌ Request timeout to {api_url}")
        exit(1)
    except Exception as e:
        print(f"❌ Error: {e}")
        exit(1)


if __name__ == "__main__":
    main()
