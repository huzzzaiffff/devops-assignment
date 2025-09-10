#!/bin/bash
set -e

HOST="dev.local"
OUT="/tmp/ingress_report.txt"

# Start fresh report
echo "Ingress Validation Report" > "$OUT"
echo "=========================" >> "$OUT"

# Loop through endpoints
for path in blue green; do
    echo "" >> "$OUT"
    echo "Testing /$path ..." >> "$OUT"

    statuses=()
    latencies=()

    # Run 10 requests
    for i in {1..10}; do
        result=$(curl -s -o /dev/null -w "%{http_code} %{time_total}" http://$HOST/$path)
        code=$(echo $result | awk '{print $1}')
        time=$(echo $result | awk '{print $2}')
        statuses+=($code)
        latencies+=($time)
    done

    # Compute stats
    non200=$(echo "${statuses[@]}" | tr ' ' '\n' | grep -v 200 | wc -l)
    min=$(echo "${latencies[@]}" | tr ' ' '\n' | sort -n | head -1)
    max=$(echo "${latencies[@]}" | tr ' ' '\n' | sort -n | tail -1)
    sum=$(echo "${latencies[@]}" | tr ' ' '\n' | awk '{s+=$1} END{print s}')
    avg=$(echo "$sum / 10" | bc -l)

    # Write summary
    echo "Summary for /$path:" >> "$OUT"
    echo "  Non-200 responses: $non200" >> "$OUT"
    echo "  Min latency: $min s" >> "$OUT"
    echo "  Avg latency: $avg s" >> "$OUT"
    echo "  Max latency: $max s" >> "$OUT"
done

echo "✅ Report saved at $OUT"

