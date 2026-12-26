# ProMax16 — Giao diện iPhone 16 Pro Max (iOS 18) cho iPhone 6 (iOS 12.5.7)

Tweak jailbreak mã nguồn mở dành riêng cho **iPhone 6 chạy iOS 12.5.7 (arm64, rootful)**, mang toàn bộ trải nghiệm giao diện và cử chỉ của **iPhone 16 Pro Max (iOS 18)** lên máy — **loại bỏ hoàn toàn hiệu ứng Liquid Glass** và **không dùng giao diện iPhone Duo**.

## Tính năng nổi bật

- **Dynamic Island (Đảo Động)**:
  - Hiển thị trình phát nhạc thu gọn (ảnh bìa + sóng nhạc), chạm để mở rộng điều khiển phát/tạm dừng/chuyển bài.
  - Hiệu ứng khi cắm/rút sạc (% pin màu xanh), gạt rung/im lặng (thay chuông giữa màn hình iOS 12), mở khóa và đèn pin.
  - **Action Button ảo**: nhấn giữ Dynamic Island để mở menu nhanh (Đèn pin, Camera, Âm lượng, Respring).
- **Cử chỉ vuốt & Thanh Home Bar (iPhone 16 Pro Max)**:
  - Vuốt từ đáy lên để về màn hình chính, giữ để mở đa nhiệm dạng thẻ ngang, vuốt ngang trên thanh Home để chuyển ứng dụng, vuốt từ góc trên phải để mở Trung tâm điều khiển.
- **Thanh trạng thái iPhone 16 & % pin trong viên pin**:
  - Thanh trạng thái chia 2 bên khớp tỉ lệ 375pt của iPhone 6, hiển thị phần trăm pin ngay bên trong viên pin.
- **Màn hình khóa iOS 18**:
  - Ngày nằm phía trên đồng hồ đậm hiện đại.
  - Hai nút **Đèn pin** (trái) và **Camera** (phải) ở cạnh dưới, ẩn dòng chữ cũ *"Nhấn Home để mở khóa"*.
- **Màn hình chính & Dock bo tròn nổi**:
  - Dock bo tròn tách nổi hiện đại (không hiệu ứng Liquid Glass).
  - Nút **Tìm kiếm (Search Pill)** phía trên Dock để mở Spotlight nhanh.
  - Thư mục bo tròn hiện đại.
- **Thanh âm lượng cạnh trái (iOS 18)**:
  - Thay thế hoàn toàn ô vuông âm lượng giữa màn hình của iOS 12 bằng thanh pill mảnh nằm bên cạnh trái.
- **Trung tâm điều khiển iOS 18 + Nút nguồn nhanh**:
  - Các ô chức năng bo tròn phong cách iOS 18 (không Liquid Glass), tích hợp nút **Nguồn** ở góc trên phải (Khóa màn hình / Respring).
- **Giao diện tối (Dark Elements)**:
  - Bàn phím tối toàn hệ thống, Dock tối, thông báo bo tròn tối.
- **Cài đặt riêng trong Settings → ProMax16**:
  - Bật/tắt độc lập từng tính năng và nút **Respring** ngay trong Cài đặt.

## Tương thích

- **Thiết bị**: iPhone 6 (và các máy 64-bit màn hình Home chạy iOS 12).
- **Phiên bản iOS**: iOS 12.5.7 (hỗ trợ iOS 12.0 – 12.5.7).
- **Jailbreak**: checkra1n, Chimera, unc0ver (rootful).
- **Yêu cầu phụ thuộc**: `mobilesubstrate` (hoặc `Substitute`/`libhooker`) và `PreferenceLoader`.

## Cách cài đặt vào iPhone 6 (iOS 12.5.7)

### Cách 1: Cài trực tiếp trên iPhone bằng Filza (Khuyên dùng)

1. Mở **Cydia** / **Sileo** / **Zebra**, cài sẵn **Filza File Manager** và **PreferenceLoader** (nếu chưa có).
2. Mở **Safari** trên iPhone 6, vào mục **[Releases](https://github.com/danpropc/ProMax16-iOS12/releases)** của repo này.
3. Tải file `com.danpropc.promax16_1.0.0_iphoneos-arm.deb`.
4. Chọn **Mở trong Filza** (Open in Filza) → chạm vào file `.deb` → chọn **Cài đặt (Install)** ở góc trên phải.
5. Chờ chạy xong → nhấn **Respring** (Khởi động lại SpringBoard).
6. Vào **Cài đặt (Settings) → ProMax16** để tùy chỉnh từng tính năng theo ý thích.

### Cách 2: Cài qua SSH / NewTerm 2

```bash
dpkg -i com.danpropc.promax16_1.0.0_iphoneos-arm.deb
killall -9 SpringBoard
```

### Tự build từ mã nguồn (Theos)

```bash
git clone https://github.com/danpropc/ProMax16-iOS12.git
cd ProMax16-iOS12
make package FINALPACKAGE=1
```
