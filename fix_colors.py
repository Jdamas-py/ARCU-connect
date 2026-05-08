import os

OLD_NAVY = '0xFF1E3A5F'
NEW_MAROON = '0xFF8B1A1A'
OLD_GREEN = '0xFF2E7D32'
NEW_RED = '0xFFC0392B'

# Also handle hardcoded hex in HTML/CSS
OLD_NAVY_HEX = '#1E3A5F'
NEW_MAROON_HEX = '#8B1A1A'
OLD_GREEN_HEX = '#2E7D32'
NEW_RED_HEX = '#C0392B'

dart_files = []
for root, dirs, files in os.walk('lib'):
    for f in files:
        if f.endswith('.dart'):
            dart_files.append(os.path.join(root, f))

html_css_files = []
for root, dirs, files in os.walk('arcu-admin'):
    for f in files:
        if f.endswith(('.html', '.css', '.js')):
            html_css_files.append(os.path.join(root, f))

updated = []

for path in dart_files:
    with open(path, 'r', encoding='utf-8') as f:
        content = f.read()
    new_content = content.replace(OLD_NAVY, NEW_MAROON).replace(OLD_GREEN, NEW_RED)
    if new_content != content:
        with open(path, 'w', encoding='utf-8') as f:
            f.write(new_content)
        updated.append(path)

for path in html_css_files:
    with open(path, 'r', encoding='utf-8') as f:
        content = f.read()
    new_content = (content
        .replace(OLD_NAVY_HEX, NEW_MAROON_HEX)
        .replace(OLD_GREEN_HEX, NEW_RED_HEX)
        .replace(OLD_NAVY_HEX.lower(), NEW_MAROON_HEX.lower())
        .replace(OLD_GREEN_HEX.lower(), NEW_RED_HEX.lower()))
    if new_content != content:
        with open(path, 'w', encoding='utf-8') as f:
            f.write(new_content)
        updated.append(path)

print(f"Updated {len(updated)} files:")
for p in updated:
    print(f"  {p}")
