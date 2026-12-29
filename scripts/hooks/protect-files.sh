#!/bin/bash
# PreToolUse hook. Exit 2 blocks the Edit/Write and returns stderr to the agent.
set -u

path=$(jq -er '.tool_input.file_path // ""' 2>/dev/null) || {
  echo "Blocked: cannot read hook input" >&2
  exit 2
}

case "$path" in
  */Sources/GraphQLAPI/*|*/backend/graph/generated*)
    echo "Generated file. Edit graphql/ and run: make graphql-codegen" >&2
    exit 2
    ;;
  */__Snapshots__/*)
    echo "Do not edit snapshots directly. Re-record them, inspect the image, and explain the change in the commit." >&2
    exit 2
    ;;
  */.env.example)
    exit 0
    ;;
  */.env|*/.env.*)
    echo "Secrets file. Edit .env.example instead." >&2
    exit 2
    ;;
esac

exit 0
