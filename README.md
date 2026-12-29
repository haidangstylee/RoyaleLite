# Royale Lite

Game chiến thuật thẻ bài 2D offline phong cách đấu trường 2 làn đường. Xây dựng bộ bài **8 lá** từ kho **64 lá bài**, phá sập tháp đối thủ và giành chiến thắng trong những trận đấu nhịp độ nhanh!

---

## Luật chơi cơ bản

### Sân đấu & Tháp
- Sân đấu chia **2 làn đường** ngăn cách bởi dòng sông ở giữa và **2 cây cầu**.
- Mỗi bên có **2 Tháp Công Chúa (Queen)** ở 2 làn và **1 Tháp Vua (King)** phía sau:
  - Tháp Công Chúa tự động bắn khi địch bước hẳn vào sân nhà (**lùi `0.5` ô từ mép cầu**).
  - Tháp Vua ban đầu ngủ, chỉ thức dậy bắn khi **nhận sát thương** hoặc **1 Tháp Công Chúa bên mình sụp đổ** (lúc kích hoạt sẽ bật ra **khẩu đại bác 2.5D** xoay theo mục tiêu, giật lùi & chớp lửa nòng kèm hiệu ứng khói/vòng sáng vàng).
- Phá **1 Tháp Công Chúa** được mở rộng vùng thả quân sang nửa đầu sân đối phương ở làn đó; phá **Tháp Vua** sẽ **thắng ngay lập tức**.

### Thời gian trận đấu & Elixir
- Cả hai phe đều khởi đầu từ **`0` Elixir** (tối đa **`10` Elixir**).
- **2 phút đầu**: tốc độ hồi Elixir tiêu chuẩn (`1` Elixir / `2.8s`).
- **60 giây cuối (`x2 Elixir`)**: tốc độ hồi tăng gấp đôi (`1` Elixir / `1.4s`).
- **Hiệp phụ (`Overtime` 60s)**: nếu hòa sau 3 phút, ai phá thêm được 1 tháp trước sẽ thắng vàng ngay.
- **`Tiebreaker`**: nếu hết hiệp phụ vẫn hòa, máu các tháp còn lại bị rút dần cho đến khi tháp yếu nhất sụp đổ.

### Điều khiển & Cơ chế chiến đấu
- Trên tay luôn có **4 lá bài + 1 lá kế tiếp (`Next`)**; chạm để chọn hoặc **vuốt thẳng từ khay lên sân đấu** kèm **lưới ô hợp lệ & khóa 4 góc ô đích**.
- Thẻ càng nhiều Elixir thì **thời gian xuất hiện** (vòng đếm tiến độ vàng) và **thời gian bay bình phép** càng lâu.
- **`The Log`** chỉ được thả ở **sân nhà mình**, xem trước đường lăn dài **`8.2` ô** (chạm tới tháp Queen nhưng **không tới kích hoạt King Tower địch**); các phép thuật khác thả được mọi vị trí trên sân.
- **Đổi mục tiêu linh hoạt**: lính, công trình và tháp sẽ chuyển sang đối tượng hợp lệ **gần hơn rõ rệt** nếu **chưa tung đòn nào**; sau khi **đã ra chiêu đầu tiên**, mục tiêu được **khóa chặt** cho đến khi bị hạ, ra khỏi tầm, hoặc bị **dính sét/đóng băng** (`Zap`, phản giật `Electro Giant`, `Freeze`, `Ice Spirit` — hết khống chế sẽ chọn lại mục tiêu gần nhất và reset tia `Inferno`).
- Mỗi phe AI chỉ thả **1 thẻ tại 1 thời điểm** để giữ nhịp giao tranh công bằng.

---

## Chế độ chơi & Độ khó

### 3 Chế độ đấu
- **`1v1`**: Đấu đơn đối đầu **1 trong 20 nhân vật AI** (chọn ngẫu nhiên hoặc tự chọn).
- **`2v2`**: **Bạn + 1 Đồng đội AI** đấu **2 AI đối thủ** (máu tháp **`+45%`**, Elixir **`0.85×`/người**). Bạn thấy trực tiếp 4 lá bài của đồng đội — lá bài đồng đội sắp đánh sẽ **nhô lên & phát sáng vàng** trước khi thả. Cả **Đồng đội AI lẫn 2 AI địch** đều có **8 kỹ năng phối hợp `2v2`** (phân vai Tank ↔ Support, tránh chồng tháp/bầy, bảo kê Win-Con bằng phép, chia làn thủ, chống Over-defend, combo đôi kinh điển, chia sẻ bài đã thả nội bộ phe địch, và tự học **`duoSynergyBonus`** — chỉ phản ứng sau khi đồng đội đã thả bài xuống sân).
- **`AI vs AI`**: Khán đài xem **2 nhân vật AI tự động đấu nhau** công bằng (**cả 2 AI ngang trình `Siêu khó` với đủ 58 kỹ năng Pro**, hồi dầu `1.0×` hai bên, có nút tua **`1× / 2×`**); hiển thị **thẻ bài cả 2 bên AI nhô lên trên khay** ~`0.95s` trước khi rơi. Hai AI vẫn **tự học kinh nghiệm chiến thuật** (phép trúng/trượt, tháp hụt tầm, lính hiệu quả) mà không ghi đè thói quen chọn bài/làn của riêng bạn.

### 3 Mức độ khó
| Mức độ | Dầu AI địch | Máu trụ AI địch | Sát thương trụ AI địch | Delay counter | Nhịp phản ứng |
| :--- | :---: | :---: | :---: | :---: | :---: |
| **Trung bình** | `1.00×` | `1.10×` | `1.00×` | `1.10s` | `0.72s` |
| **Khó** | `1.10×` (+10%) | `1.25×` | `1.10×` (+10%) | `0.80s` | `0.45s` |
| **Siêu khó** | `1.15×` (+15%) | `1.55×` | `1.15×` (+15%) | `0.55s` | `0.30s` |

---

## Hệ thống 20 Nhân vật AI & Học hỏi thích nghi
- **20 nhân vật có tên và 20 lối đánh riêng biệt** (*Chỉ thủ, Chỉ công, Kiểm soát, Phép lan, Đóng băng, Đập nặng, Biển quân, Đột kích, Phản làn, Trùm toàn diện, Không kích, Chia 2 làn, Xoay phép, Pháo tỉa, Pháo đài, Bẫy phép, Quay nhanh, Bộc phá, Bào mòn, Bùng nổ x2*).
- Các nhân vật đều sử dụng đủ **64 thẻ bài** (bao gồm 12 công trình phòng thủ), tích hợp hệ thống **58 kỹ năng Pro Player** phân tầng theo độ khó (`Trung bình` nhẹ → `Khó` chắc tay → `Siêu khó` chuẩn pro): đếm chu kỳ 4 lá địch, tính lời/lỗ Elixir, `King Tower Activation` bằng `Tornado`, `Cross-Lane Kiting`, trừng phạt làn ngược & `Pump`, `Pocket Play`, `Back-play Tank`, `Split Push`, `Counter-push`, chặn `Bandit` sát người, né tầm nhảy `Mega Knight`, quây `Sparky`/`Wizard`, xoay lưng `Executioner`/`Hunter`, áp sát `Hunter`, `Zap`/`Log` ngắt `Inferno` & `Charge`, `Predictive Spell`, `Exact Lethal` (kể cả `The Log`), `Tornado` gom vào bom `1.5s` / `Electro Giant`, phối hợp `2v2`, và né phép đôi.
- **Trí nhớ AI học hỏi**: ghi nhớ **thẻ bài & làn đường bạn hay đánh**, đồng thời học **cặp khắc chế 1–1 riêng theo từng nhân vật** (`charCounterBonus`) và **rút kinh nghiệm từ sai lầm** (phép hụt, tháp đặt hụt tầm `0` phát bắn, lính chết sớm). Có nút **Đặt lại trí nhớ AI** trong Cài đặt.

---

## Kho 64 lá bài

### Tank (đánh công trình / trụ máu dày)
- **Cổ điển**: `Giant`, `Hog Rider`, `Mini Golem`, `Battle Ram` *(đột kích x2, vỡ bung 2 Barbarian)*, `Royal Giant` *(pháo tầm xa)*, `Ice Golem` *(chết nổ sương làm chậm)*.
- **Mới**:
  - `Giant Skeleton`: chết **rơi bom xuống đất, `1.5s` sau nổ lớn `460`**.
  - `Electro Giant`: vòng điện **`2.28` ô** quanh người, **phản giật sét `68` (+ choáng `0.25s`)** lên mọi kẻ tấn công (cận chiến, tầm xa & trụ) đứng trong vòng.
  - `Golem`: siêu Tank chết nổ lan và tách thành **2 Mini Golem**.
  - `Ram Rider`: lao nhanh húc công trình.

### Đấu sĩ cận chiến
- **Cổ điển**: `Knight`, `Valkyrie` *(xoay rìu lan)*, `Mini P.E.K.K.A`, `P.E.K.K.A`, `Prince` *(đột kích x2)*, `Dark Prince` *(khiên + đột kích lan x2)*.
- **Mới**:
  - `Bandit`: trong **`3.0–5.2` ô** tụ lực **`0.65s`** rồi **phóng lướt `0.28s` bất tử & miễn bị chọn làm mục tiêu**, chém **`2×` (`280`)**.
  - `Lumberjack`: hy sinh làm rơi bình **`Rage`** ngay tại chỗ.
  - `Royal Ghost`: **chém lan đa mục tiêu (`1.45` ô)**, vào trận **tàng hình** & tự tàng hình lại sau **`1.6s`** ngừng đánh *(miễn bị chọn mục tiêu, vẫn trúng phép/nổ lan)*.
  - `Mega Knight`: đáp đất nổ **`380`**, gặp địch mặt đất cách **`2.6–4.2` ô** sẽ **gồng nhảy vòng cung rồi giậm nổ lan `380`**.
  - `Goblin Brawler`: đấu sĩ nhanh khỏe (cũng bung ra khi `Goblin Cage` vỡ).

### Tầm xa
- **Cổ điển**: `Archers`, `Musketeer`, `Wizard` *(cầu lửa lan)*, `Ice Wizard` *(băng làm chậm lan)*, `Bomber` *(bom lan)*, `Dart Goblin` *(bắn cực nhanh)*.
- **Mới**:
  - `Firecracker`: bắn pháo hoa nổ lan tầm xa.
  - `Hunter`: súng săn tỏa **6 viên đạn chùm (`45 × 6 = 270`)** hình quạt `±22°` — càng áp sát càng cực rát!
  - `Executioner`: ném **rìu boomerang kép xoay tít** bay xuyên **`4.3` ô**, khựng `0.18s` rồi quay về cắt lượt 2 (`82.5 + 82.5`).
  - `Sparky`: tích điện bắn phát đại bác cực mạnh.

### Bầy đàn & Tinh linh
- **Cổ điển**: `Skeleton Army`, `Goblin Gang`, `Barbarians`.
- **Mới**:
  - `Fire Spirit`: **nhảy vòng cung `2.35` ô** lao thẳng vào địch phát nổ lửa lan.
  - `Ice Spirit`: **nhảy vòng cung `2.35` ô** lao nổ và **đóng băng `1.3s`**.
  - `Guards`: 3 bộ xương cầm giáo dài có **khiên bảo vệ**.

### Không quân
- **Cổ điển**: `Minions`, `Mega Minion`, `Bats`, `Baby Dragon` *(phun lửa lan)*, `Balloon` *(chết **rơi bom `1.5s`**)*.
- **Mới**:
  - `Lava Hound`: Tank bay cực trâu, chết tách **4 Bats**.
  - `Inferno Dragon`: rồng bay **tia năng lượng tăng mượt liên tục** (`0.8× → 5.0×` trong `4.5s`, tầm `2.45` ô, đổi mục tiêu hoặc rời tầm reset tia).

### 12 Công trình & Tháp phòng thủ
- **Pháo thủ & phòng thủ**: `Cannon`, `Tesla` *(tự thụt xuống đất tàng hình khi rảnh)*, `Inferno Tower` *(tia đốt Tank tăng sát thương dần, tầm `4.0` ô)*, `Bomb Tower` *(bắn bom lan, vỡ **rơi bom `1.5s`**)*.
- **Tầm siêu xa (Siege)**: `Mortar` *(bắn cầu tầm `9.6` ô, có vùng mù `< 3.0` ô)*, `X-Bow` *(nỏ liên thanh tầm `9.2` ô)*.
- **Nhà sinh quân & kinh tế**: `Tombstone` *(sinh Skeleton)*, `Goblin Hut` *(sinh Spear Goblin)*, `Barbarian Hut` *(sinh 2 Barbarian)*, `Furnace` *(thả `Fire Spirit` định kỳ)*, `Elixir Collector` *(bơm `+1` Elixir định kỳ + `+1` khi vỡ)*, `Goblin Cage` *(vỡ bung `Goblin Brawler`)*.

### Phép thuật
- `Arrows` *(mưa tên diện rộng)*, `Fireball` *(sát thương lớn, đẩy lùi)*, `Zap` *(giật sét, choáng ngắn)*, `Freeze` *(đóng băng lính & trụ)*, `Rage` *(tăng tốc đánh/chạy đồng minh)*, `Poison` *(độc rút máu & làm chậm theo thời gian)*.
- **Mới**:
  - `The Log`: **chỉ thả ở sân nhà mình**, khúc gỗ gai **lăn `8.2` ô** (trúng tháp Queen, **không chạm tới King Tower địch**) gây sát thương & đẩy lùi liên tục mọi lính mặt đất + trụ trên đường lăn.
  - `Tornado`: xoáy hút gom địch (không hút công trình) về tâm và gây sát thương.

---

## Tùy biến, Bộ bài & Tiện ích
- **3 ô Bộ bài (`Bộ 1 / 2 / 3`)**: chạm ô thẻ bài bên trái nút **`BATTLE`** ở màn chính để xem trọn 8 lá bài, chuyển nhanh hoặc sửa bộ bài; có nút **Chọn ngẫu nhiên 8 lá** và bộ lọc theo vai trò (gồm cả **`Công trình`**).
- **3 chế độ Tháp Queen** (chọn riêng cho **Tháp của bạn** và **Tháp đối thủ** trong tab **`Kiểu tháp`**):
  - **`Cổ điển`**: `68` sát thương / `0.85s` (`80 DPS`), cân bằng mọi tình huống.
  - **`Đại bác`**: `128` sát thương / `1.60s` (`80 DPS`), đạn pháo nặng khắc Tank & đấu sĩ, chậm khi gặp bầy đàn.
  - **`Liên thanh`**: `36` sát thương / `0.45s` (`80 DPS`), bắn nhanh dọn sạch bầy đàn, yếu trước giáp & Tank.
- **6 kiểu tháp 2.5D tùy chỉnh** (`Cổ điển`, `Hoàng kim`, `Băng giá`, `Hỏa ngục`, `Anh đào`, `Công nghệ`) — chọn riêng cho **Tháp của bạn** và **Tháp đối thủ**.
- **Emoji trong trận**: 8 biểu cảm trực quan (không kèm âm thanh), đối thủ thả emoji tương tác theo diễn biến trận; khi nổ **Tháp Vua**, các **Tháp Queen** còn lại nổ dây chuyền cách nhau `0.25s` kèm pháo hoa/confetti ăn mừng cho cả phe thắng (kể cả khi đối thủ thắng + combo 2 emoji khịa) trong **3 giây** rồi mới hiện bảng kết quả.
- **Thống kê & Lịch sử đấu**: lưu **10 trận gần nhất** (xem lại bộ 8 lá của đối thủ/đồng đội) và bảng **tỉ lệ thắng/thua theo từng nhân vật AI**.
- **10 khung cảnh đấu trường** (*Thảo nguyên, Băng tuyết, Sa mạc, Dung nham, Anh đào, Đầm lầy đêm trăng, Mùa thu, Thành trì ngọc bích, Bãi biển, Hoàng hôn pha lê*) — mỗi khung cảnh có **1 bản nhạc nền riêng**; mặc định **Ngẫu nhiên** mỗi trận (tránh lặp trận trước), có thể chọn cố định trong **Cài đặt**.
- **Bảng hiệu đầu trận kiểu Clash Royale (`2.4s`) & Bảng trang trí cá nhân**: mở trận trượt 2 bảng **`Harry Dan VS đối thủ`** (hỗ trợ ghép cặp `2v2` và `AI vs AI`); tùy chỉnh nền, khung viền, ảnh thẻ đại diện (64 lá) và danh hiệu ngay ở **ô tròn nhỏ góc trên bên trái** màn hình chính.
- **Cài đặt**: chỉnh âm lượng **BGM / SFX** riêng, chọn **Khung cảnh đấu trường**, bật/tắt **Toàn màn hình**, và nút **Đặt lại trí nhớ AI**.
