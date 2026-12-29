# Royale Lite

Game chiến thuật thẻ bài 2D offline phong cách Clash Royale, viết bằng **Flutter + `CustomPainter`**, tối ưu 60fps trên **iPhone 6s (iOS 15, màn hình 4.7" 16:9)** và đóng gói `.ipa` không ký (unsigned) cài qua **TrollStore**.

## Tính năng chính
- **Sân đấu 2 làn & 2 cầu**: mỗi bên 2 Tháp Công Chúa + 1 Tháp Vua (tự ngủ đến khi mất máu hoặc 1 Tháp Công Chúa sụp).
- **Elixir 0–10**: tự động chuyển sang **x2 Elixir** ở 60 giây cuối.
- **Trận đấu 3 phút + Overtime (Sudden Death) + Tiebreaker**.
- **Bộ 64 lá bài đa vai trò (mới +32 lá & 12 Công trình phòng thủ)**: bổ sung **`Cannon`**, **`Tesla`**, **`Inferno Tower`**, **`Bomb Tower`**, **`Mortar`**, **`X-Bow`**, **`Tombstone`**, **`Goblin Hut`**, **`Barbarian Hut`**, **`Furnace`**, **`Elixir Collector`**, **`Goblin Cage`**, cùng `Golem`, `Mega Knight`, `Electro Giant`, `Giant Skeleton`, `Ram Rider`, `Bandit`, `Lumberjack`, `Royal Ghost`, `Goblin Brawler`, `Firecracker`, `Hunter`, `Executioner`, `Sparky`, `Fire Spirit`, `Ice Spirit`, `Guards`, `Lava Hound`, `Inferno Dragon`, `The Log`, `Tornado` — đồng bộ đầy đủ 2.5D trên sân lẫn mặt thẻ.
- **Sửa lỗi định dạng chữ tiếng Việt** trong `card_catalog.dart` (khôi phục UTF-8 chuẩn).
- **Nhân vật 2.5D toàn thân không vòng tròn (27/27 loại lính)**: vẽ trực tiếp bằng `CustomPainter` (`Unit25dPainter`) với nét viền sắc nét, sắp xếp độ sâu theo trục Y, hoạt ảnh bước chân, vung vũ khí/giật lùi/vỗ cánh, lật hướng đi, khối băng 2.5D, sao choáng xoay trên đầu & lửa cuồng nộ; **phân biệt phe trực tiếp bằng thanh máu xanh/đỏ**.
- **10 kiểu tháp 2.5D tùy chỉnh** (`Cổ điển`, `Hoàng kim`, `Băng giá`, `Hỏa ngục`, `Lục bảo`, `Bóng đêm`, `Anh đào`, `Cơ khí`, `Công nghệ`, `Hải tặc`) ngay trong tab **`Kiểu tháp`** của Kho bài — chọn riêng **Tháp của bạn** và **Tháp đối thủ** kèm xem trước trực tiếp.
- **Ảnh thẻ bài đồng bộ 100% với nhân vật trên sân (`CardArtView`)**: toàn bộ **32/32 thẻ bài** (khay bài, Next card, Kho bài, sảnh chính, 2v2, lịch sử & kết quả) vẽ trực tiếp bằng `Unit25dPainter` và bình phép/hiệu ứng giống hệt khi thả xuống sân.
- **Emoji sạch & không âm thanh**: trong trận ẩn phong cách chơi của đối thủ (chỉ hiện tên), emoji **`GG`** hiển thị 1 cụm gọn duy nhất, emoji **Gáy!** dùng hình con gà trống `🐓` và đã tắt hoàn toàn âm thanh emoji.
- **Tinh chỉnh v1.28**: tiến 2 **Tháp Công Chúa (Queen)** lên **1 ô** (`y = 4.25` / `19.75`) và lùi tầm bắn **0.5 ô** từ mép cầu vào sân nhà (`princessRange = 6.45`, biên cứng `10.7` / `13.3`); **`Mega Knight`** gồng nhảy vòng cung theo phạm vi (`3.2–5.2` ô) & giậm nổ lan **`2×` (`380`)** (đồng bộ sát thương thả xuống `380`); **`Fire Spirit` & `Ice Spirit`** tăng tầm nhảy **`1.45 → 2.35` ô** kèm hiệu ứng bật nhảy lao tới mục tiêu; chỉ **khóa cứng mục tiêu sau khi đã ra chiêu đầu tiên** (chưa ra chiêu sẽ tự chuyển sang đối tượng gần hơn, ngưỡng `0.35` ô).
- **Tinh chỉnh v1.27**: sửa lỗi `ConcurrentModificationError` gây khựng đứng màn hình khi **`Furnace`**, **`Tombstone`**, **`Goblin Hut`**, **`Barbarian Hut`** sinh quân định kỳ; lùi 2 **Tháp Công Chúa (Queen)** lại **2 ô** (`y = 3.25` / `20.75`) và khóa biên tầm bắn tối đa tới đúng mép cầu nhà mình (`riverTop = 11.2` / `riverBottom = 12.8`); **`The Log`** chỉ được thả ở **sân nhà mình**, xem trước đường lăn & bổ sung hiệu ứng **lăn 2.5D gai thép xoay vòng** gây sát thương đẩy lùi liên tục trên đường lăn.
- **Tinh chỉnh v1.25**: giảm **10% tốc độ di chuyển** mọi thẻ bài, giảm **10% kích cỡ tháp** (`princessRadius: 1.19`, `kingRadius: 1.46`), cho phép **thả quân sát viền ngoài cùng**, tách tab **`Bộ bài | Kiểu tháp`** ngay trên tab Kho bài ở HomeScreen, ẩn cúp/thành tích/icon lịch sử trên thanh trên cùng, **thống kê tỉ lệ thắng/thua theo từng nhân vật AI** (bỏ tính vương miện & chuỗi) và thêm tùy chọn **Toàn màn hình** trong Cài đặt.
- **Trận đấu full màn hình & kéo-thả từng ô chính xác**: sân đấu mở rộng **100% bề rộng không chừa dải tối hai bên**, khay thẻ thu gọn `70pt` nhường tối đa không gian sân, **giữ nguyên kích thước trụ**, hỗ trợ **vuốt thẳng thẻ từ khay lên sân** kèm **lưới ô hợp lệ, ô đích khóa 4 góc & snap chuẩn tâm ô**.
- **Độ khó (`Trung bình` / `Khó` / `Siêu khó`)**: dầu địch **`1.00×` / `1.05×` (+5%) / `1.10×` (+10%)** (`AI vs AI` vẫn `1.00×` cho cả 2 AI), **máu trụ địch (`1.10×` / `1.25×` / `1.55×`)** và tốc độ phản ứng AI (`0.55s` / `0.28s` / `0.16s`).
- **Tầm bắn cân bằng**: các thẻ bắn xa (`3.00–3.95` ô) buộc phải qua hẳn cầu và tiến vào tầm bắn của trụ (`6.6` ô) mới tấn công được trụ.
- **Hệ thống AI thông minh với 20 nhân vật & 20 lối đánh khác nhau** (`Chỉ thủ`, `Chỉ công`, `Kiểm soát`, `Phép lan`, `Đóng băng`, `Đập nặng`, `Biển quân`, `Đột kích`, `Phản làn`, `Trùm toàn diện`, `Không kích`, `Chia 2 làn`, `Xoay phép`, `Pháo tỉa`, `Pháo đài`, `Bẫy phép`, `Quay nhanh`, `Bộc phá`, `Bào mòn`, `Bùng nổ x2`) — dẫn trước hướng di chuyển khi ném phép, không chồng phép 2v2, cắt tuyến sau & tối ưu trao đổi Elixir.
- **Tất cả phép thuật & bình thuốc đều có thời gian chờ kích hoạt** (`0.85s` với bình 2E, `1.15s` với 3E, `1.45s` với 4E): bình `Freeze` / `Rage` / `Poison` bay vòng cung từ Tháp Vua kèm vòng đếm tiến độ rõ nét trên mục tiêu.
- **Đồng đội 2v2 báo trước thẻ định thả**: lá bài AI đồng đội sắp đánh sẽ **nhô lên & phát sáng vàng** ~`0.95s` trước khi rơi.
- **Chọn thẻ mượt & AI tương tác sôi nổi**: chạm thẻ chỉ **chọn/nâng lên** (không bấm lại để hủy, tránh lỗi khi vuốt thẻ đang chọn); đối thủ thả emoji **gấp 3 lần** (`cooldown 1.5s`, phản hồi theo tình huống).
- **HomeScreen động theo chế độ**: đổi tông trời, biểu trưng & đảo sân đấu mini khi gạt `1v1` / `2v2` / `AI vs AI`; nút **`CHIẾN ĐẤU`** gọn ~50% căn giữa không dấu `!`; giữ gọn 3 ô `Bộ 1/2/3` và lịch sử **10 trận** (bỏ qua trận `AI vs AI`).
- **31+14 = 45 hiệu ứng âm thanh offline (.wav `44.1 kHz`)** cho thẻ bài, chiêu thức riêng từng lính (nâng cấp tổng hợp `44.1 kHz` giàu âm trầm, độ vang & `AudioPool` đa kênh cho 2v2), emote, sập tháp & thắng/thua (âm bắn trụ dịu nhỏ nền) + **3 bản nhạc nền BGM `44.1 kHz`** (Sảnh chờ / Giao tranh / x2 Elixir) có thanh trượt âm lượng riêng.
- **Hiệu ứng ra chiêu & sân đấu mạnh mẽ**: chém lưỡi liềm năng lượng (`P.E.K.K.A`/`Mini P.E.K.K.A`/`Knight`/`Prince`), xoay rìu kép (`Valkyrie`/`Dark Prince`), sao va chạm (`Giant`/`Hog`/`Royal Giant`), đuôi lửa sao chổi (`Fireball`/`Wizard`/`Baby Dragon`), tia sét chẻ nhánh (`Zap`), bông tuyết vỡ (`Freeze`/`Ice Wizard`), cơn lốc `Rage`, mây độc `Poison`, mưa 20 mũi tên (`Arrows`), cây cối, cờ phướn bay theo gió, vết cháy/băng/độc lưu trên cỏ, pháo hoa ăn mừng & ảnh lính `128×128` sắc nét Retina.
- **Chế độ `1v1`, `2v2` & `AI vs AI` offline**: chọn **1v1**, **2v2** (Bạn + 1 Đồng đội AI hiện cả 4 lá bài & thanh Elixir riêng đấu 2 AI đối thủ, máu tháp +45%, Elixir `0.85×`/người), hoặc **AI vs AI** (xem trực tiếp 2 nhân vật AI tự đấu nhau kèm bộ bài 2 bên & nút tua tốc độ **`1×/2×`**).
- **Nhịp thả bài công bằng**: cả 2 phe đều khởi đầu từ **`0` Elixir** (thả bài đầu trận tuân theo thời gian hồi dầu); mỗi phe chỉ được thả **1 thẻ bài tại 1 thời điểm** (không thả đồng thời nhiều thẻ); kết thúc trận hiển thị **3 giây trụ nổ + emoji đối thủ** rồi mới hiện pop-up kết quả.
- **Thời gian triệu hồi & ra chiêu tỉ lệ thuận với Elixir**: thẻ bài càng tốn dầu sẽ có vòng chờ xuất hiện và độ trễ ra đòn/phép đầu tiên càng lâu (`2E` nhanh nhất → `7E` P.E.K.K.A chậm nhất), hiển thị trực quan bằng vòng đếm tiến độ vàng trên sân.
- **Lưu offline (`shared_preferences`)**: 3 ô bộ bài độc lập (Giant / Hog Cycle / P.E.K.K.A), chế độ & độ khó AI, cài đặt âm lượng, bảng thành tích & **lịch sử 10 trận gần nhất** (xem rõ 8 lá bài của đối thủ 1/2 & đồng đội).
- **10 Nhân vật AI có tên & lối đánh riêng** (Trần Kiên chỉ thủ đợi đi trước, Lê Bạo chỉ công, Minh Khôn kiểm soát, Bà Lửa phép lan, Hoàng Băng đóng băng, Hùng Titan đập nặng, Vy Bầy Đàn, Kha Sấm Sét, An Tĩnh phản làn, Vua Đấu Trường) với **độ khó tăng ~3–4×** (`Dễ` / `Trung bình` / `Khó`) và cơ chế **khóa chặt mục tiêu** (đang đánh lính/trụ nào sẽ giữ đến khi hạ gục, không quay đầu khi địch đi tới từ phía sau).
- **Emoji trong trận**: bóng thoại nổi nhỏ gọn không che sân, nút mở bảng emote ở khay dưới phóng to **gấp 2× diện tích** dễ bấm.
- **Độ rung kết thúc trận**: tự động ngắt tối đa sau **3 giây** kể từ khi trận đấu khép lại.

## Build file `.ipa` không ký (TrollStore)

### Cách 1: Codemagic (nhanh, Mac M2, miễn phí 500 phút/tháng)
1. Đăng nhập https://codemagic.io bằng tài khoản GitHub → **Add application** → chọn repo **`haidangstylee/RoyaleLite`**.
2. Chọn workflow **`Build Unsigned IPA (TrollStore)`** (tự nhận từ file `codemagic.yaml`) → bấm **Start new build**.
3. Sau khoảng 2–4 phút, tải **`RoyaleLite-unsigned.ipa`** ở mục **Artifacts** và cài trực tiếp qua **TrollStore** (hoặc tải lên Release `v1.0`).

### Cách 2: GitHub Actions
1. Vào tab **Actions** trên repo GitHub.
2. Chọn workflow **Build Unsigned IPA (TrollStore)** (tự chạy khi push lên `main`/`master`, tag `v*`, hoặc bấm **Run workflow**).
3. Khi build xong, tải artifact **`RoyaleLite-unsigned-ipa`** (`RoyaleLite-unsigned.ipa`) hoặc lấy trực tiếp từ mục **Releases**.
