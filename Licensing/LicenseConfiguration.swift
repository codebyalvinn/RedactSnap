import Foundation

/// Nilai dari dashboard Polar. Semuanya bersifat publik (bukan rahasia).
struct LicenseConfiguration {
    let apiBase: URL
    let organizationID: String
    let checkoutURL: URL

    /// Debug memakai sandbox; Release memakai produksi (build jualan tidak boleh memakai sandbox,
    /// karena key uji yang gratis bisa mengaktifkannya).
    static var current: LicenseConfiguration? {
        #if DEBUG
        return sandbox
        #else
        return production
        #endif
    }

    static var production: LicenseConfiguration? {
        guard let apiBase = URL(string: "https://api.polar.sh"),
              let checkoutURL = URL(string: "https://buy.polar.sh/polar_cl_AgbkQiPqhvQhOnAIZLP9HMbtBb8Iyq4sPjWVD1PF41r")
        else { return nil }
        return LicenseConfiguration(apiBase: apiBase,
                                    organizationID: "c4fea33b-61c2-405c-98db-8269146c9642",
                                    checkoutURL: checkoutURL)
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
