import Contacts
import Foundation

@MainActor
final class ContactsTool {
    static let shared = ContactsTool()
    private let store = CNContactStore()

    func search(_ args: [String: Any], language: AppLanguage) async -> ToolOutcome {
        guard let query = Args.string(args, "query") else {
            return .silent("bad_args", "Provide a name to search for.")
        }
        let granted: Bool
        switch CNContactStore.authorizationStatus(for: .contacts) {
        case .authorized:
            granted = true
        case .notDetermined:
            granted = await withCheckedContinuation { continuation in
                store.requestAccess(for: .contacts) { allowed, _ in
                    continuation.resume(returning: allowed)
                }
            }
        default:
            granted = false
        }
        guard granted else {
            return .failure(
                "permission_denied",
                Copy.pick(
                    language,
                    en: "Contacts access is off. Open iPhone Settings, tap Privacy & Security, tap Contacts, and turn on Rafiq.",
                    ar: "الوصول إلى جهات الاتصال مغلق. افتح إعدادات الآيفون، ثم الخصوصية والأمان، ثم جهات الاتصال، وفعّل رفيق."
                ),
                link: .system
            )
        }

        let keys = [
            CNContactGivenNameKey,
            CNContactFamilyNameKey,
            CNContactOrganizationNameKey,
            CNContactPhoneNumbersKey,
            CNContactEmailAddressesKey
        ] as [CNKeyDescriptor]
        do {
            let people = try store.unifiedContacts(matching: CNContact.predicateForContacts(matchingName: query), keysToFetch: keys)
            let shown = people.prefix(5).map { contact -> [String: Any] in
                let person = [contact.givenName, contact.familyName].filter { !$0.isEmpty }.joined(separator: " ")
                let name = person.isEmpty ? contact.organizationName : person
                return [
                    "name": name,
                    "phones": contact.phoneNumbers.map { $0.value.stringValue },
                    "emails": contact.emailAddresses.map { $0.value as String }
                ]
            }
            var fields: [String: Any] = ["contacts": shown]
            if people.count > 5 { fields["truncated"] = true }
            return .success(fields)
        } catch {
            return .failure(
                "contacts_failed",
                Copy.pick(language, en: "I couldn't search contacts.", ar: "تعذّر البحث في جهات الاتصال.")
            )
        }
    }
}
