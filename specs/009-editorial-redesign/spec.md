# Đặc tả: Giao diện kiểu tạp chí ẩm thực và ảnh món thật

**Thư mục**: `specs/009-editorial-redesign` · **Ngày**: 2026-12-10 · **Trạng thái**: Xong — phần giao diện tạp chí (FR-004, FR-005) đã được thay bằng [spec 010](../010-soft-modern-ui/spec.md); ảnh món (FR-001 – FR-003) vẫn dùng

## Bối cảnh

Sau spec 008 giao diện vẫn bị chê "không tinh tế, quê": app nấu ăn mà không có ảnh món, bố cục dày đặc
toàn ô vuông. Chủ dự án chọn hướng **A · Tạp chí ẩm thực** trong ba bản phác, và đồng ý lấy ảnh món
miễn phí trên Wikimedia Commons (Unsplash chặn tải tự động), cho phép người dùng tự thêm ảnh.

## Yêu cầu

- **FR-001** 18 ảnh món (12 món mẫu + 6 món demo) đóng trong app (`assets/images/dishes`, ~1,8 MB),
  ghi tác giả và giấy phép trong `assets/images/dishes/CREDITS.md` và README.
- **FR-002** Công thức chưa có ảnh mà tên khớp món có ảnh mẫu thì dùng ảnh đó; không khớp thì dùng bìa
  tông trầm với icon nét mảnh.
- **FR-003** Người dùng chọn ảnh cho công thức/bước: ảnh nén còn ~100 KB, lưu thẳng trong công thức dạng
  data URI (Cloud Storage cần gói trả phí); ảnh quá 240 KB bị từ chối.
- **FR-004** Hệ thiết kế tạp chí: nền giấy ngà, tiêu đề có chân, nhãn chữ in hoa giãn chữ, kẻ mảnh thay
  cho khung thẻ, góc bo nhỏ, nút màu mực, thanh tab nhãn in hoa.
- **FR-005** Trang chủ: ngày, lời chào lớn, món nổi bật ảnh lớn, số liệu ngăn bằng kẻ dọc, món hôm nay,
  gợi ý dạng ảnh dọc. Công thức: lưới ảnh không khung. Chi tiết: ảnh tràn màn hình, nhãn thẻ, tên lớn,
  hàng Thời gian | Nguyên liệu | Bước, nguyên liệu kẻ dòng, bước có số lớn. Cộng đồng: danh sách kiểu
  tạp chí. Thực đơn tuần: mỗi ngày một mục có kẻ mảnh.
- **FR-006** Giữ nguyên mọi `Key` và chữ mà test dùng; toàn bộ test vẫn đạt.
