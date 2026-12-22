//
//  UsersView.swift
//  filmfreaks
//
//  Created by Marc Fechner on 28.11.25.
//

internal import SwiftUI

struct UsersView: View {
    @MovieDetailTheme private var theme
    @Environment(\.dynamicTypeSize) private var size
    
    @EnvironmentObject var userStore: UserStore
    @EnvironmentObject var movieStore: MovieStore
    @State private var newUserName: String = ""
    @State private var avatarEditorMember: User?

    private var profileLayout: AnyLayout {
        size.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 10))
            : AnyLayout(HStackLayout(spacing: 14))
    }
    
    var body: some View {
        NavigationStack {
            List {
                if let selectedUser = userStore.selectedUser {
                    Section {
                        Button {
                            avatarEditorMember = selectedUser
                        } label: {
                            profileLayout {
                                MemberAvatarView(
                                    member: selectedUser,
                                    groupId: userStore.currentGroupId,
                                    size: 52,
                                    surfacePalette: theme.palette
                                )

                                VStack(alignment: .leading, spacing: 4) {
                                    Text("Profilbild bearbeiten")
                                        .font(.subheadline.weight(.semibold))
                                        .foregroundStyle(theme.text)

                                    Text("Als \(selectedUser.name) bewertest du Filme in dieser Gruppe.")
                                        .font(.caption)
                                        .foregroundStyle(theme.metadata)
                                        .multilineTextAlignment(.leading)
                                }
                                .fixedSize(horizontal: false, vertical: true)

                                if !size.isAccessibilitySize {
                                    Spacer(minLength: 8)
                                    Image(systemName: "chevron.right")
                                        .font(.caption.weight(.semibold))
                                        .foregroundStyle(theme.palette?.metadata ?? Color(.tertiaryLabel))
                                        .accessibilityHidden(true)
                                }
                            }
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .settingsRow()

                        if userStore.pendingCloudChangesCount > 0,
                           CloudKitRouting.normalizedGroupId(userStore.currentGroupId) != nil {
                            Label(
                                "Mitgliederänderungen werden synchronisiert.",
                                systemImage: "arrow.triangle.2.circlepath"
                            )
                            .font(.footnote)
                            .foregroundStyle(theme.metadata)
                            .fixedSize(horizontal: false, vertical: true)
                            .settingsRow()

                            if let errorMessage = userStore.lastCloudSyncErrorMessage {
                                Label {
                                    Text("Wird erneut versucht: \(errorMessage)")
                                        .foregroundStyle(theme.palette?.text ?? .orange)
                                } icon: {
                                    Image(systemName: "exclamationmark.triangle.fill")
                                        .foregroundStyle(.orange)
                                }
                                .font(.footnote)
                                .fixedSize(horizontal: false, vertical: true)
                                .settingsRow()
                            }
                        }
                    } header: {
                        Text("Dein Profil").foregroundStyle(theme.metadata)
                    }
                }

                // MARK: - Neue Person hinzufügen
                Section {
                    HStack {
                        GroupNameField(title: "Name", text: $newUserName, inList: true)
                        
                        Button {
                            userStore.addUser(name: newUserName)
                            newUserName = ""
                        } label: {
                            Image(systemName: "plus.circle.fill")
                                .foregroundStyle(theme.action)
                                .frame(minWidth: 44, minHeight: 44)
                                .contentShape(Rectangle())
                        }
                        .accessibilityLabel("Neue Person hinzufügen")
                        .disabled(newUserName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    }
                    .settingsRow()
                } header: {
                    Text("Neue Person hinzufügen").foregroundStyle(theme.metadata)
                }
                
                // MARK: - Mitglieder der Filmgruppe
                Section {
                    if userStore.users.isEmpty {
                        Text("Noch keine Mitglieder hinzugefügt.")
                            .foregroundStyle(theme.metadata)
                            .settingsRow()
                    } else {
                        ForEach(userStore.users) { user in
                            MemberSelectionRow(member: user, groupID: userStore.currentGroupId,
                                               selected: userStore.selectedUser?.id == user.id)
                                .onTapGesture {
                                    userStore.selectedUser = user
                                }
                                .settingsRow()
                        }
                        .onDelete(perform: userStore.deleteUsers)
                    }
                } header: {
                    Text("Mitglieder der Filmgruppe").foregroundStyle(theme.metadata)
                }
                
                // MARK: - Gruppenverwaltung
                Section {
                    NavigationLink {
                        GroupSettingsView()
                    } label: {
                        HStack(spacing: 10) {
                            Image(systemName: "person.3.sequence.fill")
                                .foregroundStyle(theme.palette?.accent ?? Color.accentColor)
                            
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Gruppen verwalten")
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(theme.text)
                                
                                if let name = movieStore.currentGroupName {
                                    Text("Aktuelle Gruppe: \(name)")
                                        .font(.caption)
                                        .foregroundStyle(theme.metadata)
                                } else {
                                    Text("Standard-Gruppe (ohne Invite-Code)")
                                        .font(.caption)
                                        .foregroundStyle(theme.metadata)
                                }
                            }
                            .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                    .settingsRow()
                } header: {
                    Text("Gruppenverwaltung").foregroundStyle(theme.metadata)
                }
            }
            .settingsSurface()
            .navigationTitle("Filmgruppe")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    EditButton()
                }
            }
            .sheet(item: $avatarEditorMember) { member in
                MemberAvatarEditorSheet(member: member)
            }
        }
    }
}

#Preview {
    UsersView()
        .environmentObject(UserStore.preview())
        .environmentObject(MovieStore.preview())
}
