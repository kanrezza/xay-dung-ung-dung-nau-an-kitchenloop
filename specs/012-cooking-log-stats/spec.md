# Đặc tả: Nấu xong trừ tủ, nhật ký bếp và thống kê tuần (giai đoạn 4)

**Thư mục**: `specs/012-cooking-log-stats` · **Ngày**: 2026-12-10 · **Trạng thái**: Xong

## Bối cảnh

Giai đoạn 1–3 đã xong: công thức, chế độ nấu, thực đơn, đi chợ, tủ lạnh và gợi ý món. Nhưng vòng nấu ăn
chưa khép ở bước cuối: nấu xong thì tủ lạnh vẫn nguyên, và không có gì đo lại được cả vòng. Giai đoạn 4
(constitution, nguyên tắc II) là **thống kê calo/chi tiêu**. Spec này làm giai đoạn 4 bằng cách nối bước
"nấu xong" với tủ lạnh và một nhật ký bếp, rồi tính thống kê tuần từ nhật ký đó.

## User story

### US1 — Nấu xong tự trừ tủ lạnh (P1)

Khi bấm "Hoàn thành" ở bước cuối của chế độ nấu, app hiện bảng "Nấu xong": số suất, calo và tiền ước tính
của bữa này, và danh sách đồ trong tủ sẽ bị trừ (ví dụ "Trứng: 4 → 2 quả", "Thịt ba chỉ: 500 g → hết").
Người dùng bỏ chọn dòng nào không muốn trừ, rồi bấm "Lưu vào nhật ký". "Bỏ qua" thì không ghi gì.

**Chấp nhận**
1. Nấu "Trứng chiên" 2 suất cần 4 quả trứng, tủ có 6 quả → sau khi lưu, tủ còn 2 quả.
2. Tủ có 500 g thịt, món cần 0,3 kg → còn 200 g (quy đổi g ↔ kg, ml ↔ l).
3. Dùng hết thì món biến khỏi tủ. Món trong tủ không ghi số lượng, hoặc đơn vị không quy đổi được, mặc định
   không bị trừ; người dùng tick vào thì món đó được bỏ khỏi tủ.
4. Gia vị cơ bản (muối, nước mắm…) không bị trừ.
5. Bữa được ghi vào nhật ký với ngày nấu, số suất, calo và tiền đã quy đổi theo số suất.
6. Đồ sắp hết hạn (còn 0–2 ngày) được dùng trong bữa được đếm là "cứu khỏi thùng rác".

### US2 — Thống kê tuần (P1)

Màn "Thống kê" (mở từ Trang chủ và tab Tài khoản) cho xem từng tuần (thứ 2 → chủ nhật), không đi quá tuần
hiện tại:
- Số bữa đã nấu, số suất.
- Tổng calo và calo trung bình mỗi suất.
- Tổng tiền nguyên liệu và tiền mỗi suất.
- Tiết kiệm so với ăn ngoài = Σ (số suất × giá một suất ăn ngoài − tiền bữa đó), chỉ tính các bữa có giá.
  Giá một suất ăn ngoài mặc định 35.000 đ, người dùng sửa được, lưu trên máy.
- Biểu đồ 7 cột theo ngày, chuyển giữa Calo và Tiền.
- Món nấu nhiều nhất tuần.
- Nhật ký tuần: từng bữa và từng món bỏ phí; xoá được một dòng ghi nhầm.

**Chấp nhận**
1. Tuần chưa có bữa nào → hiện hướng dẫn "nấu xong một món ở chế độ nấu để bắt đầu".
2. Xoá một dòng nhật ký → số liệu tính lại ngay.
3. Bữa không có giá nguyên liệu nào → không tính vào tiền và tiết kiệm, có ghi chú "ước tính từ N bữa có giá".

### US3 — Đồ bỏ phí (P2)

Xoá một món **đã hết hạn** khỏi tủ lạnh thì app hỏi "Bỏ đi" hay "Đã dùng hết". Chọn "Bỏ đi" thì ghi vào
nhật ký là đồ bỏ phí, kèm tiền ước tính: lấy giá của chính món đó nếu có, không thì ước theo giá cùng
nguyên liệu (cùng tên, đơn vị quy đổi được) trong công thức của người dùng. Thống kê tuần hiện "Bỏ phí:
N món · X đ".

### US4 — Thẻ "Tuần của bạn" (P2)

Đầu màn Thống kê là một thẻ tóm tắt tuần, ví dụ "9 bữa nấu ở nhà · tiết kiệm 420k · cứu 3 món khỏi thùng
rác · 12.400 kcal · món ruột: Thịt kho trứng". Nút chia sẻ gửi thẻ thành ảnh qua bảng chia sẻ của điện
thoại. Trang chủ có lối tắt tới màn Thống kê khi tuần này đã có bữa.

## Yêu cầu

- **FR-001** Nhật ký lưu ở `kitchenLogs/{uid}/entries/{id}`; mỗi dòng: loại (`cooked` | `wasted`), tên,
  ngày (`yyyy-mm-dd`, giờ máy), số suất, số lượng/đơn vị (đồ bỏ phí), calo, tiền, số món cứu được.
- **FR-002** Rules: chỉ chủ tài khoản (không bị khoá) đọc, tạo, xoá dòng của mình; không sửa; kiểm tra kiểu
  và giới hạn từng trường; admin không đọc được (nguyên tắc III). Kiểm thử trên emulator trước khi deploy.
- **FR-003** Trừ tủ, tính calo/tiền một bữa, ước giá đồ bỏ phí, tổng hợp tuần là hàm thuần có unit test
  (nguyên tắc V). Nguyên liệu dùng đúng mô hình `Ingredient` (nguyên tắc I).
- **FR-004** Mất mạng vẫn lưu được (ghi vào hàng đợi, đồng bộ sau); mọi chuỗi có tiếng Việt và tiếng Anh
  (nguyên tắc VI); giao diện theo spec 010.

## Ngoài phạm vi

Thống kê theo tháng, dinh dưỡng ngoài calo, cảnh báo vượt ngân sách, tự lên thực đơn theo ngân sách (để
spec sau), ghi bữa ăn không qua chế độ nấu, hoàn tác việc trừ tủ (người dùng sửa tủ bằng tay).
