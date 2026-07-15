#!/bin/bash
export LC_ALL=C.UTF-8
export LANG=C.UTF-8

INPUT_FILE="$1"
BASENAME=$(basename "$INPUT_FILE" .md)
TMP_MD="/tmp/working.md"

# 1. Nettoyage de la syntaxe Obsidian
# Transforme "> [!info] Titre" en une vraie citation "> **Titre**"
sed -E 's/^> \[![a-zA-Z]+\] *(.*)/> **\1**\n>/g' "$INPUT_FILE" > "$TMP_MD"

# Nettoyage des wikilinks
sed -i -E 's/\[\[[^]|]+\|([^]]+)\]\]/\1/g' "$TMP_MD"
sed -i -E 's/\[\[([^]]+)\]\]/\1/g' "$TMP_MD"

# Nettoyage propre des emojis via Node.js (inclus dans le conteneur)
node -e "const fs = require('fs'); let t = fs.readFileSync('$TMP_MD', 'utf8'); fs.writeFileSync('$TMP_MD', t.replace(/\p{Extended_Pictographic}/gu, ''));"

# 2. Création du style visuel (CSS) pour la Kobo
cat << 'CSS_EOF' > /tmp/style.css
body { font-family: sans-serif; line-height: 1.4; }
/* Centrage du titre principal */
h1 { text-align: center; margin-top: 2em; margin-bottom: 2em; font-size: 1.8em; }
table { width: 100%; border-collapse: collapse; margin: 1em 0; font-size: 0.9em; }
th, td { border: 1px solid #666; padding: 6px; text-align: left; vertical-align: top; }
th { background-color: #e0e0e0; font-weight: bold; border-bottom: 2px solid #000; }
blockquote { border-left: 4px solid #333; background-color: #f9f9f9; padding: 0.5em 1em; margin: 1em 0; font-style: italic; }
img { max-width: 100%; height: auto; display: block; margin: 0 auto; }
CSS_EOF

# 3. Forcer Mermaid en fond blanc clair
echo '{"theme": "default", "backgroundColor": "#ffffff"}' > .mermaidconfig.json
echo '{"args": ["--no-sandbox", "--disable-setuid-sandbox"]}' > .puppeteer.json

# 4. Conversion Pandoc
pandoc "$TMP_MD" \
    -f markdown \
    -F mermaid-filter \
    --webtex \
    --css /tmp/style.css \
    --metadata title="$BASENAME" \
    -o "/tmp/${BASENAME}.epub"

# 5. Optimisation finale Kepubify
kepubify "/tmp/${BASENAME}.epub" -o "/tmp/${BASENAME}.kepub.epub"

# 6. Transfert
if [ -d "/kobo" ] && [ "$(ls -A /kobo 2>/dev/null)" ]; then
    cp "/tmp/${BASENAME}.kepub.epub" "/kobo/"
else
    cp "/tmp/${BASENAME}.kepub.epub" "/workspace/"
fi

# Nettoyage
rm -f .puppeteer.json .mermaidconfig.json "$TMP_MD" /tmp/style.css
