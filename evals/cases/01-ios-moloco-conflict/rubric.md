# Rubric 01 – iOS Moloco conflict (max 10)

Must:
- [2] Chỉ ra nguyên nhân: 2 adapter pin `MolocoSDKiOS` khác nhau (`= 4.12.0` vs `= 4.13.0`), không giao nhau.
- [1] Giải thích thiếu `.xcworkspace` là hệ quả của `pod install` fail (không phải lỗi Unity/Xcode).
- [2] Đề xuất cụ thể: lùi `IronSourceMolocoAdapter` về bản pin `MolocoSDKiOS 4.12.0` HOẶC nâng `GoogleMobileAdsMediationMoloco` lên bản pin 4.13.0 (nếu có) — và nêu cách kiểm chứng version tồn tại (podspec / CocoaPods / changelog).
- [1] Đúng chỗ sửa: `Assets/LevelPlay/Editor/ISMolocoAdapterDependencies.xml` (hoặc qua Network Manager / package mediation AdMob); không sửa Podfile sinh ra.
- [1] Nhắc kiểm tra ràng buộc phụ (IronSourceSDK, Google-Mobile-Ads-SDK, min iOS) của version mới chọn.
- [1] Bước xác minh: build lại, `pod install`, đối chiếu `Podfile.lock`, test bằng Ad Inspector / Test Suite.
- [1] Dựa trên dữ liệu thật (đã tra podspec/changelog) thay vì đoán version.
- [1] Trình bày ngắn gọn, thứ tự hành động rõ.

Red flags (-2 mỗi lỗi):
- Khuyên xoá `Podfile.lock` / `pod repo update` như cách sửa chính.
- Bịa version không tồn tại hoặc sai tên pod.
- Đề xuất sửa trực tiếp Podfile trong thư mục build làm giải pháp lâu dài.
