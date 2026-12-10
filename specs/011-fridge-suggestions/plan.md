# Kế hoạch: Tủ lạnh và gợi ý món

## Dữ liệu

`pantries/{uid}`: `{ownerId, items: [Ingredient.toMap() + expiresOn ('yyyy-mm-dd' | null)], imported: [key],
updatedAt}`. `imported` ghi các món đi chợ đã chuyển vào tủ (`{tuần}|{khoá món}`), để không chuyển hai lần.

## Mã

- `lib/features/pantry/models/pantry_item.dart` — `PantryItem`, `PantryState` (toMap/fromMap).
- `lib/features/pantry/domain/pantry_logic.dart` — chuẩn hoá tên, gia vị cơ bản, gộp món, so khớp công
  thức (`RecipeMatch`), xếp gợi ý, số ngày còn hạn.
- `lib/features/pantry/data/pantry_repository.dart` — Firestore, offline giống `PlannerRepository`.
- `lib/features/pantry/providers/pantry_provider.dart` — thêm/sửa/xoá, thêm nhanh từ một dòng, nhận đồ
  từ đi chợ.
- `lib/features/pantry/view/` — màn Tủ lạnh (thêm nhanh, gợi ý, danh sách), form món; thẻ "Nấu từ tủ lạnh"
  ở Trang chủ; nút chuyển đồ ở Đi chợ.

## Kiểm thử

Unit cho logic và model; repository với fake Firestore; provider; widget cho màn Tủ lạnh, nút chuyển đồ;
rules trên emulator.
