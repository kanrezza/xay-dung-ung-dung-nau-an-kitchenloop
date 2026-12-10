# Đặc tả: Tủ lạnh và gợi ý món (giai đoạn 3)

**Thư mục**: `specs/011-fridge-suggestions` · **Ngày**: 2026-12-10 · **Trạng thái**: Đang làm

## Bối cảnh

Giai đoạn 1 (công thức, chế độ nấu) và 2 (thực đơn tuần, đi chợ) đã xong. Theo constitution (nguyên tắc
II), giai đoạn 3 là **tủ lạnh + gợi ý món**: người dùng ghi lại đồ đang có, app gợi ý món nấu được từ
đó, và đồ mua ở danh sách đi chợ đi thẳng vào tủ — khép vòng tủ lạnh → gợi ý → thực đơn → đi chợ → nấu.

## User story

### US1 — Ghi lại đồ trong tủ (P1)

Người dùng thêm đồ bằng một dòng gõ nhanh ("3 quả trứng", "500 g thịt ba chỉ") hoặc mở form (tên, số
lượng, đơn vị, hạn dùng); sửa, xoá từng món. Đồ sắp hết hạn (≤ 2 ngày) và đã hết hạn được đánh dấu.

**Chấp nhận**
1. Gõ "3 quả trứng" → món "trứng", 3, "quả". Thêm "2 quả trứng" nữa → gộp thành 5 quả.
2. Món hết hạn hiện nhãn đỏ "Hết hạn", còn ≤ 2 ngày hiện nhãn cam "Còn N ngày".
3. Mất mạng vẫn xem và sửa được; đồng bộ khi có mạng lại.

### US2 — Gợi ý món từ tủ lạnh (P1)

App so nguyên liệu từng công thức của người dùng với đồ trong tủ (theo tên, không phân biệt dấu/hoa
thường, cho phép tên dài/ngắn hơn như "thịt ba chỉ" ↔ "ba chỉ"); gia vị cơ bản (muối, tiêu, đường, nước
mắm, dầu ăn, hạt nêm…) coi như luôn có.

**Chấp nhận**
1. Món đủ đồ hiện nhãn "Đủ đồ"; món thiếu 1–2 thứ hiện "Thiếu: hành, tỏi". Thiếu hơn 2 thứ không gợi ý.
2. Món dùng đồ sắp hết hạn được xếp lên trước.
3. Gợi ý hiện ở mục Tủ lạnh và ở Trang chủ ("Nấu từ tủ lạnh"); bấm để mở công thức.

### US3 — Đồ đã mua vào tủ (P2)

Ở danh sách đi chợ, nút "Cho N món đã mua vào tủ" thêm các món đã tick vào tủ lạnh (gộp với đồ đang có).
Món đã chuyển rồi không bị thêm lần nữa khi bấm lại.

## Yêu cầu

- **FR-001** Mỗi món trong tủ là một `Ingredient` có cấu trúc (nguyên tắc I) kèm hạn dùng tuỳ chọn.
- **FR-002** Lưu ở `pantries/{uid}`: chỉ chủ tài khoản (không bị khoá) đọc/ghi; tối đa 300 món; kiểm thử
  rules trên emulator trước khi deploy (nguyên tắc III).
- **FR-003** Logic gộp, so khớp, gợi ý là hàm thuần có unit test (nguyên tắc V).
- **FR-004** Giao diện: mục thứ ba "Tủ lạnh" trong tab Kế hoạch (Thực đơn | Đi chợ | Tủ lạnh), cùng phong
  cách spec 010; mọi chuỗi có tiếng Việt và tiếng Anh.

## Ngoài phạm vi

Tự trừ đồ trong tủ khi nấu xong, so khớp theo số lượng (chỉ xét có/không có), quét mã vạch.
