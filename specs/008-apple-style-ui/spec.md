# Đặc tả: Giao diện phong cách Apple

**Thư mục**: `specs/008-apple-style-ui` · **Ngày**: 2026-12-10 · **Trạng thái**: Đang làm

## Bối cảnh

Giao diện hiện tại là Material 3 mặc định với màu cam đậm, nền kem và nhiều khối màu nhạt. Chủ dự án muốn
app trông giống ứng dụng trên iPhone: gọn, sáng, nhiều khoảng trắng. Bản này chỉ đổi lớp giao diện;
dữ liệu, quyền và luồng sử dụng giữ nguyên.

## User story

### US1 — Cảm giác iOS trên mọi màn hình (P1)

1. Nền xám nhạt như iOS (`#F2F2F7`), nội dung nằm trong các khối trắng bo góc; chế độ tối dùng nền đen.
2. Màu nhấn là cam hệ thống của Apple; xanh lá cho công tắc bật, đỏ cho thao tác xoá.
3. Chuyển màn kiểu iOS (trượt ngang, vuốt mép trái để quay lại), cuộn có độ nảy, bấm không có gợn sóng.
4. Nút quay lại hình chữ `<` mảnh; ô nhập nền xám, không viền.

### US2 — Thanh tab và tiêu đề lớn (P1)

1. Thanh tab dưới mỏng, nền trắng mờ, có đường kẻ mảnh phía trên, icon nét mảnh kiểu SF Symbols;
   tab đang chọn màu cam, còn lại màu xám.
2. Bốn tab gốc (Công thức, Kế hoạch, Cộng đồng, Tài khoản) có tiêu đề lớn căn trái; màn được mở thêm
   (soạn công thức, quản trị…) có tiêu đề nhỏ căn giữa như iOS.

### US3 — Danh sách nhóm kiểu Cài đặt (P2)

1. Tab Tài khoản: thẻ hồ sơ trắng; các nhóm cài đặt có tiêu đề xám nhỏ, mỗi dòng có icon trong ô vuông
   màu; chọn ngôn ngữ và giao diện bằng thanh chọn phân đoạn (segmented control); Đăng xuất là một dòng
   chữ đỏ.
2. Trang chủ: ô số liệu là khối trắng có icon màu, không còn nền cam nhạt.

## Yêu cầu

- **FR-001** Mọi màu lấy từ theme (không mã màu rải rác trong màn hình), sáng và tối đều đọc rõ.
- **FR-002** Giữ nguyên các `Key` dùng trong test; test cũ vẫn đạt.
- **FR-003** Không thêm font hay gói trả phí: iPhone tự dùng San Francisco, Android dùng Roboto.

## Ngoài phạm vi

Đổi bố cục từng màn, đổi luồng sử dụng, viết lại bằng toàn bộ widget Cupertino.
