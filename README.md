# Royale Lite

Game chiến thuật thẻ bài 2D offline phong cách Clash Royale, viết bằng **Flutter + `CustomPainter`**, tối ưu 60fps trên **iPhone 6s (iOS 15, màn hình 4.7" 16:9)** và đóng gói `.ipa` không ký (unsigned) cài qua **TrollStore**.

## Tính năng chính
- **Sân đấu 2 làn & 2 cầu**: mỗi bên 2 Tháp Công Chúa + 1 Tháp Vua (tự ngủ đến khi mất máu hoặc 1 Tháp Công Chúa sụp).
- **Elixir 0–10**: tự động chuyển sang **x2 Elixir** ở 60 giây cuối.
- **Trận đấu 3 phút + Overtime (Sudden Death) + Tiebreaker**.
- **Bộ 16 lá bài đa dạng** (Tank, Đấu sĩ cận chiến, Tầm xa, Bầy đàn, Bay, Phép thuật) + chọn bộ 8 lá & nút **Chọn ngẫu nhiên 8 lá**.
- **AI 3 chế độ** (`Dễ` / `Trung bình` / `Khó`) tự động random bộ bài 8 lá mỗi trận mới.

## Build file `.ipa` không ký (TrollStore)

### Cách 1: Codemagic (nhanh, Mac M2, miễn phí 500 phút/tháng)
1. Đăng nhập https://codemagic.io bằng tài khoản GitHub → **Add application** → chọn repo **`haidangstylee/RoyaleLite`**.
2. Chọn workflow **`Build Unsigned IPA (TrollStore)`** (tự nhận từ file `codemagic.yaml`) → bấm **Start new build**.
3. Sau khoảng 2–4 phút, tải **`RoyaleLite-unsigned.ipa`** ở mục **Artifacts** và cài trực tiếp qua **TrollStore** (hoặc tải lên Release `v1.0`).

### Cách 2: GitHub Actions
1. Vào tab **Actions** trên repo GitHub.
2. Chọn workflow **Build Unsigned IPA (TrollStore)** (tự chạy khi push lên `main`/`master`, tag `v*`, hoặc bấm **Run workflow**).
3. Khi build xong, tải artifact **`RoyaleLite-unsigned-ipa`** (`RoyaleLite-unsigned.ipa`) hoặc lấy trực tiếp từ mục **Releases**.
