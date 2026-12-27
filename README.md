<p align="center">
  <img src="docs/icon.png" width="128" alt="Biểu tượng Kkey">
</p>

<h1 align="center">Kkey</h1>

<p align="center">Bộ gõ tiếng Việt cho macOS, không gạch chân.</p>

<p align="center">
  <a href="https://github.com/vankhoadesign/Kkey/releases/latest"><img src="https://img.shields.io/github/v/release/vankhoadesign/Kkey?label=phi%C3%AAn%20b%E1%BA%A3n" alt="Phiên bản mới nhất"></a>
  <img src="https://img.shields.io/badge/macOS-13%2B-black" alt="macOS 13 trở lên">
  <img src="https://img.shields.io/badge/Apple%20Silicon%20%7C%20Intel-black" alt="Apple Silicon và Intel">
</p>

<p align="center">
  <a href="https://github.com/vankhoadesign/Kkey/releases/latest"><b>Tải Kkey</b></a> ·
  <a href="#cài-đặt">Cài đặt</a> ·
  <a href="#cách-gõ">Cách gõ</a> ·
  <a href="#xử-lý-sự-cố">Xử lý sự cố</a> ·
  <a href="#dành-cho-lập-trình-viên">Lập trình viên</a>
</p>

Kkey nằm trên thanh menu và chuyển phím bạn gõ thành tiếng Việt ngay trong ứng dụng đang dùng. Chữ hiện ra trực tiếp, không có dòng gạch chân chờ xác nhận như bộ gõ có sẵn của macOS.

## Tính năng

- **Telex và VNI**, đặt dấu kiểu cũ (hòa, thúy) hoặc kiểu mới (hoà, thuý).
- **Kiểm tra chính tả:** từ không phải tiếng Việt được trả về đúng các phím đã gõ, nên gõ xen tiếng Anh như `text`, `windows`, `google` ít phải chuyển chế độ.
- **Nhớ Việt/Anh theo từng ứng dụng:** ví dụ tiếng Anh trong Terminal, tiếng Việt trong Zalo.
- **Loại trừ ứng dụng:** tắt hẳn tiếng Việt ở những nơi không cần.
- **Gõ tắt:** `vn` thành `Việt Nam`, nhập và xuất được bằng tệp văn bản.
- **Sửa lỗi dư chữ do gợi ý tự điền** trong trình duyệt, Excel và Spotlight.
- **Chuyển mã** văn bản cũ TCVN3 (ABC), VNI Windows và Unicode tổ hợp sang Unicode dựng sẵn.
- **Phím chuyển tuỳ chọn**, kể cả tổ hợp chỉ gồm phím bổ trợ như `⌃⇧`.

## Cài đặt

Cần macOS 13 Ventura trở lên.

1. Tải tệp `.zip` ở [bản phát hành mới nhất](https://github.com/vankhoadesign/Kkey/releases/latest) và giải nén.
2. Kéo **Kkey.app** vào thư mục **Applications** (Ứng dụng), rồi mở từ đó.
3. macOS sẽ báo không xác minh được ứng dụng, vì Kkey chưa được Apple công chứng (notarize). Bấm **Done** (Xong), rồi vào **System Settings → Privacy & Security** (Cài đặt hệ thống → Quyền riêng tư & Bảo mật), kéo xuống và bấm **Open Anyway** (Vẫn mở).
4. Vẫn trong **Privacy & Security**, mở **Accessibility** (Trợ năng) và bật **Kkey**.
5. Chọn bàn phím **ABC** (hoặc U.S.) làm nguồn nhập của macOS.

Khi thanh menu hiện biểu tượng **VI**, bạn có thể bắt đầu gõ. Để Kkey tự chạy khi đăng nhập, bật **Cài đặt → Chung → Mở cùng máy**.

> [!NOTE]
> Kkey cần quyền Trợ năng để nhận phím bạn gõ và thay bằng chữ có dấu trong ứng dụng khác. Xem [Quyền riêng tư](#quyền-riêng-tư) để biết Kkey làm gì với các phím đó.

### Cập nhật

Bản tải từ trang phát hành kiểm tra phiên bản mới mỗi ngày một lần và báo trong menu. Kkey không tự tải hay tự thay ứng dụng: bạn tải bản mới, thoát Kkey, chép đè vào Applications rồi mở lại.

### Gỡ cài đặt

1. Tắt **Mở cùng máy** nếu đang bật, rồi chọn **Thoát Kkey** trong menu.
2. Xoá Kkey.app khỏi Applications và gỡ Kkey khỏi danh sách Trợ năng.
3. Nếu muốn xoá cả cài đặt và bảng gõ tắt, chạy `defaults delete com.kkey.inputtool` trong Terminal.

## Cách gõ

Nhấn `⌥Z` để chuyển giữa tiếng Việt và tiếng Anh.

| Kết quả | Telex | VNI |
|---|---|---|
| Sắc (á) | `s` | `1` |
| Huyền (à) | `f` | `2` |
| Hỏi (ả) | `r` | `3` |
| Ngã (ã) | `x` | `4` |
| Nặng (ạ) | `j` | `5` |
| Xoá dấu thanh | `z` | `0` |
| â, ê, ô | `aa`, `ee`, `oo` | `a6`, `e6`, `o6` |
| ơ, ư | `ow`, `uw` | `o7`, `u7` |
| ă | `aw` | `a8` |
| đ | `dd` | `d9` |

| Muốn có | Telex | VNI |
|---|---|---|
| tiếng | `tieengs` | `tie6ng1` |
| được | `dduowcj` | `d9u7o7c5` |
| trường | `truowngf` | `tru7ong2` |

**Mẹo**

- Có thể gõ dấu ở cuối từ: `tiengse` cũng ra `tiếng`, `dangd` cũng ra `đang`.
- Với Telex, `w` đứng một mình thành `ư`: `tw` ra `tư`.
- Gõ lặp phím dấu để bỏ dấu và lấy chữ gốc: `ass` ra `as`, `ww` ra `w`.
- Địa danh như `Đắk`, `Lắk` vẫn gõ được khi đang bật kiểm tra chính tả.

### Gõ tắt

Thêm từ viết tắt trong **Cài đặt → Gõ tắt**. Kkey thay từ đó khi bạn gõ dấu cách, dấu câu, Tab hoặc Enter, và giữ kiểu viết hoa:

| Đã lưu | Bạn gõ | Kết quả |
|---|---|---|
| `ko` → `không` | `ko` | không |
| | `Ko` | Không |
| | `KO` | KHÔNG |

Từ viết tắt chỉ gồm chữ cái không dấu. Tệp nhập và xuất có mỗi dòng dạng `viết tắt:nội dung`; dòng bắt đầu bằng `;` là ghi chú:

```text
; Gõ tắt của tôi
vn:Việt Nam
ko:không
```

### Biểu tượng trên thanh menu

| Biểu tượng | Ý nghĩa |
|---|---|
| **VI** (ô đặc) | Đang gõ tiếng Việt |
| **EN** (ô viền) | Đang gõ tiếng Anh, hoặc tiếng Việt đang tắt trong ứng dụng này |
| Ổ khoá | macOS đang chặn bộ gõ, thường do con trỏ ở ô mật khẩu |
| ⚠️ | Chưa có quyền Trợ năng |

## Xử lý sự cố

<details>
<summary><b>Đã bật quyền Trợ năng nhưng vẫn hiện ⚠️</b></summary>

Trong danh sách Accessibility, chọn Kkey và bấm nút trừ để xoá hẳn, thêm lại Kkey.app từ Applications, rồi mở lại Kkey.
</details>

<details>
<summary><b>Menu báo "Đang tạm ngưng: hãy chọn bàn phím ABC"</b></summary>

Bạn đang chọn một bộ gõ khác của macOS, chẳng hạn bộ gõ tiếng Việt có sẵn. Kkey tự ngưng để hai bên không cùng sửa chữ. Hãy chuyển nguồn nhập về ABC. Nếu đang chạy EVKey, OpenKey hoặc bộ gõ tương tự, hãy thoát ứng dụng đó.
</details>

<details>
<summary><b>Biểu tượng ổ khoá không mất dù không ở ô mật khẩu</b></summary>

Một ứng dụng đang bật chế độ nhập bảo mật của macOS, khi đó không bộ gõ dạng này nhận được phím. Thường gặp là mục **Secure Keyboard Entry** trong menu của Terminal hoặc iTerm2; hãy tắt mục đó. Trình quản lý mật khẩu đang chờ mở khoá cũng có thể là nguyên nhân.
</details>

<details>
<summary><b>Gõ bị dư hoặc lặp chữ trong một ứng dụng</b></summary>

Thường do ứng dụng tự điền gợi ý khi bạn gõ. Mở ứng dụng đó, bấm biểu tượng Kkey và bật **Sửa lỗi gợi ý tự điền trong…**. Safari, Chrome, Edge, Brave, Firefox, Arc, Cốc Cốc và Excel đã được bật sẵn. Nếu bật rồi mà vẫn lỗi, hãy thử tắt.
</details>

<details>
<summary><b>Tên riêng hoặc từ lạ bị trả về chữ không dấu</b></summary>

Từ đó không đúng cấu trúc âm tiết tiếng Việt. Tắt **Cài đặt → Chung → Kiểm tra chính tả** để mọi phím dấu đều có tác dụng.
</details>

### Báo lỗi

Tạo một [issue](https://github.com/vankhoadesign/Kkey/issues) kèm phiên bản Kkey, phiên bản macOS, ứng dụng gặp lỗi, các phím đã gõ và kết quả nhận được.

Nếu lỗi khó tái hiện, bật **Ghi nhật ký gỡ lỗi** trong **Cài đặt → Chung**, gõ lại, rồi lấy tệp `~/Library/Logs/Kkey.log`.

> [!WARNING]
> Nhật ký chứa các phím bạn đã gõ. Đừng gõ thông tin nhạy cảm khi đang bật, và đọc lại tệp trước khi gửi cho ai.

## Quyền riêng tư

- Phím bạn gõ được xử lý ngay trên máy. Kkey không thu thập và không gửi chúng đi đâu.
- Phím gõ chỉ được ghi vào tệp khi bạn tự bật nhật ký gỡ lỗi. Nhật ký tự tắt sau 10 phút hoặc khi mở lại ứng dụng, và chỉ lưu trên máy.
- Kết nối mạng duy nhất là hỏi GitHub về phiên bản mới. Bạn có thể tắt tự kiểm tra trong **Cài đặt → Chung**.
- Cài đặt và bảng gõ tắt được lưu trên máy của bạn.

## Dành cho lập trình viên

Kkey viết bằng Swift và không dùng thư viện bên thứ ba. Cần Swift 5.10 trở lên; nên cài Xcode đầy đủ để chạy test và build bản universal.

```sh
git clone https://github.com/vankhoadesign/Kkey.git
cd Kkey
swift test          # chạy test
./build.sh          # tạo build/Kkey.app cho máy đang dùng
./build.sh share    # tạo tệp zip cho Apple Silicon và Intel
```

`build.sh` ký bằng chứng chỉ Apple Development hoặc Developer ID đầu tiên tìm thấy. Nếu không có, ứng dụng được ký ad-hoc và bạn thường phải cấp lại quyền Trợ năng sau mỗi lần build.

### Cấu trúc

| Đường dẫn | Nội dung |
|---|---|
| `Sources/KkeyCore` | Ghép chữ, luật âm tiết, gõ tắt, chuyển mã. Không phụ thuộc giao diện |
| `Sources/Kkey` | Bắt phím, menu, cửa sổ cài đặt, kiểm tra bản mới |
| `Tests/KkeyCoreTests` | Test cho `KkeyCore` |

### Cách hoạt động

1. `KeyTap` nhận phím qua `CGEventTap` trên một luồng riêng, để giao diện không làm chậm bàn phím.
2. `Composer` tính lại cả từ từ chuỗi phím đã gõ sau mỗi lần nhấn, nên trạng thái không lệch dần.
3. Nếu chữ trên màn hình cần đổi, Kkey chỉ xoá phần khác nhau và gõ phần mới.
4. Khi kết thúc từ, Kkey áp dụng gõ tắt, hoặc trả lại chữ gốc nếu từ không hợp lệ.

### Phát hành

1. Tăng `CFBundleShortVersionString` trong `build.sh`.
2. Chạy `UPDATE_REPO=vankhoadesign/Kkey ./build.sh share`.
3. Tạo release với tag dạng `v0.5.4` và đính kèm tệp zip trong `build/`.

## Giấy phép và ghi công

Kkey là phần mềm tự do, phát hành theo [GNU General Public License v3.0](LICENSE). Bạn được dùng, sửa và chia sẻ lại; nếu phân phối bản đã sửa thì phải kèm mã nguồn theo cùng giấy phép.

Bảng mã TCVN3 và VNI Windows được lấy từ [OpenKey](https://github.com/tuyenvm/OpenKey) của Mai Vũ Tuyên, phát hành theo GPL v3.

Tác giả: **Nguyễn Văn Khoa** · [vankhoadesign@gmail.com](mailto:vankhoadesign@gmail.com)
