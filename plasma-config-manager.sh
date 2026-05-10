#!/usr/bin/env bash

set -euo pipefail

# ┌────────────────────────────────────────────┐

# │        مدير إعدادات بلازما (الزناد)       │

# └────────────────────────────────────────────┘

BACKUP_DIR="$HOME/.AlZanad/plasma-backups"
TIMESTAMP=$(date +"%Y%m%d-%H%M%S")
BACKUP_FILE="$BACKUP_DIR/plasma-$TIMESTAMP.tar.gz"

GREEN="\e[32m"
RED="\e[31m"
YELLOW="\e[33m"
CYAN="\e[36m"
RESET="\e[0m"

CONFIG_FILES=(
".config/plasma-org.kde.plasma.desktop-appletsrc"
".config/kwinrc"
".config/kdeglobals"
".config/plasmarc"
".config/kscreenlockerrc"
".config/ksmserverrc"
)

CONFIG_DIRS=(
".local/share/plasma"
".themes"
)

get_wallpaper() {
grep -oP '(?<=Image=).*' "$HOME/.config/plasma-org.kde.plasma.desktop-appletsrc" 2>/dev/null || true
}

save_backup() {
echo -e "${CYAN}🔄 إنشاء نسخة احتياطية...${RESET}"

mkdir -p "$BACKUP_DIR"
FILES_TO_SAVE=()

for path in "${CONFIG_FILES[@]}" "${CONFIG_DIRS[@]}"; do
if [[ -e "$HOME/$path" ]]; then
FILES_TO_SAVE+=("$path")
else
echo -e "${YELLOW}⚠️ مفقود: $path${RESET}"
fi
done

WALL=$(get_wallpaper)
if [[ -n "$WALL" && -f "$WALL" ]]; then
FILES_TO_SAVE+=("${WALL#$HOME/}")
fi

if [[ ${#FILES_TO_SAVE[@]} -eq 0 ]]; then
echo -e "${RED}❌ لا يوجد شيء للنسخ${RESET}"
exit 1
fi

tar -czf "$BACKUP_FILE" -C "$HOME" "${FILES_TO_SAVE[@]}"

if tar -tzf "$BACKUP_FILE" >/dev/null; then
echo -e "${GREEN}✅ تم الحفظ:${RESET} $BACKUP_FILE"
else
echo -e "${RED}❌ فشل التحقق من الأرشيف${RESET}"
rm -f "$BACKUP_FILE"
fi
}

list_backups() {
mapfile -t FILES < <(ls "$BACKUP_DIR"/*.tar.gz 2>/dev/null | sort)

if [[ ${#FILES[@]} -eq 0 ]]; then
echo -e "${RED}❌ لا توجد نسخ${RESET}"
return 1
fi

echo -e "${CYAN}📂 النسخ المتوفرة:${RESET}"
for i in "${!FILES[@]}"; do
printf "%2d) %s\n" "$((i+1))" "$(basename "${FILES[$i]}")"
done
}

restore_backup() {
list_backups || exit 1

echo
read -rp "🔢 اختر رقم النسخة: " NUM

mapfile -t FILES < <(ls "$BACKUP_DIR"/*.tar.gz 2>/dev/null | sort)
FILE="${FILES[$((NUM-1))]:-}"

if [[ -z "$FILE" ]]; then
echo -e "${RED}❌ اختيار غير صالح${RESET}"
exit 1
fi

echo -e "${YELLOW}⚠️ سيتم الاستبدال الكامل${RESET}"
read -rp "متأكد؟ (y/n): " CONFIRM
[[ "$CONFIRM" != "y" ]] && exit 0

TMP_DIR=$(mktemp -d)

echo -e "${CYAN}📦 فك الضغط...${RESET}"
tar -xzf "$FILE" -C "$TMP_DIR"

echo -e "${CYAN}🛑 إيقاف KDE...${RESET}"
kquitapp5 plasmashell 2>/dev/null || true
qdbus org.kde.KWin /KWin quit 2>/dev/null || true

echo -e "${CYAN}🔁 تطبيق الاسترجاع...${RESET}"
cp -r "$TMP_DIR/." "$HOME/"

echo -e "${CYAN}🚀 إعادة التشغيل...${RESET}"
kstart5 plasmashell 2>/dev/null || true

rm -rf "$TMP_DIR"

echo -e "${GREEN}🎉 تم بنجاح${RESET}"
}

# ──────────────

# الواجهة

# ──────────────

clear
echo -e "${CYAN}═══════════════════════════════════════${RESET}"
echo -e "${GREEN}   🛠 مدير إعدادات بلازما${RESET}"
echo -e "${CYAN}═══════════════════════════════════════${RESET}"
echo "1) 📦 إنشاء نسخة"
echo "2) 🔁 استرجاع"
echo "3) 🚪 خروج"
echo

read -rp "↪ اختر: " CHOICE

case "$CHOICE" in
1)
save_backup
;;
2)
restore_backup
;;
3)
exit 0
;;
*)
echo -e "${RED}❌ خيار غير صالح${RESET}"
;;
esac
