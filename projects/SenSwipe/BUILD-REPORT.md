# SwipeX 0.1.0 beta 2

Bản đổi tên SenSwipe thành SwipeX. Gói Debian và miền lưu tùy chọn tiếp tục sử dụng `vn.sentechtips.senswipe`. Tên kỹ thuật của bundle và thư viện nạp vào SpringBoard được duy trì cho người nâng cấp.

Lõi cử chỉ và bundle Cài đặt được biên dịch cho arm64 với SDK iPhoneOS15.6 và ký ad-hoc. Bộ xác minh của dự án kiểm tra bảy tệp dữ liệu, mã băm từng trang của cả hai tệp thực thi, bộ lọc SpringBoard và giới hạn firmware. Kết quả và SHA-256 của DEB nằm trong `packages/Verification.json`.

Phạm vi của gói là iPhone 7 Plus chạy iOS 15.8.8 với Dopamine rootless. Việc nâng cấp và hiển thị tên trong Cài đặt còn cần thử trên máy thật.
