#!/bin/bash

# Reset to the last pushed commit
git reset --soft 18f3cb0

# Remove original large files
rm -f chats/cline/raw/1732258170658/ui_messages.json
rm -f chats/aider/handterm-cdk/2024/09/07/.aider.llm.history

# Add split files
git add chats/cline/raw/1732258170658/ui_messages.json.part*
git add chats/aider/handterm-cdk/2024/09/07/.aider.llm.history.part*

# Commit changes
git commit -m "Replace large files with split files for LFS tracking"

# Optional: Push changes
# git push
