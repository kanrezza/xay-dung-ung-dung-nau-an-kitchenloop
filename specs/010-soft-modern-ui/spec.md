# Đặc tả: Giao diện "hiện đại mềm mại"

**Thư mục**: `specs/010-soft-modern-ui` · **Ngày**: 2026-12-10 · **Trạng thái**: Xong

## Bối cảnh

Chủ dự án gửi 8 ảnh mẫu (app theo dõi đơn hàng, app đi chợ) và muốn KitchenLoop trông như vậy: thẻ trắng
bo góc lớn trên nền xám rất nhạt, ô pastel có emoji 3D, thanh tab đen dạng viên thuốc nổi, nút đen bo
tròn, đầu trang chuyển màu cam đào, chữ không chân hình học. Bản này thay giao diện tạp chí của spec 009;
ảnh món thật (spec 009) được giữ.

## Yêu cầu

- **FR-001** Font Be Vietnam Pro (OFL) đóng trong app (`assets/fonts`, ~545 KB), giấy phép kèm theo.
- **FR-002** Theme: nền `#F4F4F6`, thẻ trắng bo 22–26, nút/chip đang chọn màu đen dạng viên thuốc, ô nhập
  viên thuốc trắng, màu nhấn cam cho tiến độ và "Xem tất cả", 6 nền pastel; chế độ tối tương ứng.
- **FR-003** Thanh tab nổi màu đen, chỉ có icon, tab đang chọn là ô tròn trắng; tên tab vẫn là nhãn trợ năng.
  Thanh chiếm chỗ riêng ở đáy để không che nút nổi của các màn bên trong.
- **FR-004** Trang chủ: đầu trang cam đào (ảnh đại diện, lời chào, tên, nút thêm), câu hỏi lớn, thẻ "Đang
  nấu" có tiến độ dạng chấm – nét đứt, ô tìm kiếm, danh mục emoji pastel (từ thẻ công thức, bấm để lọc),
  món hôm nay, gợi ý trên nền pastel, ba ô số liệu "Tuần này".
- **FR-005** Chi tiết món kiểu trang sản phẩm: ảnh trong khung bo tròn có nút tròn trắng, nhãn thẻ, nút
  −/+ số người, ba ô thông tin pastel, nguyên liệu có emoji, các bước đánh số tròn cam, thanh "Bắt đầu
  nấu" dính ở đáy.
- **FR-006** Đi chợ kiểu giỏ hàng (thẻ từng món, emoji theo nguyên liệu, ô tick tròn cam); lưới công thức,
  bài cộng đồng, thực đơn tuần, tài khoản dùng thẻ trắng bo tròn.
- **FR-007** Giữ mọi `Key` và chữ mà test dùng; toàn bộ test đạt; màn hình dưới ~300 dòng.
