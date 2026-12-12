# KitchenLoop

Ứng dụng di động quản lý trọn vòng nấu ăn tại nhà: lưu công thức, lên thực đơn tuần, đi chợ, theo dõi tủ lạnh,
nấu theo từng bước và thống kê chi tiêu. Xây dựng bằng Flutter và Firebase.

![Flutter](https://img.shields.io/badge/Flutter-3.41-02569B?logo=flutter&logoColor=white)
![Dart](https://img.shields.io/badge/Dart-3.11-0175C2?logo=dart&logoColor=white)
![Firebase](https://img.shields.io/badge/Firebase-Auth%20%7C%20Firestore-DD2C00?logo=firebase&logoColor=white)
![Android](https://img.shields.io/badge/Android-7.0%2B-3DDC84?logo=android&logoColor=white)

<p align="center">
  <img src="docs/images/cong-thuc.webp" width="24%" alt="Sổ công thức">
  <img src="docs/images/chi-tiet.webp" width="24%" alt="Chi tiết công thức">
  <img src="docs/images/che-do-nau.webp" width="24%" alt="Chế độ nấu từng bước">
  <img src="docs/images/thuc-don-tuan.webp" width="24%" alt="Thực đơn tuần">
</p>
<p align="center">
  <img src="docs/images/tu-lanh.webp" width="24%" alt="Tủ lạnh và gợi ý món">
  <img src="docs/images/thong-ke.webp" width="24%" alt="Thống kê bếp theo tuần">
  <img src="docs/images/cong-dong.webp" width="24%" alt="Cộng đồng">
  <img src="docs/images/che-do-toi.webp" width="24%" alt="Giao diện tối">
</p>

## Mục lục

- [Giới thiệu](#giới-thiệu)
- [Tính năng](#tính-năng)
- [Công nghệ](#công-nghệ)
- [Kiến trúc](#kiến-trúc)
- [Dữ liệu và bảo mật](#dữ-liệu-và-bảo-mật)
- [Cài đặt](#cài-đặt)
- [Kiểm thử](#kiểm-thử)
- [Cấp quyền quản trị](#cấp-quyền-quản-trị)
- [Quy trình phát triển](#quy-trình-phát-triển)
- [Hướng phát triển](#hướng-phát-triển)
- [Nguồn tham khảo và giấy phép](#nguồn-tham-khảo-và-giấy-phép)

## Giới thiệu

KitchenLoop là bài tập lớn môn Lập trình di động. Các ứng dụng nấu ăn thường chỉ giải quyết một khâu, như tra công
thức hoặc ghi danh sách mua đồ. KitchenLoop nối các khâu đó lại bằng một mô hình nguyên liệu dùng chung (tên, số
lượng, đơn vị, giá, kcal), nên dữ liệu nhập một lần được dùng lại ở mọi bước:

```mermaid
flowchart LR
    A[Công thức] --> B[Thực đơn tuần]
    B --> C[Danh sách đi chợ]
    C --> D[Tủ lạnh]
    D --> E[Chế độ nấu]
    E --> F[Nhật ký và thống kê]
    D -. gợi ý món .-> A
```

Giao diện có tiếng Việt và tiếng Anh, chế độ sáng và tối. Công thức đã tải và chế độ nấu dùng được khi mất mạng.

## Tính năng

### Công thức

- Nguyên liệu có cấu trúc, các bước nấu tách riêng, mỗi bước đặt được thời gian.
- Đổi số người ăn thì số lượng nguyên liệu tự tính lại.
- Gắn thẻ, lọc theo thẻ, tìm kiếm không cần gõ dấu.
- Đính kèm ảnh món và một video hướng dẫn tối đa 3 phút.
- Bộ 12 công thức món Việt thêm nhanh để dùng thử.

### Chế độ nấu

- Mỗi màn hình một bước, chữ lớn, màn hình luôn sáng.
- Nhiều hẹn giờ chạy song song, báo cả khi ứng dụng ở nền.
- Thoát giữa chừng vẫn nấu tiếp được đúng bước đang dở.

### Thực đơn và đi chợ

- Xếp món cho ba bữa trong bảy ngày, chọn số người ăn cho từng món.
- Danh sách đi chợ tự gộp nguyên liệu cả tuần và quy đổi đơn vị (g và kg, ml và lít).
- Thêm món lẻ, đánh dấu đã mua, chuyển đồ đã mua vào tủ lạnh bằng một nút.

### Tủ lạnh

- Thêm đồ bằng một dòng ("3 quả trứng") hoặc biểu mẫu có hạn dùng; đồ trùng tự cộng dồn.
- Đánh dấu đồ đã hết hạn và đồ còn từ 2 ngày trở xuống.
- Gợi ý món nấu được từ đồ đang có, ghi rõ nguyên liệu còn thiếu, ưu tiên món dùng đồ sắp hết hạn.

### Nhật ký bếp và thống kê

- Nấu xong thì xem trước và chọn phần nguyên liệu sẽ trừ khỏi tủ lạnh, rồi lưu bữa vào nhật ký.
- Thống kê theo tuần: số bữa, calo, tiền nguyên liệu, tiền tiết kiệm so với ăn ngoài, đồ bỏ phí.
- Thẻ "Tuần của bạn" chia sẻ được thành ảnh.

### Nhắc bếp mỗi ngày

- Thông báo vào giờ tự chọn, nội dung lấy từ tủ lạnh, thực đơn và sổ công thức.
- Soạn và hẹn ngay trên thiết bị, không cần máy chủ. Ngày không có gì cần nhắc thì không gửi.

### Cộng đồng

- Chia sẻ công thức, lưu công thức của người khác về sổ riêng, thả tim, lọc theo thẻ.
- Kiểm duyệt tự động ngay ở Firestore Security Rules: chặn nội dung sơ sài, liên kết, từ cấm và đăng dồn dập.
- Bài bị 3 người báo cáo tự ẩn và vào hàng chờ duyệt.

### Quản trị

- Số liệu tài khoản và bài đăng, hàng chờ duyệt, ghim bài nổi bật, thông báo chung.
- Khoá và mở khoá tài khoản. Quản trị viên không đọc được dữ liệu riêng như công thức, tủ lạnh, nhật ký bếp.

## Công nghệ

| Thành phần | Lựa chọn |
|---|---|
| Ứng dụng | Flutter 3.41, Dart 3.11 |
| Quản lý trạng thái | Provider |
| Đăng nhập | Firebase Authentication (email và mật khẩu) |
| Cơ sở dữ liệu | Cloud Firestore, bật lưu đệm trên máy để dùng khi mất mạng |
| Thông báo | `flutter_local_notifications` |
| Đa ngôn ngữ | `easy_localization` |
| Video | `video_compress`, `video_player` |
| Kiểm thử | `flutter_test`, `fake_cloud_firestore`, Firebase Emulator Suite |

Ứng dụng không dùng Cloud Storage vì dịch vụ này cần gói trả phí. Ảnh được nén và lưu trong Firestore; video được
nén rồi chia thành các phần tối đa 750 KB.

## Kiến trúc

Mã nguồn chia theo tính năng. Mỗi tính năng gồm các lớp tách biệt:

```mermaid
flowchart LR
    V["view<br/>màn hình, widget"] --> P["providers<br/>trạng thái"]
    P --> D["domain<br/>logic thuần Dart"]
    P --> R["data<br/>repository"]
    R --> F[("Firebase")]
```

- Màn hình không gọi Firebase trực tiếp mà đi qua provider và repository.
- Logic nghiệp vụ như gộp nguyên liệu, đổi khẩu phần, gợi ý món nằm trong `domain`, kiểm thử được mà không cần thiết bị.

```text
lib/
├── main.dart              Khởi tạo Firebase và đăng ký provider
├── app_theme.dart         Giao diện sáng và tối
├── features/
│   ├── recipes/           Công thức, chế độ nấu, hẹn giờ, video
│   ├── planner/           Thực đơn tuần, danh sách đi chợ
│   ├── pantry/            Tủ lạnh, gợi ý món
│   ├── stats/             Nhật ký bếp, thống kê tuần
│   ├── reminders/         Nhắc bếp mỗi ngày
│   ├── community/         Chia sẻ, kiểm duyệt, thông báo chung
│   ├── admin/             Bảng quản trị
│   ├── account/           Hồ sơ và cài đặt
│   └── home/              Trang chủ, khung điều hướng
├── services/              Dịch vụ đăng nhập
└── view/auth/             Đăng nhập, đăng ký, quên mật khẩu

assets/                    Bản dịch, ảnh món mẫu, phông chữ
firestore.rules            Phân quyền và kiểm duyệt
rules_test/                Kiểm thử rules trên emulator
test/                      Unit test, repository test, widget test
tool/admin_tool/           Công cụ cấp quyền quản trị
specs/                     Tài liệu đặc tả từng tính năng
```

## Dữ liệu và bảo mật

Quyền truy cập được kiểm tra ở máy chủ bằng [firestore.rules](firestore.rules). Đường dẫn không khai báo mặc định bị
từ chối.

| Collection | Nội dung | Ai đọc được |
|---|---|---|
| `users` | Hồ sơ, trạng thái khoá | Chủ tài khoản, quản trị viên |
| `recipes` | Công thức và các phần video | Chủ công thức |
| `weekPlans`, `shoppingLists` | Thực đơn và danh sách đi chợ theo tuần | Chủ tài khoản |
| `pantries` | Đồ trong tủ lạnh | Chủ tài khoản |
| `kitchenLogs` | Bữa đã nấu, đồ bỏ phí | Chủ tài khoản |
| `communityPosts` | Công thức đã chia sẻ | Người đã đăng nhập; bài ẩn chỉ tác giả và quản trị viên |
| `appConfig` | Thông báo chung | Người đã đăng nhập |

- Người dùng không thể tự cấp quyền quản trị hoặc tự mở khoá tài khoản.
- Tài khoản bị khoá không đọc, thêm hay sửa được công thức, thực đơn, tủ lạnh và bài cộng đồng.

## Cài đặt

### Yêu cầu

- Flutter 3.41 trở lên và JDK 17
- Thiết bị hoặc máy ảo Android 7.0 (API 24) trở lên
- Một project Firebase đã bật **Authentication** (Email/Password) và **Cloud Firestore**
- [Firebase CLI](https://firebase.google.com/docs/cli) và
  [FlutterFire CLI](https://firebase.google.com/docs/flutter/setup)

### Các bước

1. Tải mã nguồn và cài thư viện:

   ```bash
   git clone https://github.com/kanrezza/xay-dung-ung-dung-nau-an-kitchenloop.git
   cd xay-dung-ung-dung-nau-an-kitchenloop
   flutter pub get
   ```

2. Kết nối với project Firebase của bạn. Lệnh này tạo `android/app/google-services.json` (không có trong repo) và
   ghi lại `lib/firebase_options.dart`:

   ```bash
   firebase login
   flutterfire configure --project=<id-project>
   ```

3. Triển khai rules cho Firestore:

   ```bash
   firebase deploy --only firestore:rules --project <id-project>
   ```

4. Chạy ứng dụng:

   ```bash
   flutter run
   ```

Để tạo bản cài đặt Android, chạy `flutter build apk --release`. Tệp APK nằm ở
`build/app/outputs/flutter-apk/app-release.apk`.

> **Nền tảng:** dự án hiện được cấu hình và chạy thử trên Android. Muốn chạy trên iOS, hãy chọn thêm iOS khi chạy
> `flutterfire configure`.

## Kiểm thử

| Phạm vi | Lệnh | Kết quả gần nhất |
|---|---|---|
| Phân tích tĩnh | `flutter analyze` | Không có cảnh báo |
| Unit, repository và widget test | `flutter test` | 771 đạt |
| Firestore và Storage rules | `cd rules_test && npm install && npm test` | 294 đạt |

Kiểm thử rules chạy trên Firebase Emulator, cần Node.js, Firebase CLI và JDK 21. Các hạng mục phải thử trên thiết bị
thật được liệt kê trong [quickstart của spec 001](specs/001-structured-recipe-cooking-mode/quickstart.md).

Ảnh màn hình trong tài liệu này được dựng từ giao diện thật với dữ liệu mẫu:

```bash
flutter test screenshots/ui_screenshots_test.dart   # ảnh nằm ở screenshots/out/
```

## Cấp quyền quản trị

Quyền quản trị là custom claim của Firebase Authentication, chỉ cấp được bằng công cụ dòng lệnh chạy ngoài ứng dụng.

1. Vào Firebase Console → Project settings → Service accounts → **Generate new private key**, lưu thành
   `tool/admin_tool/service-account.json`. Tệp này đã có trong `.gitignore`, tuyệt đối không commit.
2. Đăng ký tài khoản trong ứng dụng.
3. Cài đặt và cấp quyền:

   ```bash
   cd tool/admin_tool
   npm install
   node index.mjs grant <email>
   ```

4. Đăng xuất rồi đăng nhập lại để quyền có hiệu lực.

| Lệnh | Tác dụng |
|---|---|
| `node index.mjs grant <email>` | Cấp quyền quản trị |
| `node index.mjs revoke <email>` | Thu quyền quản trị |
| `node index.mjs list` | Liệt kê tài khoản quản trị |
| `node index.mjs seed-demo <email>` | Thêm 6 công thức mẫu cho tài khoản |

## Quy trình phát triển

Dự án theo quy trình [Spec Kit](https://github.com/github/spec-kit): đặc tả, lập kế hoạch, chia công việc rồi mới lập
trình. Nguyên tắc chung nằm trong [constitution](.specify/memory/constitution.md).

| Spec | Nội dung |
|---|---|
| [001](specs/001-structured-recipe-cooking-mode/spec.md) | Công thức có cấu trúc và chế độ nấu từng bước |
| [002](specs/002-admin-minimal/spec.md) | Quản trị cơ bản, khoá và mở khoá tài khoản |
| [003](specs/003-meal-plan-shopping-ui/spec.md) | Thực đơn tuần và danh sách đi chợ |
| [004](specs/004-community-sharing/spec.md) | Chia sẻ công thức, kiểm duyệt tự động, báo cáo |
| [005](specs/005-account-tab/spec.md) | Tab Tài khoản và ảnh đại diện |
| [006](specs/006-recipe-video/spec.md) | Video hướng dẫn nấu |
| [007](specs/007-community-admin-upgrade/spec.md) | Thả tim, bài nổi bật, thông báo chung, bảng quản trị |
| [008](specs/008-apple-style-ui/spec.md) | Giao diện phong cách Apple |
| [009](specs/009-editorial-redesign/spec.md) | Giao diện kiểu tạp chí và ảnh món thật |
| [010](specs/010-soft-modern-ui/spec.md) | Giao diện hiện đại mềm mại (đang dùng) |
| [011](specs/011-fridge-suggestions/spec.md) | Tủ lạnh và gợi ý món |
| [012](specs/012-cooking-log-stats/spec.md) | Trừ tủ lạnh khi nấu xong, nhật ký bếp, thống kê tuần |
| [013](specs/013-daily-kitchen-reminder/spec.md) | Nhắc bếp mỗi ngày |

## Hướng phát triển

- Tự lên thực đơn tuần theo ngân sách và đồ đang có trong tủ lạnh.
- Điều khiển chế độ nấu bằng giọng nói.

## Nguồn tham khảo và giấy phép

- Dự án phát triển từ ứng dụng nấu ăn có sẵn Repicea; phần lớn mã nguồn đã được viết lại.
- Ý tưởng danh sách đi chợ và thực đơn tham khảo từ [KitchenOwl](https://github.com/TomBursch/kitchenowl), phần đổi khẩu
  phần tham khảo từ [Mealie](https://docs.mealie.io/). Không sao chép mã nguồn của hai dự án này.
- Ảnh món mẫu, gồm cả ảnh xuất hiện trong ảnh màn hình, lấy từ [Wikimedia Commons](https://commons.wikimedia.org) theo
  giấy phép CC0, CC BY và CC BY-SA. Tác giả và giấy phép từng ảnh: [CREDITS.md](assets/images/dishes/CREDITS.md).
- Phông chữ [Be Vietnam Pro](https://github.com/bettergui/BeVietnamPro) theo
  [SIL Open Font License](assets/fonts/OFL-BeVietnamPro.txt).
- Có sử dụng công cụ AI hỗ trợ viết mã, kiểm thử và tài liệu; tác giả đã đọc lại và chạy thử toàn bộ.

Dự án phục vụ mục đích học tập và hiện chưa công bố giấy phép mã nguồn mở.
