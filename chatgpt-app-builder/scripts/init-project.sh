#!/bin/bash
set -e

SKILL_DIR="$(dirname "$(dirname "$0")")"
TEMPLATE_DIR="$SKILL_DIR/assets/template"
PROJECT_NAME="${1:-my-chatgpt-app}"

if [ -d "$PROJECT_NAME" ]; then
  echo "Error: Directory '$PROJECT_NAME' already exists."
  exit 1
fi

echo "Creating ChatGPT App: $PROJECT_NAME"

cp -r "$TEMPLATE_DIR" "$PROJECT_NAME"

cd "$PROJECT_NAME"

if [[ "$OSTYPE" == "darwin"* ]]; then
  sed -i '' "s/{{PROJECT_NAME}}/$PROJECT_NAME/g" package.json
else
  sed -i "s/{{PROJECT_NAME}}/$PROJECT_NAME/g" package.json
fi

echo ""
echo "Project '$PROJECT_NAME' created successfully!"
echo ""
echo "Next steps:"
echo "  cd $PROJECT_NAME"
echo "  npm install"
echo "  npm run dev"
echo ""
echo "MCP Endpoint: http://localhost:3000/mcp"
