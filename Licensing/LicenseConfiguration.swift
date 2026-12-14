import Foundation

/// Nilai dari dashboard Polar. Semuanya bersifat publik (bukan rahasia).
struct LicenseConfiguration {
    let apiBase: URL
    let organizationID: String
    let checkoutURL: URL

    /// Debug memakai sandbox. Release sengaja kosong sampai nilai produksi diisi: build
    /// jualan yang memakai sandbox bisa diaktifkan dengan pembelian uji yang gratis.
    static var current: LicenseConfiguration? {
        #if DEBUG
        return sandbox
        #else
        return nil
        #endif
    }

    static var sandbox: LicenseConfiguration? {
        guard let apiBase = URL(string: "https://sandbox-api.polar.sh"),
              let checkoutURL = URL(string: "https://sandbox-api.polar.sh/v1/checkout-links/polar_cl_gQd10pXHnV0M8Lb2jnsXIuTZhKsCmJWS8YopG3RBgjy/redirect")
        else { return nil }
        return LicenseConfiguration(apiBase: apiBase,
                                    organizationID: "102a25d3-51c5-450a-8ea6-5f506c980ec8",
                                    checkoutURL: checkoutURL)
    }
}
