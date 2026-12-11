# Đặc tả: Nhắc bếp mỗi ngày

**Thư mục**: `specs/013-daily-kitchen-reminder` · **Ngày**: 2026-12-11 · **Trạng thái**: Xong

## Bối cảnh

Bốn giai đoạn đã xong: công thức, thực đơn, đi chợ, tủ lạnh và thống kê. App đã biết món nào sắp hết hạn
và tối nay định nấu gì, nhưng chỉ nói khi người dùng tự mở app. Thống kê tuần (spec 012) đếm "đồ bỏ phí";
muốn số đó giảm thì phải nhắc đúng lúc. Thông báo duy nhất hiện có là báo hết giờ trong chế độ nấu.

Spec này thêm **một** lời nhắc mỗi ngày, vào giờ người dùng chọn, soạn ngay trên máy từ dữ liệu sẵn có.
Không dùng máy chủ hay thông báo đẩy (Cloud Functions cần gói trả phí).

## User story

### US1 — Bật nhắc và chọn giờ (P1)

Tab Tài khoản, mục Cài đặt có dòng "Nhắc bếp mỗi ngày" với công tắc. Mặc định tắt. Bật lần đầu thì app xin
quyền thông báo; người dùng từ chối thì công tắc trở về tắt và app giải thích cách bật lại trong Cài đặt
của máy. Chạm vào dòng để chọn giờ nhắc, mặc định 17:00.

**Chấp nhận**
1. Bật → được phép → công tắc bật, dòng phụ hiện giờ nhắc ("Mỗi ngày lúc 17:00").
2. Bật → bị từ chối → công tắc vẫn tắt, có thông báo ngắn hướng dẫn.
3. Đổi giờ → lời nhắc được hẹn lại theo giờ mới.
4. Tắt → mọi lời nhắc đã hẹn bị huỷ.
5. Cài đặt nhớ theo từng tài khoản trên máy. Đăng xuất thì huỷ lời nhắc.

### US2 — Nội dung nhắc có ích (P1)

Lời nhắc của một ngày được soạn từ tủ lạnh, thực đơn và sổ công thức, theo thứ tự ưu tiên:
1. **Đồ sắp hết hạn**: món trong tủ hết hạn hôm đó hoặc hôm sau. Tiêu đề kiểu "Trứng, thịt ba chỉ sắp hết
   hạn" (tối đa 2 tên, còn lại ghi "và N món khác").
2. **Món đã lên thực đơn** cho bữa còn lại trong ngày (giờ nhắc trước 10:00 xét cả ba bữa, trước 14:00 xét
   bữa trưa và tối, sau đó chỉ bữa tối). Kèm đồ còn thiếu so với tủ ("Tủ còn thiếu: nước dừa, tỏi") hoặc
   "Tủ có đủ đồ rồi".
3. **Gợi ý món** từ tủ lạnh (spec 011) khi có đồ sắp hết hạn mà chưa lên thực đơn: ưu tiên món dùng đồ
   sắp hết hạn.

Ngày không có đồ sắp hết hạn và không có món nào trên thực đơn thì **không nhắc** (tránh làm phiền).

**Chấp nhận**
1. Tủ có trứng hết hạn ngày mai, tối nay chưa lên món, sổ có "Trứng chiên hành" → nhắc "Trứng sắp hết
   hạn", nội dung gợi ý "Trứng chiên hành".
2. Tối nay đã lên "Thịt kho trứng", tủ thiếu nước dừa → nhắc "Tối nay: Thịt kho trứng", nội dung "Tủ còn
   thiếu: nước dừa".
3. Có cả hai → tiêu đề là đồ sắp hết hạn, nội dung nhắc món tối nay.
4. Tủ trống, thực đơn trống → không có thông báo nào được hẹn.

### US3 — Tự cập nhật (P2)

Lời nhắc được hẹn sẵn cho **3 ngày tới**, mỗi ngày soạn riêng (hạn dùng tính theo chính ngày đó). Mỗi khi
mở app, hoặc tủ lạnh, thực đơn, sổ công thức thay đổi, app soạn và hẹn lại. Nhờ vậy vài ngày không mở app
vẫn được nhắc, và nấu xong một món (trừ tủ) thì lời nhắc không còn nói về đồ đã dùng.

**Chấp nhận**
1. Đã qua giờ nhắc hôm nay → lần nhắc đầu tiên là ngày mai.
2. Xoá món sắp hết hạn khỏi tủ → lời nhắc được soạn lại, không còn tên món đó.
3. Ngày thuộc tuần sau (chưa tải thực đơn) → chỉ dựa vào tủ lạnh.

## Yêu cầu

- **FR-001** Lời nhắc là thông báo cục bộ đã hẹn giờ, kênh riêng "Nhắc bếp mỗi ngày", mức thường (không
  phải báo thức), tới đúng giờ đã chọn khi máy cho phép báo thức chính xác. Không dùng máy chủ, không gửi
  dữ liệu đi đâu.
- **FR-002** Soạn nội dung là hàm thuần có unit test (nguyên tắc V), dùng `PantryItem`, `MealEntry`,
  `Recipe` và các hàm của spec 011 (nguyên tắc I).
- **FR-003** Cài đặt (bật/tắt, giờ) lưu trên máy theo tài khoản; không đổi Firestore, không đổi rules.
- **FR-004** Mọi chuỗi có tiếng Việt và tiếng Anh; lời nhắc theo ngôn ngữ đang chọn trong app (nguyên tắc
  VI). Hoạt động khi mất mạng vì chỉ dùng dữ liệu đã có trên máy.
- **FR-005** Không ảnh hưởng hẹn giờ của chế độ nấu (mã thông báo riêng).

## Ngoài phạm vi

Thông báo đẩy từ máy chủ, nhắc theo từng món, nhắc đi chợ, nhiều giờ nhắc trong ngày, nhắc khi app bị gỡ
quyền chạy nền trên một số máy Android tuỳ biến (giới hạn của hệ điều hành).
