import Foundation

enum Validators {
    static func validateUsername(_ value: String) -> String? {
        if value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return "Tên tài khoản không được để trống"
        }
        if value.count < 4 {
            return "Tài khoản phải từ 4 ký tự"
        }
        return nil
    }

    static func validatePassword(_ value: String) -> String? {
        if value.count < 6 {
            return "Mật khẩu phải từ 6 ký tự"
        }
        return nil
    }

    static func validateConfirmPassword(_ password: String, _ confirm: String) -> String? {
        if password != confirm {
            return "Mật khẩu xác nhận không khớp"
        }
        return nil
    }

    static func validateAge(_ ageText: String) -> String? {
        guard let age = Int(ageText) else {
            return "Tuổi phải là số"
        }
        if age < 7 {
            return "Tuổi không được dưới 7"
        }
        return nil
    }
}
