#!/bin/sh
# Đóng gói và ký Kkey.app. Bật kiểm tra bản mới: UPDATE_REPO=chủ/tên-repo ./build.sh
# Đóng gói để gửi người khác (Apple Silicon + Intel, kèm hướng dẫn): ./build.sh share
# Ký bằng cùng một chứng chỉ để không phải cấp quyền lại sau mỗi lần build.
set -eu
cd "$(dirname "$0")"
MODE=${1:-}
case "$MODE" in
  "") set -- ;;
  share) set -- --arch arm64 --arch x86_64 ;;
  *) echo "Cách dùng: ./build.sh [share]" >&2; exit 1 ;;
esac
swift build -c release "$@"
APP=build/Kkey.app
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS"
cp "$(swift build -c release "$@" --show-bin-path)/Kkey" "$APP/Contents/MacOS/Kkey"
mkdir -p "$APP/Contents/Resources"
cp Resources/AppIcon.icns "$APP/Contents/Resources/"
cat > "$APP/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>CFBundleIdentifier</key><string>com.kkey.inputtool</string>
  <key>CFBundleName</key><string>Kkey</string>
  <key>CFBundleExecutable</key><string>Kkey</string>
  <key>CFBundleIconFile</key><string>AppIcon</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleShortVersionString</key><string>0.5.4</string>
  <key>CFBundleVersion</key><string>1</string>
  <key>LSMinimumSystemVersion</key><string>13.0</string>
  <key>LSUIElement</key><true/>
  <key>KkeyUpdateRepo</key><string>${UPDATE_REPO:-}</string>
</dict></plist>
PLIST
IDENTITY=$(security find-identity -v -p codesigning | awk '/Apple Development|Developer ID/ {print $2; exit}')
codesign --force --sign "${IDENTITY:--}" "$APP"
echo "Đã tạo $APP"

if [ "$MODE" = share ]; then
  codesign --verify --strict "$APP"
  VERSION=$(/usr/libexec/PlistBuddy -c 'Print CFBundleShortVersionString' "$APP/Contents/Info.plist")
  DIR="build/Kkey-$VERSION"
  rm -rf "$DIR" "$DIR.zip"
  mkdir "$DIR"
  ditto "$APP" "$DIR/Kkey.app"
  cat > "$DIR/HUONG-DAN.txt" <<'TXT'
CÀI KKEY (cần macOS 13 trở lên)

1. Kéo Kkey.app vào thư mục Applications (Ứng dụng), rồi mở từ đó.
2. macOS sẽ báo không xác minh được ứng dụng. Bấm Done (Xong), đừng bấm
   Move to Trash (Chuyển vào Thùng rác).
3. Mở System Settings > Privacy & Security (Cài đặt hệ thống > Quyền riêng tư
   & Bảo mật), kéo xuống dưới, bấm Open Anyway (Vẫn mở) cạnh dòng Kkey.
   Trên macOS 13-14, có thể bấm chuột phải vào Kkey rồi chọn Open (Mở).
4. Cũng trong Privacy & Security, vào Accessibility (Trợ năng) và bật Kkey.
   Kkey cần quyền này để nhận phím bạn gõ và chuyển thành tiếng Việt.

Khi có bản mới: thoát Kkey, chép đè bản mới vào Applications, rồi mở lại.
Nếu macOS lại chặn, làm lại bước 3.
TXT
  ditto -c -k --keepParent "$DIR" "$DIR.zip"
  rm -rf "$DIR"
  echo "Đã tạo $DIR.zip"
fi
