#!/bin/bash

# Combine ui_messages.json parts
cat chats/cline/raw/1732258170658/ui_messages.json.part* > chats/cline/raw/1732258170658/ui_messages.json

# Combine .aider.llm.history parts
cat chats/aider/handterm-cdk/2024/09/07/.aider.llm.history.part* > chats/aider/handterm-cdk/2024/09/07/.aider.llm.history

echo "Files combined successfully."
