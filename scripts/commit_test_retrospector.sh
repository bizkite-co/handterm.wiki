#!/bin/bash
set -euo pipefail

#!/bin/bash
set -euo pipefail

echo "PWD:"
pwd

if [ $# -ne 1 ]; then
    echo "Usage: $0 <target-repo-path>" >&2
    echo "Example: . $0 /home/mstouffer/repos/handterm-proj/handterm" >&2
    return
fi
script_dir=$( cd -- "$( dirname -- "${BASH_SOURCE[0]}" )" &> /dev/null && pwd )
echo "Script directory: $SCRIPT_DIR"
target_repo="$1"
output_base="$script_dir/commit-test-results"

echo "Script started"
echo "Target repository: $target_repo"
echo "Script directory: $script_dir"  # Debugging output
echo "Output base: $output_base"      # Debugging output

# Validate target repo exists
if [ ! -d "$target_repo" ]; then
    echo "Error: Target repo directory $target_repo does not exist" >&2
    return
fi

# Get original branch from target repo
origin_branch=$(cd "$target_repo" && git symbolic-ref --short HEAD)
echo "Original branch: $origin_branch" # Debugging

# Create parent directory for all test results, handling potential errors
mkdir -p "$output_base" || { echo "Failed to create output directory: $output_base" >&2; return ; }

# Loop through the last 10 commits
for i in {0..9}; do
  # Get the abbreviated commit hash
  commit_hash=$(cd "$target_repo" && git rev-parse --short HEAD~"$i")
  output_dir="$output_base/$commit_hash"
  mkdir -p "$output_dir" || { echo "  Failed to create output directory: $output_dir" >&2; continue; }

  # Create log files
  vitest_log="$output_dir/vitest.log"
  playwright_log="$output_dir/playwright.log"
  vitest_output="$output_dir/vitest.xml"
  playwright_output="$output_dir/playwright.xml"

  echo "Processing commit $commit_hash"

  # Skip if both output files exist
  if [ -f "$vitest_output" ] && [ -f "$playwright_output" ]; then
    echo "  Skipping - output files exist"
    continue
  fi

  # Checkout commit, handling potential errors
  (cd "$target_repo" && git checkout --force HEAD~"$i") || { echo "  Failed to checkout commit: $commit_hash" >&2; continue; }

  # Run Vitest, handling potential errors
  echo "  Running Vitest..."
  { cd "$target_repo" && npx vitest run --reporter=junit --outputFile="$vitest_output" || true; } > "$vitest_log" 2>&1

  # Run Playwright, handling potential errors and ensuring JUnit output
  echo "  Running Playwright..."
  { cd "$target_repo" && \
    PLAYWRIGHT_JUNIT_OUTPUT_NAME="$playwright_output" \
    npx playwright test --reporter=junit || true; } > "$playwright_log" 2>&1

  # Return to original branch, handling potential errors
  (cd "$target_repo" && git checkout --force "$origin_branch") || { echo "  Failed to checkout original branch" >&2; }
done

echo "Test runs completed. Results stored in $output_base"
