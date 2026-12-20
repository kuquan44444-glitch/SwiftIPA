# SwiftIPA 1.8.0 tiếng Việt · bản thử từ nguồn
- Nguồn gốc: SwiftIPA build 40, commit 684a6d5613a086bc2ba21e821026a3b79fc2133f; giữ giấy phép MIT và ghi công tác giả.
- Tiếng Việt: 348 mục bản địa hóa trong String Catalog, giữ tiếng Anh/Đức, mặc định theo iPhone. Trong Cài đặt, có thể chọn Theo iPhone / Tiếng Việt / English và Giao diện Theo iPhone / Sáng / Tối. Các thông báo động của hệ thống hoặc thư viện ngoài có thể vẫn hiện tiếng Anh.
- Nhập chứng chỉ: chép từng tệp được chọn vào thư mục tạm riêng ngay trong callback của trình chọn tệp. Không đợi chọn cả hai tệp mới truy cập lại đường dẫn của trình chọn. Giữ nguyên xử lý mật khẩu, kiểm tra cặp chứng chỉ–hồ sơ và bộ ký.
- Bản này không thay chế độ cài local hoặc cách iOS kiểm tra chữ ký/chứng chỉ.

## Build
Trên Codemagic, thêm kho Git qua HTTPS, chọn nhánh main và workflow “SwiftIPA tiếng Việt - IPA chưa ký”. Hoặc chạy `./Scripts/build-vi-ipa.sh` trên macOS có Xcode. Đầu ra là `build/vi-output/SwiftIPA-vi-unsigned.ipa` và biên nhận SHA-256. Không cần cung cấp chứng chỉ trong CI. GitHub Actions chỉ chạy thủ công và không công bố release.

## Thử trên iPhone
Kiểm tra Cài đặt ở cả chế độ sáng và tối với hai ngôn ngữ. Sau đó vào Cài đặt → Chứng chỉ → +. Chọn .p12 và .mobileprovision tương ứng, nhập mật khẩu, lưu. Thử chọn theo cả hai thứ tự, hủy giữa chừng, rồi thử mật khẩu sai để bảo đảm app từ chối. Thử cài chỉ sau khi nhập thành công. Gói nguồn ZIP này không phải là IPA và không thể cài trực tiếp.
