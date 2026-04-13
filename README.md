# Smart Remote TV – Multi-TV LAN Remote

## Có gì trong bản này
- **Giữ nguyên nhánh Samsung** đang chạy ổn và không thay đổi giao thức điều khiển Samsung.
- Thêm **bàn phím chữ** ngay trong tab Control, vẫn giữ nguyên bàn phím số.
- Thêm **thanh kéo âm lượng ngang** để kéo trái/phải tăng giảm âm lượng.
- Thêm vùng **Nút tuỳ chỉnh** để người dùng ghim và sắp xếp các nút hay dùng.
- Tối ưu UI để bớt giật lag:
  - giảm hiệu ứng blur/material nặng,
  - giảm shadow/overdraw,
  - scan chỉ chạy một lần khi màn hình Control xuất hiện lần đầu,
  - hạ số luồng quét subnet để mượt hơn trên iPhone thật.

## Hỗ trợ điều khiển / kết nối
### Hoạt động tốt
- **Samsung Smart TV**
- **LG webOS TV**
- **Roku TV / Roku OS TV**
- **Sony BRAVIA** (REST + IRCC qua LAN)

### Phát hiện và kết nối mức preview
- **Android TV / Google TV / TCL Android TV**
  - Có thể scan và xác nhận endpoint LAN phổ biến.
  - App có thể đánh dấu là đã connect nếu endpoint phù hợp mở.
  - Điều khiển phím đầy đủ còn phụ thuộc remote service thực tế của từng model / firmware.

## Cơ chế scan mới
Ứng dụng dùng **hybrid discovery**:
1. **SSDP multicast** để tìm TV nhanh.
2. **Cached IP probe** để quét lại các TV đã từng thấy trước đây.
3. **Subnet unicast sweep** để dò trực tiếp các endpoint phổ biến của Samsung, LG, Roku, Sony và Android TV.

Cách này giúp app vẫn tìm thấy TV trên iPhone thật tốt hơn ngay cả khi multicast không ổn định.

## Các driver chính
- `SamsungTVControlClient`: giữ nguyên đường kết nối Samsung đang hoạt động.
- `LGWebOSTVControlClient`: WebSocket SSAP và gửi text qua IME service.
- `RokuTVControlClient`: HTTP ECP, có gửi text ký tự.
- `SonyBraviaTVControlClient`: REST API + IRCC SOAP.
- `AndroidTVPreviewControlClient`: best-effort connect preview cho Android/Google TV.

## Lưu ý cấu hình TV
- **Samsung**: cho phép remote từ thiết bị trong cùng mạng.
- **LG webOS**: bật `LG Connect Apps` / `Mobile TV On` nếu cần.
- **Sony BRAVIA**: bật `BRAVIA IP Control` / `Simple IP Control` / `Remote Start` nếu model yêu cầu.
- **Android TV / Google TV**: một số model chỉ lộ Cast endpoint hoặc remote service riêng, nên không phải model nào cũng điều khiển phím đầy đủ qua LAN.

## Ghi chú build
- Build trên thiết bị thật cần **Local Network** permission.
- TV và iPhone phải cùng Wi‑Fi.
- Với Sony/TCL Android TV, nếu TV không phản hồi LAN API thì app vẫn có thể scan thấy nhưng điều khiển sâu sẽ phụ thuộc model thực tế.
