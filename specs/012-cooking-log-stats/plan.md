# Kế hoạch: Nấu xong trừ tủ, nhật ký bếp và thống kê tuần

## Kiểm tra constitution

- I: trừ tủ và tính toán dùng `Ingredient` của công thức (đã quy đổi khẩu phần) và `PantryItem`.
- II: giai đoạn 3 (spec 011) đã đạt tiêu chí và chạy trên máy ảo → được làm giai đoạn 4.
- III: `kitchenLogs/{uid}` chỉ chủ tài khoản; tạo/xoá, không sửa; test emulator trước khi deploy.
- IV: màn hình chỉ dùng provider; Firestore nằm trong repository; màn hình < ~300 dòng.
- V: unit test cho logic, model, repository, provider; widget test; analyze sạch.
- VI: tiếng Việt trước; Firestore offline. VII: biểu đồ 7 cột vẽ bằng widget sẵn có, không thêm `fl_chart`.
  Thêm `share_plus` để chia sẻ thẻ tuần (gói chính thức của Flutter Community).

## Dữ liệu

`kitchenLogs/{uid}/entries/{id}`: `{ownerId, kind, recipeId?, title, day, servings?, quantity?, unit?,
kcal?, cost?, rescued, createdAt}`. Truy vấn theo khoảng `day` (chuỗi `yyyy-mm-dd` so sánh được).
Giá một suất ăn ngoài lưu bằng `shared_preferences` (cài đặt riêng của máy).

## Mã

- `lib/features/stats/models/log_entry.dart` — `LogEntry` (toMap/fromMap).
- `lib/features/stats/domain/cook_logic.dart` — quy đổi đơn vị, `planDeduction` / `applyDeduction`,
  `mealTotals`, `estimateItemCost`.
- `lib/features/stats/domain/week_summary.dart` — `WeekSummary`, `summarizeWeek`.
- `lib/features/stats/data/kitchen_log_repository.dart` — Firestore, offline như `PantryRepository`.
- `lib/features/stats/providers/kitchen_log_provider.dart` — tuần đang xem, ghi bữa, ghi đồ bỏ phí, xoá,
  giá ăn ngoài.
- `lib/features/stats/view/` — bảng "Nấu xong", màn Thống kê, thẻ "Tuần của bạn", biểu đồ, nhật ký.
- Sửa: `cooking_mode_screen.dart` (bảng Nấu xong), `fridge_screen.dart` (hỏi bỏ đi/đã dùng),
  `home_sections.dart` (lối tắt), `account_screen.dart` (mục Thống kê), `main.dart` (provider).

## Kiểm thử

Unit cho logic và model; repository với fake Firestore; provider; widget cho bảng Nấu xong, màn Thống kê,
hỏi bỏ phí; rules trên emulator; ảnh chụp màn Thống kê.
