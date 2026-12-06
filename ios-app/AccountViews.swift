import SwiftUI

/// Which of the two credential fields has the keyboard.
enum AccountField: Hashable { case email, password }

// MARK: - Add / edit sheet

/// What the editor is open for: a new Apple ID, or one already saved.
enum AccountEditorTarget: Identifiable {
    case new
    case existing(SavedAccount)

    var id: String {
        switch self {
        case .new:               return "new"
        case let .existing(acc): return acc.id.uuidString
        }
    }

    var account: SavedAccount? {
        if case let .existing(acc) = self { return acc }
        return nil
    }
}

/// Sheet to add an Apple ID or update a saved one. Saving makes it the active
/// account.
struct AccountEditor: View {
    @EnvironmentObject private var accounts: AccountStore
    @EnvironmentObject private var loc: Localizer
    @Environment(\.dismiss) private var dismiss

    let target: AccountEditorTarget

    @State private var email = ""
    @State private var password = ""
    @FocusState private var focus: AccountField?

    private var canSave: Bool {
        !email.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && !password.isEmpty
    }

    var body: some View {
        NavigationStack {
            form
        }
        .onAppear {
            if let account = target.account { email = account.appleID }
            focus = target.account == nil ? .email : .password
        }
    }

    private var form: some View {
        Form {
            Section {
                TextField(L("Email"), text: $email)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .keyboardType(.emailAddress)
                    .textContentType(.username)
                    .submitLabel(.next)
                    .focused($focus, equals: .email)
                    .onSubmit { focus = .password }
                SecureField(L("Password"), text: $password)
                    .textContentType(.password)
                    .focused($focus, equals: .password)
            } footer: {
                // Saved passwords aren't displayed, so editing requires
                // entering the password again.
                Text(target.account == nil
                     ? L("Saved in this iPhone's keychain, and sent only to Apple when signing in.")
                     : L("Enter the password again to save this Apple ID."))
            }
        }
        .scrollContentBackground(.hidden)
        .background(AppBackground())
        .tint(Theme.accent)
        .navigationTitle(target.account == nil ? L("Add Apple ID") : L("Edit Apple ID"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Button(L("Cancel")) { dismiss() }
            }
            ToolbarItem(placement: .topBarTrailing) {
                Button(L("Save")) {
                    accounts.save(appleID: email, password: password, replacing: target.account)
                    dismiss()
                }
                .disabled(!canSave)
            }
        }
    }
}
