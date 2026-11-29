# QuickControl 0.2.0 beta 7

Gói cài thử cho iPhone 7 Plus, iOS 15.8.8, Dopamine rootless. Mô-đun mới có bốn nút ở dạng thu gọn và đưa Phát Wi-Fi vào dạng mở rộng.

- Phiên bản Debian 0.2.0~beta7, build 8. dpkg xếp phiên bản này sau beta 6.
- Đã xác minh 11 tệp payload, ba tệp thực thi arm64, CodeDirectory và kích thước mô-đun 4×1 cho cả hai hướng màn hình.
- Bộ kiểm thử chính sách đã chạy trên host với ASan và UBSan.
- SHA-256 `9becb198cf428b81f3c9a6beb6409a5c2b2aaff45b814c69f9423a8a4959a13f`

Đã kiểm tra 23.406 trường hợp bố trí lưới gồm giới hạn hiển thị từ 4 đến 50, vị trí AirDrop và khay trống.

## Kiểm tra trên thiết bị

Cần thử thêm mô-đun qua Cài đặt, nhấn giữ để mở rộng, chuyển khay, thao tác từng nút, đóng hộp xác nhận respring và kiểm tra trạng thái sau khi khóa máy. Tính tương thích và hiệu ứng trong Control Center cần xác nhận trên thiết bị thực.
