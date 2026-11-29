# QuickControl 0.2.0 beta 7

Khay tiện ích nổi cho iPhone 7 Plus chạy iOS 15.8.8 với Dopamine rootless. QuickControl mở ứng dụng, URL và phím tắt từ Home, trong ứng dụng hoặc từ module Trung tâm điều khiển.

## Cài đặt

Mở gói QuickControl-0.2.0-beta7-iphoneos-arm64.deb bằng Sileo, cài đặt rồi respring. Tay nắm xuất hiện sau khi SpringBoard nạp tweak. Module Trung tâm điều khiển dùng CCSupport 1.3.10 trở lên. Các nút mạng sử dụng ShareWifi 0.2.1 trở lên. Bánh răng trong khay mở ứng dụng cấu hình.

## Trung tâm điều khiển

Trong Cài đặt → Trung tâm điều khiển, thêm QuickControl. Thanh 4×1 chứa bốn nút Wi-Fi, Bluetooth, dữ liệu di động và khởi động lại SpringBoard. Nhấn giữ để mở khay, bật/tắt Phát Wi-Fi từ ô cạnh AirDrop, chuyển giữa Cá nhân và Giao hàng hoặc mở cấu hình qua bánh răng. Hai giao diện dùng chung cấu hình tiện ích và trạng thái kết nối.

## Hiệu ứng thanh công cụ

Trong Công cụ → Hiệu ứng thanh công cụ, chọn Động một nhịp (mặc định), Tĩnh hoặc Lặp khi mở khay. Nút kết nối bật có nền xanh, tắt có nền xám. Hiệu ứng Wi-Fi, Bluetooth, dữ liệu di động và Hotspot theo trạng thái ShareWifi xác nhận. Khi Giảm chuyển động đang bật, thanh công cụ hiển thị tĩnh. Sau xác nhận Respring, mũi tên quay một vòng trong hai giây nếu đang dùng hiệu ứng.

## Khay và tiện ích

- Chạm tên khay để chọn Cá nhân hoặc Giao hàng. Mỗi khay lưu tối đa 50 mục và có giới hạn hiển thị riêng từ 4 đến 50. Khay Giao hàng ban đầu trống để người dùng chọn ứng dụng và phím tắt đã cài.
- Chạm một lần để chạy. Nhấn giữ để sửa, đổi icon, di chuyển, nhân bản sang khay kia hoặc xóa có xác nhận. Bản nhân có ID riêng.
- Bộ mặc định theo thứ tự gồm ShareWifi, Máy tính, Ghi chú, QR nhanh, Máy ảnh, Cài đặt, AirDrop và Ảnh. Mục Công cụ cho phép thêm riêng một tiện ích hoặc đặt lại khay hiện tại.
- Chọn ảnh, tệp SVG hoặc dán mã SVG. Có hai chế độ vừa khung và lấp đầy. Kiểu tròn hoặc vuông bo góc áp dụng cho lưới dưới.
- Chạm AirDrop để tắt nhận hoặc mở lại chế độ nhận gần nhất. Nhấn giữ và chọn Chế độ AirDrop để chọn Tắt nhận, Chỉ danh bạ hoặc Mọi người. Tweak đọc lại chế độ và hiển thị dưới tên ô. Khi ShareWifi báo Hotspot đang mở hoặc chưa có trạng thái mới, QuickControl hỏi trước khi yêu cầu mở nhận.
- QR nhanh tạo mã văn bản hoặc URL trên máy, giới hạn 1.200 byte UTF-8. Tay nắm có thể kéo để đổi vị trí. Khay ẩn khi khóa máy.

## Dữ liệu, nâng cấp và phục hồi

Khay hiện có trở thành Cá nhân. Lần ghi đầu tiên lưu cấu hình cũ vào before-migration.plist cùng thư mục /var/mobile/Library/QuickControl. Thao tác ghi dùng khóa liên tiến trình và thay tệp nguyên tử.

Xuất cấu hình tạo một tệp .qctray có ngày xuất, hai khay, thứ tự, tác vụ, icon, kiểu hình, vị trí tay nắm, giới hạn hiển thị và khay đang chọn. Gói dùng plist nhị phân với SHA-256 của dữ liệu bên trong. SVG mới có cả bản nguồn và ảnh hiển thị. Icon đã lưu ở beta 3 dùng ảnh PNG hiện có.

Khi nhập, xem trước thông tin từng khay rồi xác nhận. Tệp beta 3 khôi phục vào Cá nhân. Sau khi nhập hoặc đặt lại mặc định, mở Công cụ → Hoàn tác lần thay khay để lấy lại trạng thái trước đó. Đích phím tắt cần được đối chiếu với tên trong ứng dụng Phím tắt trên máy nhận.

## Build và kiểm tra

Chạy scripts/build.sh với SDK_PATH, IOS_TOOLCHAIN_BIN và THEOS_HEADERS của bộ công cụ iOS. Chạy scripts/test.sh và scripts/verify_package.py với đường dẫn đến gói vừa tạo. Kết quả kiểm tra gói và SHA-256 nằm trong packages/Verification.json.

© Sentechtipsvn · MIT License
